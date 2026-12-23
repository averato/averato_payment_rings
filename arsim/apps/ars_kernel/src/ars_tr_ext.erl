%% Transitions for the reserve-backed Consumer Ring, locked-issuance agents and escrow (Payment Rings v0.0.5 §5.3,
%% §9.4; model v0.2.0 TR-001–TR-017). Called by ars_tr:apply/3 through the same atomic pipeline.
%%
%% Reserve-backed CT (money_model = reserve_rc1 | reserve_rc2; model v0.2.0 RC-1 / RC-2):
%%   TR-001 VerifyReserveLot        a lot of net deliverable energy, attested (status verified)
%%   TR-002 DepositReserve          verified → unallocated
%%   TR-003 AllocateReserve         unallocated → allocated to the Consumer Ring
%%   TR-004 ReleaseReserveAllocation allocated → unallocated, only if the cap still covers CT + AT
%%   TR-005 MintCT                  within the cap: CT + AT ≤ ρ · allocated energy (E-074); refused while impaired
%%   TR-009 BurnCT                  a holder destroys its own CT
%%   TR-012 RedeemEnergy            RC-2 only: CT burned against energy delivered from allocated lots, at par
%%   TR-017 ApplyEnvironmentalLoss  a lot loses energy; below the cap the ring becomes IMPAIRED (visible, never hidden)
%% With prefunded agents, CT bridged into AT stays backed by the same reserve, so the cap covers CT + AT.
%%
%% Locked-issuance agents (agent_model = locked_issuance, AT-1; mutual credit only):
%%   TR-K08 DeliverResourceLocked   a provider serves an agent: AT minted to a locked account tied to the
%%                                  principal's resource debt
%%   TR-K09 SettleAgentDebt         the principal pays in CT (burned); the locked AT is released to the provider
%%
%% Escrow (any ring): TR-K05 OpenEscrow, TR-K06 DepositEscrow, TR-K07 ReleaseEscrow (payer confirms) /
%% TR-K10 RefundEscrow (payee refunds). Escrow balances are money (counted in supply), not available (E-086).
-module(ars_tr_ext).
-export([tr/3, ids/0]).

-spec ids() -> [string()].
ids() -> ["TR-001", "TR-002", "TR-003", "TR-004", "TR-005", "TR-009", "TR-012", "TR-017",
          "TR-K08", "TR-K09", "TR-K05", "TR-K06", "TR-K07", "TR-K10"].

pos(X) -> is_integer(X) andalso X > 0.
none() -> fun(S) -> S end.

