%% Period metrics (Payment Rings v0.0.5 §7.1–7.2, E-085–E-088), reported at every period close.
%%
%%   ct_total        CT outstanding (= −issuer balance)
%%   ct_classes      active | dormant | locked | escrow — every CT balance in exactly one class
%%   ct_available    total − locked − escrow                                                    E-086
%%   k_milli         available / total, in thousandths                                           E-088
%%   tx_value        value of CT payments in the period (goods, services, electricity)
%%   velocity_milli  tx_value / available, in thousandths (dormant balances lower V; they are not deducted twice)
%%   debts           by kind (delivery, credit) and class (performing, delinquent, bad)          E-085
%%   at_total, it    AT outstanding; IT outstanding per series
%%
%% Integer arithmetic only: ratios as thousandths, undefined when the denominator is zero.
-module(ars_metrics).
-export([period_report/1, ct_classes/1]).

-spec ct_classes(ars_state:state()) -> #{active | dormant | locked | escrow => non_neg_integer()}.
ct_classes(S) ->
    classes(S, #{active => 0, dormant => 0, locked => 0, escrow => 0}).

%% A participant balance is dormant when its account has had no posting for `dormancy' periods.
classes(#{accounts := As, active := Act, period := Pd, params := #{dormancy := Dorm}}, Zero) ->
    lists:foldl(
      fun({Id = {ct, _}, #{kind := K, balance := B}}, M) when B > 0, K =/= issuer ->
              Class = case K of
                          locked -> locked;
                          escrow -> escrow;
                          participant -> case Pd - maps:get(Id, Act, Pd) >= Dorm of
                                             true -> dormant;
                                             false -> active
                                         end
                      end,
              maps:update_with(Class, fun(X) -> X + B end, M);
         (_, M) -> M
      end, Zero, maps:to_list(As)).

-spec period_report(ars_state:state()) -> map().
period_report(S = #{debts := Ds, tx_value := V, series := Ser, period := Pd}) ->
    Total = ars_state:supply(ct, S),
    C = ct_classes(S),
    Available = Total - maps:get(locked, C) - maps:get(escrow, C),
    Debts = lists:foldl(fun(#{kind := K, class := Cl, amount := A}, M) ->
                                maps:update_with({K, Cl}, fun(X) -> X + A end, A, M)
                        end, #{}, maps:values(Ds)),
    #{period => Pd,
      ct_total => Total, ct_classes => C, ct_available => Available,
      k_milli => ratio(Available, Total),
      tx_value => V, velocity_milli => ratio(V, Available),
      debts => Debts,
      at_total => ars_state:supply(at, S),
      it => maps:from_list([{Sid, ars_state:supply({it, Sid}, S)} || Sid <- maps:keys(Ser)])}.

ratio(_, 0) -> undefined;
ratio(N, D) -> N * 1000 div D.
