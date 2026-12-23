%% The simulator's state (Payment Rings v0.0.5 §7, §12): one immutable map.
%%
%%   participants  Id => #{type, principal (agents only), ceiling (agents only)}
%%   accounts      {Ring, Name} => #{kind, owner, balance}          Ring: ct | at
%%                 kind: issuer (the ring's counterpart, balance = −supply) | participant | locked | escrow
%%   debts         DebtId => #{debtor, kind (delivery | credit | agent_resource), class (performing | delinquent | bad),
%%                 amount}; written only through debt_put/3, debt_reduce/3, debt_class/3, debt_remove/2, which keep
%%   debt_index    Debtor => #{DebtId => true}      and   debt_sum   the total of all debts   (checked by I11)
%%   credit        Member => #{limit}
%%   deliveries    DeliveryId => #{producer, consumer, quantity, attribution (none | Kind)}
%%   bridged       Principal => AT currently funded to its agents through the bridge (AT-3)
%%   blocked       set of members blocked for unsettled debt
%%   params        #{a_loss => {Num, Den}}  F4: share of delivery issuance minted to the loss fund
%%                 #{inv => every | touched}  invariants after each transition: all, or only what it touched (scale runs)
%%                 #{loss_model => 'F4' | 'F5' | 'F6', dormancy => periods without activity before a balance is dormant}
%%   period, seq   period counter; transition counter (debt ids)
%%   active        AccountId => last period with a posting (balance classes, E-086)
%%   tx_value      value of CT payments in the current period (velocity by value, E-087)
%%   guarantees    Member => CT contributed to the voluntary guarantee pool (F6)
%%   series        SeriesId => IT capacity series: #{owner, unit, p90, capital_eur, capital_ct, max_units,
%%                 issued, initial_output, remaining_output, carry => #{Holder => µkWh}}
%%   subscriptions SeriesId => #{Investor => euro cents}        project capital subscription register (§10.9)
%%   external      [GateRecord]                                 external capital and Gate ledger (§11), newest first
%%
%% Amounts are integers in micro-units (ars_units); energy quantities in µkWh, 1 µkWh delivered = 1 µCT issued.
-module(ars_state).
-export([new/0, new/1, account/2, balance/2, supply/2, participant/2, add_participant/3,
         debt_total/1, debt_total/2, accounts/1,
         debts_of/2, debt_put/3, debt_reduce/3, debt_class/3, debt_remove/2]).

-type ring() :: ct | at | {it, term()}.
-type account_id() :: {ring(), term()}.
-type state() :: map().
-export_type([ring/0, account_id/0, state/0]).

-spec new() -> state().
new() -> new(#{}).

-spec new(map()) -> state().
new(Params) ->
    Issuers = #{{ct, issuer} => #{kind => issuer, owner => system, balance => 0},
                {at, issuer} => #{kind => issuer, owner => system, balance => 0},
                {ct, loss_fund} => #{kind => locked, owner => system, balance => 0},
                {ct, guarantee_pool} => #{kind => locked, owner => system, balance => 0}},
    #{participants => #{}, accounts => Issuers, debts => #{}, debt_index => #{}, debt_sum => 0, credit => #{}, deliveries => #{},
      bridged => #{}, blocked => sets:new([{version, 2}]),
      params => maps:merge(#{a_loss => {0, 1}, loss_model => 'F4', dormancy => 3, money_model => mutual_credit,
                             agent_model => prefunded, rho => {1, 1}, inv => every}, Params), period => 0, seq => 0,
      active => #{}, tx_value => 0, guarantees => #{}, series => #{}, subscriptions => #{}, external => []}.

%% A participant and the accounts its type holds (ring separation by construction):
%%   household, firm        CT
%%   producer, provider     CT and AT (typed sub-ledgers)
%%   agent                  AT, bound to a principal
%%   investor               IT only; an account per series is opened at its first subscription
-spec add_participant(term(), map(), state()) -> state().
add_participant(Id, P = #{type := Type}, S = #{participants := Ps, accounts := As}) ->
    Rings = case Type of
                household -> [ct];
                firm -> [ct];
                producer -> [ct, at];
                provider -> [ct, at];
                agent -> [at];
                investor -> []
            end,
    New = maps:from_list([{{R, Id}, #{kind => participant, owner => Id, balance => 0}} || R <- Rings]),
    S#{participants := Ps#{Id => P}, accounts := maps:merge(As, New)}.

-spec participant(term(), state()) -> map() | undefined.
participant(Id, #{participants := Ps}) -> maps:get(Id, Ps, undefined).

-spec account(account_id(), state()) -> map() | undefined.
account(Id, #{accounts := As}) -> maps:get(Id, As, undefined).

-spec accounts(state()) -> map().
accounts(#{accounts := As}) -> As.

-spec balance(account_id(), state()) -> integer().
balance(Id, S) ->
    case account(Id, S) of undefined -> 0; #{balance := B} -> B end.

%% Total outstanding tokens of a ring (= −issuer balance).
-spec supply(ring(), state()) -> integer().
supply(Ring, S) -> -balance({Ring, issuer}, S).

-spec debt_total(state()) -> integer().
debt_total(#{debt_sum := T}) -> T.

-spec debt_total(term(), state()) -> integer().
debt_total(Debtor, S) -> lists:sum([A || {_, #{amount := A}} <- debts_of(Debtor, S)]).

%% A debtor's debts, oldest first (by seq).
-spec debts_of(term(), state()) -> [{term(), map()}].
debts_of(Debtor, #{debts := Ds, debt_index := Ix}) ->
    lists:sort(fun({_, #{seq := A}}, {_, #{seq := B}}) -> A =< B end,
               [{K, maps:get(K, Ds)} || K <- maps:keys(maps:get(Debtor, Ix, #{}))]).

-spec debt_put(term(), map(), state()) -> state().
debt_put(K, Debt = #{debtor := D, amount := A}, S0) ->
    S = case maps:is_key(K, maps:get(debts, S0)) of true -> debt_remove(K, S0); false -> S0 end,
    #{debts := Ds, debt_index := Ix, debt_sum := T} = S,
    S#{debts := Ds#{K => Debt}, debt_index := Ix#{D => (maps:get(D, Ix, #{}))#{K => true}}, debt_sum := T + A}.

%% Reduce by X; a debt reduced to zero is removed.
-spec debt_reduce(term(), integer(), state()) -> state().
debt_reduce(K, X, S = #{debts := Ds, debt_sum := T}) ->
    case maps:get(K, Ds) of
        #{amount := A} when A =:= X -> debt_remove(K, S);
        Dt = #{amount := A} -> S#{debts := Ds#{K := Dt#{amount := A - X}}, debt_sum := T - X}
    end.

-spec debt_class(term(), atom(), state()) -> state().
debt_class(K, C, S = #{debts := Ds}) -> S#{debts := Ds#{K := (maps:get(K, Ds))#{class := C}}}.

-spec debt_remove(term(), state()) -> state().
debt_remove(K, S = #{debts := Ds, debt_index := Ix, debt_sum := T}) ->
    #{debtor := D, amount := A} = maps:get(K, Ds),
    Mine = maps:remove(K, maps:get(D, Ix)),
    S#{debts := maps:remove(K, Ds), debt_sum := T - A,
       debt_index := case map_size(Mine) of 0 -> maps:remove(D, Ix); _ -> Ix#{D := Mine} end}.