reserve_mode(#{params := #{money_model := M}}) -> M =:= reserve_rc1 orelse M =:= reserve_rc2.
lots(S) -> maps:get(lots, maps:get(reserve, S, #{}), #{}).
put_lots(L, S) -> S#{reserve => (maps:get(reserve, S, #{}))#{lots => L}}.

%% ρ · allocated energy (µkWh → µCT at q_CT = 1)
-spec cap(ars_state:state()) -> non_neg_integer().
cap(S = #{params := P}) ->
    {N, D} = maps:get(rho, P, {1, 1}),
    Alloc = lists:sum([Q || #{status := allocated, quantity := Q} <- maps:values(lots(S))]),
    Alloc * N div D.

backed(S) -> ars_state:supply(ct, S) + ars_state:supply(at, S).

%% -- Reserve lots --------------------------------------------------------------------------------------------------------
tr(Id, P, S) when Id =:= "TR-001"; Id =:= "TR-002"; Id =:= "TR-003"; Id =:= "TR-004"; Id =:= "TR-005";
                  Id =:= "TR-012"; Id =:= "TR-017" ->
    case reserve_mode(S) of
        false -> {error, not_reserve_money_model};
        true -> reserve(Id, P, S)
    end;

tr("TR-009", #{holder := H, amount := X}, S) ->
    case reserve_mode(S) andalso pos(X) of
        false -> {error, burn_not_allowed};                          % mutual credit: CT is destroyed only against debt
        true -> {ok, [{{ct, H}, -X}, {{ct, issuer}, X}], none(), []}
    end;

%% -- AT-1 locked issuance -------------------------------------------------------------------------------------------------
tr("TR-K08", #{provider := Pv, agent := Ag, amount := X}, S = #{params := Pr}) ->
    case {maps:get(agent_model, Pr, prefunded), maps:get(money_model, Pr, mutual_credit), ars_state:participant(Pv, S),
          ars_state:participant(Ag, S), pos(X)} of
        {locked_issuance, mutual_credit, #{type := provider}, #{type := agent, principal := Principal}, true} ->
            Ceiling = maps:get(Principal, maps:get(ceilings, S, #{}), 0),
            %% the ceiling covers what the principal owes for its agents, not its own credit or energy debts
            Owed = lists:sum([A || {_, #{kind := agent_resource, amount := A}} <- ars_state:debts_of(Principal, S)]),
            %% finding F-7 (params at1_period_cap => true): the ceiling also bounds what the principal's agents incur
            %% in a period, settled or not, so settling cannot reopen the room within the same period
            Issued = maps:get(Principal, maps:get(agent_issued, S, #{}), 0),
            PeriodOk = not maps:get(at1_period_cap, Pr, false) orelse Issued + X =< Ceiling,
            case Owed + X =< Ceiling andalso PeriodOk of
                false when not PeriodOk -> {error, over_period_cap};
                false -> {error, over_principal_ceiling};
                true ->
                    Lock = {at, {locked, Pv, maps:get(seq, S)}},
                    Debt = {agent_resource, maps:get(seq, S)},
                    {ok, [{{at, issuer}, -X}, {Lock, X}],
                     fun(S1) ->
                         S2 = S1#{agent_issued => maps:update_with(Principal, fun(V) -> V + X end, X, maps:get(agent_issued, S1, #{}))},
                         ars_state:debt_put(Debt, #{debtor => Principal, kind => agent_resource, class => performing,
                                                    amount => X, seq => maps:get(seq, S2), lock => Lock, provider => Pv}, S2)
                     end, [{resource_delivered, Debt}],
                     [{Lock, #{kind => locked, owner => Pv, balance => 0}}]}
            end;
        {prefunded, _, _, _, _} -> {error, agent_model_is_prefunded};
        {_, M, _, _, _} when M =/= mutual_credit -> {error, needs_mutual_credit};
        _ -> {error, bad_parties}
    end;

tr("TR-K09", #{debt_id := K}, #{debts := Ds}) ->
    case maps:find(K, Ds) of
        {ok, #{kind := agent_resource, debtor := Principal, amount := X, lock := Lock, provider := Pv}} ->
            {ok, [{{ct, Principal}, -X}, {{ct, issuer}, X}, {Lock, -X}, {{at, Pv}, X}],
             fun(S1) ->
                 S2 = ars_state:debt_remove(K, S1),
                 S2#{accounts := maps:remove(Lock, maps:get(accounts, S2))}
             end, [{agent_debt_settled, K}]};
        {ok, _} -> {error, not_an_agent_resource_debt};
        error -> {error, no_such_debt}
    end;

%% -- Escrow ----------------------------------------------------------------------------------------------------------------
tr("TR-K05", #{escrow := E, ring := R, payer := Pa, payee := Pe}, S) ->
    Acc = {R, {escrow, E}},
    case {ars_state:account(Acc, S), ars_state:account({R, Pa}, S), ars_state:account({R, Pe}, S)} of
        {undefined, #{}, #{}} when Pa =/= Pe ->
            {ok, [], fun(S1) -> S1#{escrows => maps:put(E, #{ring => R, payer => Pa, payee => Pe}, maps:get(escrows, S1, #{}))}
                     end, [], [{Acc, #{kind => escrow, owner => {Pa, Pe}, balance => 0}}]};
        {undefined, _, _} -> {error, bad_parties};
        _ -> {error, escrow_exists}
    end;
tr("TR-K06", #{escrow := E, amount := X}, S) ->
    with_escrow(E, S, fun(#{ring := R, payer := Pa}) ->
        case pos(X) of
            true -> {ok, [{{R, Pa}, -X}, {{R, {escrow, E}}, X}], none(), []};
            false -> {error, bad_amount}
        end end);
tr("TR-K07", #{escrow := E}, S) ->
    with_escrow(E, S, fun(#{ring := R, payee := Pe}) -> close_escrow(E, R, Pe, S) end);
tr("TR-K10", #{escrow := E}, S) ->
    with_escrow(E, S, fun(#{ring := R, payer := Pa}) -> close_escrow(E, R, Pa, S) end).

with_escrow(E, S, Fun) ->
    case maps:find(E, maps:get(escrows, S, #{})) of
        {ok, Es} -> Fun(Es);
        error -> {error, no_such_escrow}
    end.

close_escrow(E, R, To, S) ->
    B = ars_state:balance({R, {escrow, E}}, S),
    Postings = [P || P = {_, X} <- [{{R, {escrow, E}}, -B}, {{R, To}, B}], X =/= 0],
    {ok, Postings, fun(S1 = #{accounts := A1}) ->
                           S1#{escrows := maps:remove(E, maps:get(escrows, S1)), accounts := maps:remove({R, {escrow, E}}, A1)}
                   end, [{escrow_closed, E, To, B}]}.

%% -- Reserve transitions ------------------------------------------------------------------------------------------------------
reserve("TR-001", #{lot := L, class := C, quantity := Q, attestor := A}, S) ->
    case {maps:is_key(L, lots(S)), pos(Q), A =/= undefined} of
        {false, true, true} ->
            {ok, [], fun(S1) -> put_lots((lots(S1))#{L => #{class => C, quantity => Q, status => verified, attestor => A}}, S1) end, []};
        {true, _, _} -> {error, lot_exists};
        _ -> {error, bad_lot}
    end;
reserve("TR-002", #{lot := L}, S) -> move(L, verified, unallocated, S);
reserve("TR-003", #{lot := L}, S) -> move(L, unallocated, allocated, S);
reserve("TR-004", #{lot := L}, S) ->
    case maps:find(L, lots(S)) of
        {ok, #{status := allocated, quantity := Q}} ->
            {N, D} = maps:get(rho, maps:get(params, S), {1, 1}),
            case backed(S) =< cap(S) - Q * N div D of
                true -> move(L, allocated, unallocated, S);
                false -> {error, release_would_breach_cap}
            end;
        _ -> {error, lot_not_allocated}
    end;
reserve("TR-005", #{recipient := R, amount := X}, S) ->
    case {maps:get(impaired, S, false), pos(X), backed(S) + X =< cap(S)} of
        {true, _, _} -> {error, ring_impaired};
        {_, false, _} -> {error, bad_amount};
        {_, _, false} -> {error, over_reserve_cap};
        _ -> {ok, [{{ct, issuer}, -X}, {{ct, R}, X}], none(), []}
    end;
reserve("TR-012", #{holder := H, amount := X}, S = #{params := #{money_model := reserve_rc2}}) ->
    %% redemption at par: X µCT for X µkWh delivered from allocated lots (oldest-named first)
    Alloc = lists:sort([{L, Q} || {L, #{status := allocated, quantity := Q}} <- maps:to_list(lots(S))]),
    case pos(X) andalso X =< lists:sum([Q || {_, Q} <- Alloc]) of
        false -> {error, insufficient_reserve};
        true ->
            {ok, [{{ct, H}, -X}, {{ct, issuer}, X}],
             fun(S1) -> put_lots(take(Alloc, X, lots(S1)), S1) end, [{redeemed, H, X}]}
    end;
reserve("TR-012", _, _) -> {error, no_redemption_right_in_rc1};
reserve("TR-017", #{lot := L, quantity := Q}, S) ->
    case maps:find(L, lots(S)) of
        {ok, Lot = #{quantity := Have}} when is_integer(Q), Q > 0, Q =< Have ->
            {ok, [], fun(S1) ->
                         S2 = put_lots((lots(S1))#{L := Lot#{quantity := Have - Q}}, S1),
                         S2#{impaired => backed(S2) > cap(S2)}
                     end, [{environmental_loss, L, Q}]};
        _ -> {error, bad_loss}
    end.

move(L, From, To, S) ->
    case maps:find(L, lots(S)) of
        {ok, Lot = #{status := From}} ->
            {ok, [], fun(S1) -> put_lots((lots(S1))#{L := Lot#{status := To}}, S1) end, []};
        {ok, _} -> {error, {lot_not, From}};
        error -> {error, no_such_lot}
    end.

take([], 0, Lots) -> Lots;
take(_, 0, Lots) -> Lots;
take([{L, Q} | Rest], X, Lots) ->
    T = min(Q, X),
    take(Rest, X - T, Lots#{L := (maps:get(L, Lots))#{quantity := Q - T}}).
