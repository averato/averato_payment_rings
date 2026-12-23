%% Invariants checked after every transition (Payment Rings v0.0.5 §7, §12.3):
%%
%%   I1  each ring's balances sum to zero (the issuer counterpart holds −supply)            double entry
%%   I2  no account other than an issuer is negative
%%   I3  mutual credit: CT + AT = all outstanding debts (E-085 with AT-3/AT-1); reserve: CT + AT ≤ ρ · reserve
%%   I4  every recorded debt is positive
%%   I5  each delivery has at most one financial attribution, of a known kind               E-101
%%   I6  agents hold only AT; households and firms only CT; producers/providers both        ring separation
%%   I7  each principal's bridged AT is within its ceiling
%%   I8  no IT series beyond its P90 cap (E-093); outstanding units never exceed those issued
%%   I9  token balances are integers (no euro or other amount enters a token ledger)
%%   I10 a member is blocked only while it owes a non-performing debt (blocking is not a penalty)
%%   I11 the debt index and running total agree with the debts (full check only)
%%
%% I3 is a finding of S1: with prefunded agents (AT-3), CT bridged into AT stays backed by the same debts, so E-085
%% (M_CT,total = D_delivery + D_credit) holds for CT and AT together, not for CT alone. Spec v0.0.6 to record it.
-module(ars_inv).
-export([check/1, check/2, check_touched/3]).

-spec check(ars_state:state()) -> ok | {error, [term()]}.
check(S = #{deliveries := Dl}) -> check(S, maps:keys(Dl)).

%% Deliveries: only those listed are checked (the ones the transition touched); everything else in full.
-spec check(ars_state:state(), [term()]) -> ok | {error, [term()]}.
check(S = #{accounts := As, debts := Ds, deliveries := AllDl, participants := Ps}, DeliveryIds) ->
    Dl = maps:with(DeliveryIds, AllDl),
    Sums = lists:foldl(fun({{R, _}, #{balance := B}}, M) -> maps:update_with(R, fun(X) -> X + B end, B, M) end,
                       #{}, maps:to_list(As)),
    V = [{i1_ring_not_balanced, R, X} || {R, X} <- maps:to_list(Sums), X =/= 0]
     ++ [{i2_negative, Id, B} || {Id, #{kind := K, balance := B}} <- maps:to_list(As), K =/= issuer, B < 0]
     ++ backing(S)
     ++ [{i4_debt_not_positive, K} || {K, #{amount := A}} <- maps:to_list(Ds), A =< 0]
     ++ [{i5_bad_attribution, D} || {D, #{attribution := A}} <- maps:to_list(Dl),
                                    not lists:member(A, [none, ct_delivery_issuance, direct_ct_payment, direct_at_payment, it_fulfilment])]
     ++ [{i6_ring_separation, Id} || {{R, Id}, #{kind := participant}} <- maps:to_list(As), not ring_ok(R, maps:get(Id, Ps, #{}))]
     ++ [{i7_over_ceiling, P} || {P, Used} <- maps:to_list(maps:get(bridged, S)),
                                 Used > maps:get(P, maps:get(ceilings, S, #{}), 0)]
     ++ [{i8_series_over_issued, Sid} || {Sid, #{max_units := Max, issued := Iss}} <- maps:to_list(maps:get(series, S)),
                                         Iss > Max orelse ars_state:supply({it, Sid}, S) > Iss]
     ++ [{i9_euro_in_token_ledger, Id} || {Id, #{balance := B}} <- maps:to_list(As), not is_integer(B)]
     ++ [{i10_blocked_without_cause, M} || M <- sets:to_list(maps:get(blocked, S, sets:new())),
                                           [] =:= [x || {_, #{class := C}} <- ars_state:debts_of(M, S), C =/= performing]]
     ++ index(S),
    case V of [] -> ok; _ -> {error, V} end.

%% I3 by money model. Mutual credit: CT + AT = outstanding debts (E-085, also under AT-1, whose locked issuance adds
%% the same amount to both sides). Reserve-backed (RC-1/RC-2): no debts, and CT + AT within ρ · allocated reserve
%% unless an environmental loss has made the ring IMPAIRED (flagged, never hidden).
backing(S = #{params := P}) ->
    Backed = ars_state:supply(ct, S) + ars_state:supply(at, S),
    case maps:get(money_model, P, mutual_credit) of
        mutual_credit ->
            [{i3_supply_ne_debts, Backed, ars_state:debt_total(S)} || Backed =/= ars_state:debt_total(S)];
        _ ->
            {N, D} = maps:get(rho, P, {1, 1}),
            Alloc = lists:sum([Q || #{status := allocated, quantity := Q} <- maps:values(maps:get(lots, maps:get(reserve, S, #{}), #{}))]),
            [{i3_debt_in_reserve_model} || ars_state:debt_total(S) =/= 0]
            ++ [{i3_over_reserve_cap, Backed, Alloc * N div D} || Backed > Alloc * N div D, not maps:get(impaired, S, false)]
    end.

index(#{debts := Ds, debt_index := Ix, debt_sum := T}) ->
    Sum = lists:sum([A || #{amount := A} <- maps:values(Ds)]),
    Rebuilt = maps:fold(fun(K, #{debtor := D}, M) -> maps:update_with(D, fun(X) -> X#{K => true} end, #{K => true}, M) end,
                        #{}, Ds),
    [{i11_debt_sum, T, Sum} || T =/= Sum] ++ [{i11_debt_index} || Rebuilt =/= Ix].

%% Large-scale runs (params inv => touched): after each transition only what it touched — the accounts it posted to
%% (I2, I9), the delivery it named (I5) — and the O(1) backing identity (I3, mutual credit); the caller runs check/1
%% at least once per simulated day, and a run with any violation is void.
-spec check_touched(ars_state:state(), [term()], [ars_state:account_id()]) -> ok | {error, [term()]}.
check_touched(S = #{accounts := As, deliveries := AllDl, params := P}, DeliveryIds, Posted) ->
    %% an account the transition closed (settled lock, released escrow) is gone; it was emptied by the same postings
    Live = [{Id, A} || Id <- Posted, {ok, A} <- [maps:find(Id, As)]],
    V = [{i2_negative, Id, B} || {Id, #{kind := K, balance := B}} <- Live, K =/= issuer, B < 0]
     ++ [{i9_euro_in_token_ledger, Id} || {Id, #{balance := B}} <- Live, not is_integer(B)]
     ++ [{i5_bad_attribution, D} || {D, #{attribution := A}} <- maps:to_list(maps:with(DeliveryIds, AllDl)),
                                    not lists:member(A, [none, ct_delivery_issuance, direct_ct_payment, direct_at_payment, it_fulfilment])]
     ++ case maps:get(money_model, P, mutual_credit) of mutual_credit -> backing(S); _ -> [] end,
    case V of [] -> ok; _ -> {error, V} end.

ring_ok(ct, #{type := T}) -> lists:member(T, [household, firm, producer, provider]);
ring_ok(at, #{type := T}) -> lists:member(T, [agent, producer, provider]);
ring_ok({it, _}, #{type := T}) -> T =:= investor;
ring_ok(_, _) -> false.
