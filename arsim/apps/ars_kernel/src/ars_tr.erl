%% Transitions (Payment Rings v0.0.5 §14; model v0.2.0 §2.8): proposal in, new state or a refusal out.
%%
%%   ars_tr:apply(Id, Proposal, State) -> {ok, State1, Postings, Events} | {error, Code, State}
%%
%% Every transition is atomic: preconditions are checked on the pre-state, its postings are balanced per ring
%% (ars_ledger), its claims and attribution changes applied, and the invariants (ars_inv) re-checked; any failure
%% returns the unchanged state. No transition posts a fee (FI-01, FI-12), adds interest or grows a debt with time
%% (FI-02, FI-03), or adds a penalty (FI-04): only the parties, the issuer counterparts and, for delivery
%% issuance only, the loss fund (F4) are ever posted to.
%%
%% Implemented in S1 (configuration K-4: mutual credit, AT-3 prefunded agents):
%%   TR-K01 RegisterParticipant      TR-K02 Tick (period end; no balance or debt changes)
%%   TR-007 TransferCT               TR-041 TransferAT
%%   TR-028 MeterDelivery            TR-029 MintCTOnDelivery          TR-030 ExtinguishDeliveryDebt
%%   TR-031 PayElectricityCT         TR-032 PayElectricityAT
%%   TR-033 OpenCreditLine           TR-034 DrawCredit                TR-035 RepayCredit
%%   TR-036 ClassifyDebt             TR-037 WriteOffPartial (F4 loss fund)
%%   TR-039 SetPrincipalCeiling      TR-040 BridgeIn (CT→AT)          TR-042 BridgeOut (AT→CT)
-module(ars_tr).
-compile({no_auto_import, [apply/3]}).
-export([apply/3, ids/0, unblock_if_clear/2]).

-spec ids() -> [string()].
ids() ->
    ["TR-K01", "TR-K02", "TR-007", "TR-041", "TR-028", "TR-029", "TR-030", "TR-031", "TR-032",
     "TR-033", "TR-034", "TR-035", "TR-036", "TR-037", "TR-039", "TR-040", "TR-042"] ++ ars_tr_it:ids() ++ ars_tr_ext:ids().

-spec apply(string(), map(), ars_state:state()) ->
          {ok, ars_state:state(), [ars_ledger:posting()], [term()]} | {error, term(), ars_state:state()}.
apply(Id, P, S0) ->
    try case guard(Id, S0) of false -> tr(Id, P, S0); Refused -> Refused end of
        {error, Code} -> {error, Code, S0};
        {ok, Postings, Update, Events} -> commit(Id, P, Postings, Update, Events, S0, S0);
        {ok, Postings, Update, Events, NewAccounts} ->
            %% accounts a transition opens (escrow, locked AT) exist before its postings
            #{accounts := As} = S0,
            commit(Id, P, Postings, Update, Events, S0#{accounts := maps:merge(As, maps:from_list(NewAccounts))}, S0)
    catch
        error:{badkey, K} -> {error, {missing_field, K}, S0};
        error:function_clause -> {error, bad_proposal, S0}
    end.

%% Mechanisms of one Consumer Ring money model are refused under the other (configuration, spec v0.0.5 §5.3).
guard(Id, #{params := P}) ->
    MutualOnly = ["TR-029", "TR-030", "TR-033", "TR-034", "TR-035", "TR-037", "TR-038", "TR-K03", "TR-K04"],
    case maps:get(money_model, P, mutual_credit) =/= mutual_credit andalso lists:member(Id, MutualOnly) of
        true -> {error, not_in_reserve_money_model};
        false -> agent_guard(Id, maps:get(agent_model, P, prefunded))
    end.

%% Prefunding (AT-3) and locked issuance (AT-1) are alternative agent payment models (K-4 / K-4b), not combined.
agent_guard("TR-040", locked_issuance) -> {error, not_in_agent_model};
agent_guard(_, _) -> false.

commit(Id, P, Postings, Update, Events, Pre, S0) ->
            case ars_ledger:post(Postings, Pre) of
                {error, Code} -> {error, Code, S0};
                {ok, S1} ->
                    S2 = Update(track(Id, Postings, S1#{seq := maps:get(seq, S1) + 1})),
                    %% only a transition naming a delivery writes to it, so per-delivery invariants are checked
                    %% for that delivery alone; ars_inv:check/1 (all deliveries) stays for tests and audits
                    Touched = case P of #{delivery_id := D} -> [D]; _ -> [] end,
                    Check = case maps:get(inv, maps:get(params, S2), every) of
                                touched -> ars_inv:check_touched(S2, Touched, [A || {A, _} <- Postings]);
                                every -> ars_inv:check(S2, Touched)
                            end,
                    case Check of
                        ok -> {ok, S2, Postings, Events};
                        {error, V} -> {error, {invariant_violated, V}, S0}
                    end
            end.

none() -> fun(S) -> S end.

%% Activity (balance classes, E-086) and the value of CT payments (velocity by value, E-087).
track(Id, Postings, S = #{active := Act, period := Pd, tx_value := V, accounts := As}) ->
    Act1 = lists:foldl(fun({A, X}, M) when X =/= 0 ->
                               case maps:get(A, As) of #{kind := participant} -> M#{A => Pd}; _ -> M end;
                          (_, M) -> M
                       end, Act, Postings),
    Paid = case lists:member(Id, ["TR-007", "TR-031"]) of
               true -> lists:sum([X || {{ct, _}, X} <- Postings, X > 0]);
               false -> 0
           end,
    S#{active := Act1, tx_value := V + Paid}.
pos(X) -> is_integer(X) andalso X > 0.

%% -- Participants and periods --------------------------------------------------------------------------------------
tr(Id, P, S) when Id =:= "TR-001"; Id =:= "TR-002"; Id =:= "TR-003"; Id =:= "TR-004"; Id =:= "TR-005";
                  Id =:= "TR-009"; Id =:= "TR-012"; Id =:= "TR-017"; Id =:= "TR-K05"; Id =:= "TR-K06";
                  Id =:= "TR-K07"; Id =:= "TR-K08"; Id =:= "TR-K09"; Id =:= "TR-K10" ->
    ars_tr_ext:tr(Id, P, S);
tr(Id, P, S) when Id =:= "TR-S01"; Id =:= "TR-S02"; Id =:= "TR-046"; Id =:= "TR-047"; Id =:= "TR-048";
                  Id =:= "TR-051"; Id =:= "TR-052"; Id =:= "TR-053"; Id =:= "TR-038"; Id =:= "TR-K03"; Id =:= "TR-K04" ->
    ars_tr_it:tr(Id, P, S);

tr("TR-K01", #{id := Id, type := investor} = P, S) ->
    case ars_state:participant(Id, S) of
        undefined -> {ok, [], fun(S1) -> ars_state:add_participant(Id, #{type => investor,
                                                                          eligible => maps:get(eligible, P, false)}, S1) end, []};
        _ -> {error, already_registered}
    end;
tr("TR-K01", #{id := Id, type := T} = P, S) ->
    Known = [household, firm, producer, provider, agent],
    case {ars_state:participant(Id, S), lists:member(T, Known)} of
        {undefined, true} when T =:= agent ->
            Principal = maps:get(principal, P),
            case ars_state:account({ct, Principal}, S) of
                undefined -> {error, principal_needs_ct_account};
                _ -> {ok, [], fun(S1) -> ars_state:add_participant(Id, #{type => agent, principal => Principal}, S1) end, []}
            end;
        {undefined, true} -> {ok, [], fun(S1) -> ars_state:add_participant(Id, maps:merge(#{type => T}, maps:with([rings], P)), S1) end, []};
        {undefined, false} -> {error, unknown_participant_type};
        _ -> {error, already_registered}
    end;

tr("TR-K02", _, S) ->
    %% Period close: the report of the period (total / available money, balance classes, debts by class, payment
    %% value and velocity); then per-period counters restart. No balance and no debt changes (FI-03). The invariants
    %% are checked by apply/3 as for every transition: a failed check refuses the close (RECONCILIATION_FAILED).
    Report = ars_metrics:period_report(S),
    {ok, [], fun(S1) -> S1#{period := maps:get(period, S) + 1, bridged := #{}, tx_value := 0, agent_issued => #{}} end,
     [{period_closed, maps:get(period, S), Report}]};

%% -- Transfers -------------------------------------------------------------------------------------------------------
tr("TR-007", #{from := F, to := T, amount := X}, _S) ->
    transfer(ct, F, T, X);
tr("TR-041", #{from := F, to := T, amount := X}, _S) ->
    transfer(at, F, T, X);

%% -- Energy delivery ---------------------------------------------------------------------------------------------------
tr("TR-028", #{delivery_id := D, producer := Pr, consumer := C, quantity := Q}, S = #{deliveries := Ds}) ->
    case {maps:is_key(D, Ds), ars_state:participant(Pr, S), ars_state:participant(C, S), pos(Q)} of
        {true, _, _, _} -> {error, delivery_id_used};
        {_, #{type := producer}, #{type := CT}, true} when CT =/= agent ->
            {ok, [], fun(S1) -> S1#{deliveries := Ds#{D => #{producer => Pr, consumer => C, quantity => Q,
                                                              attribution => none}}} end, []};
        {_, _, _, false} -> {error, bad_quantity};
        _ -> {error, bad_parties}
    end;

tr("TR-029", #{delivery_id := D}, S = #{deliveries := Ds, params := Pa = #{a_loss := {N, Den}}, blocked := Bl}) ->
    case maps:find(D, Ds) of
        error -> {error, no_such_delivery};
        {ok, #{attribution := A}} when A =/= none -> {error, already_attributed};
        {ok, Dl = #{producer := Pr, consumer := C, quantity := X}} ->
            %% C8 (owner, 13 Dec 2026; params c8 => true): a household is never cut off; blocked, it stays supplied and its
            %% debt grows, only new credit and the bridge stay closed to it (as the Ledger's EnergyMint does)
            Cp = ars_state:participant(C, S),
            Supplied = maps:get(c8, Pa, false) =:= true andalso maps:get(type, Cp, none) =:= household
                       andalso maps:get(rings, Cp, true) =/= false,          % outside the rings (partial adoption): no C8
            case sets:is_element(C, Bl) andalso not Supplied of
                true -> {error, consumer_blocked};
                false ->
                    %% F4 share to the loss fund, only up to its target size (finding F-3; params loss_fund_cap =>
                    %% {Num, Den} of the CT supply): above it, the whole issuance goes to the producer
                    Fund = case maps:get(loss_fund_cap, Pa, none) of
                               none -> X * N div Den;
                               {Cn, Cd} -> max(0, min(X * N div Den,
                                                      (ars_state:supply(ct, S) + X) * Cn div Cd - ars_state:balance({ct, loss_fund}, S)))
                           end,
                    Postings = [{{ct, issuer}, -X}, {{ct, Pr}, X - Fund}] ++ [{{ct, loss_fund}, Fund} || Fund > 0],
                    {ok, Postings,
                     fun(S1 = #{deliveries := Ds1}) ->
                         ars_state:debt_put({delivery, D}, #{debtor => C, kind => delivery, class => performing,
                                                             amount => X, seq => maps:get(seq, S1)},
                                            S1#{deliveries := Ds1#{D := Dl#{attribution := ct_delivery_issuance}}})
                     end, []}
            end
    end;

tr("TR-030", #{debtor := C, amount := X}, S) ->
    Mine = [{Seq, K, A} || {K, #{kind := delivery, amount := A, seq := Seq}} <- ars_state:debts_of(C, S)],
    Total = lists:sum([A || {_, _, A} <- Mine]),
    case pos(X) andalso X =< Total of
        false -> {error, over_debt};
        true ->
            {ok, [{{ct, C}, -X}, {{ct, issuer}, X}],
             fun(S1) -> unblock_if_clear(C, reduce_oldest(Mine, X, S1)) end, []}
    end;

tr("TR-031", #{delivery_id := D}, #{deliveries := Ds}) ->
    case maps:find(D, Ds) of
        error -> {error, no_such_delivery};
        {ok, #{attribution := A}} when A =/= none -> {error, already_attributed};
        {ok, Dl = #{producer := Pr, consumer := C, quantity := X}} ->
            {ok, [{{ct, C}, -X}, {{ct, Pr}, X}], attribute(D, Dl, direct_ct_payment), []}
    end;

tr("TR-032", #{delivery_id := D}, #{deliveries := Ds}) ->
    case maps:find(D, Ds) of
        error -> {error, no_such_delivery};
        {ok, #{attribution := A}} when A =/= none -> {error, already_attributed};
        {ok, Dl = #{producer := Pr, consumer := C, quantity := X}} ->
            {ok, [{{at, C}, -X}, {{at, Pr}, X}], attribute(D, Dl, direct_at_payment), []}
    end;

%% -- Interest-free credit ----------------------------------------------------------------------------------------------
tr("TR-033", #{member := M, limit := L}, S = #{credit := Cr}) ->
    case {ars_state:account({ct, M}, S), is_integer(L) andalso L >= 0} of
        {undefined, _} -> {error, no_ct_account};
        {_, false} -> {error, bad_limit};
        _ -> case drawn(M, S) > L of
                 true -> {error, limit_below_drawn};                     % never cut below drawn balances (§8.5)
                 false -> {ok, [], fun(S1) -> S1#{credit := Cr#{M => #{limit => L}}} end, []}
             end
    end;

tr("TR-034", #{member := M, amount := X}, S = #{credit := Cr, blocked := Bl}) ->
    case {maps:find(M, Cr), pos(X), sets:is_element(M, Bl)} of
        {error, _, _} -> {error, no_credit_line};
        {_, false, _} -> {error, bad_amount};
        {_, _, true} -> {error, member_blocked};
        {{ok, #{limit := L}}, true, false} ->
            case drawn(M, S) + X =< L of
                false -> {error, over_limit};
                true ->
                    {ok, [{{ct, issuer}, -X}, {{ct, M}, X}],
                     fun(S1 = #{debts := Ds}) ->
                         K = {credit, M},
                         Dt = case maps:find(K, Ds) of
                                  {ok, Old = #{amount := A}} -> Old#{amount := A + X};
                                  error -> #{debtor => M, kind => credit, class => performing, amount => X,
                                             seq => maps:get(seq, S1)}
                              end,
                         ars_state:debt_put(K, Dt, S1)
                     end, []}
            end
    end;

tr("TR-035", #{member := M, amount := X}, S) ->
    Owed = drawn(M, S),
    case pos(X) andalso X =< Owed of
        false -> {error, over_debt};
        true ->
            {ok, [{{ct, M}, -X}, {{ct, issuer}, X}],
             fun(S1) -> unblock_if_clear(M, ars_state:debt_reduce({credit, M}, X, S1)) end, []}
    end;

tr("TR-036", #{debt_id := K, to := To}, #{debts := Ds}) ->
    Order = #{performing => 0, delinquent => 1, bad => 2},
    case maps:find(K, Ds) of
        error -> {error, no_such_debt};
        {ok, #{class := From, debtor := Db}} ->
            case maps:is_key(To, Order) andalso maps:get(To, Order) > maps:get(From, Order) of
                false -> {error, bad_classification};
                true ->
                    %% Reclassification changes no amount (FI-04: no penalty); a delinquent debtor is blocked.
                    {ok, [], fun(S1 = #{blocked := Bl}) ->
                                 (ars_state:debt_class(K, To, S1))#{blocked := sets:add_element(Db, Bl)}
                             end, [{classified, K, To}]}
            end
    end;

tr("TR-037", _, #{params := #{loss_model := 'F5'}}) -> {error, use_tr_038_under_f5};
tr("TR-037", #{debt_id := K}, S = #{debts := Ds, params := #{loss_model := Model}}) ->
    Cover = case Model of 'F6' -> {ct, guarantee_pool}; _ -> {ct, loss_fund} end,
    case maps:find(K, Ds) of
        {ok, #{class := bad, amount := Y, debtor := Db}} ->
            F = ars_state:balance(Cover, S),
            W = min(Y, F),
            Rest = Y - W,
            Events = case Rest > 0 of
                         true -> [{ring_state, ct, stress, {bad_debt_remaining, K, Rest}}];
                         false -> [{written_off, K, W}]
                     end,
            Postings = [P || P = {_, D} <- [{Cover, -W}, {{ct, issuer}, W}], D =/= 0],
            {ok, Postings, fun(S1) -> unblock_if_clear(Db, reduce_debt(K, W, S1)) end, Events};
        {ok, _} -> {error, debt_not_bad};
        error -> {error, no_such_debt}
    end;

%% -- Agent Ring, AT-3 prefunded --------------------------------------------------------------------------------------------
tr("TR-039", #{principal := Pr, ceiling := C}, S) ->
    case {ars_state:account({ct, Pr}, S), is_integer(C) andalso C >= 0} of
        {undefined, _} -> {error, no_ct_account};
        {_, false} -> {error, bad_ceiling};
        _ -> {ok, [], fun(S1) -> S1#{ceilings => maps:put(Pr, C, maps:get(ceilings, S1, #{}))} end, []}
    end;

tr("TR-040", #{agent := Ag, amount := X}, S = #{bridged := Br, blocked := Bl}) ->
    case ars_state:participant(Ag, S) of
        #{type := agent, principal := Pr} ->
            Ceiling = maps:get(Pr, maps:get(ceilings, S, #{}), 0),
            Used = maps:get(Pr, Br, 0),
            case {sets:is_element(Pr, Bl), pos(X) andalso Used + X =< Ceiling} of
                %% C8: a restricted principal moves no AVER to its agents (EnergyMint bridge_in, BLOCKED_UNSETTLED_DEBT)
                {true, _} -> {error, principal_blocked};
                {false, false} -> {error, over_principal_ceiling};
                {false, true} ->
                    {ok, [{{ct, Pr}, -X}, {{ct, issuer}, X}, {{at, issuer}, -X}, {{at, Ag}, X}],
                     fun(S1) -> S1#{bridged := maps:put(Pr, Used + X, maps:get(bridged, S1))} end, []}
            end;
        _ -> {error, not_an_agent}
    end;

tr("TR-042", #{holder := H, amount := X}, S = #{bridged := Br}) ->
    case {ars_state:participant(H, S), pos(X)} of
        {_, false} -> {error, bad_amount};
        {#{type := agent, principal := Pr}, true} ->
            Used = maps:get(Pr, Br, 0),
            {ok, [{{at, H}, -X}, {{at, issuer}, X}, {{ct, issuer}, -X}, {{ct, Pr}, X}],
             fun(S1) -> S1#{bridged := maps:put(Pr, max(0, Used - X), maps:get(bridged, S1))} end, []};
        {#{type := T}, true} when T =:= provider; T =:= producer ->
            {ok, [{{at, H}, -X}, {{at, issuer}, X}, {{ct, issuer}, -X}, {{ct, H}, X}], none(), []};
        _ -> {error, cannot_bridge_out}
    end;

tr(_, _, _) -> {error, unknown_transition}.

%% -- helpers ------------------------------------------------------------------------------------------------------------
transfer(Ring, F, T, X) ->
    case pos(X) andalso F =/= T of
        false -> {error, bad_transfer};
        true -> {ok, [{{Ring, F}, -X}, {{Ring, T}, X}], none(), []}
    end.

attribute(D, Dl, Kind) ->
    fun(S1 = #{deliveries := Ds}) -> S1#{deliveries := Ds#{D := Dl#{attribution := Kind}}} end.

drawn(M, #{debts := Ds}) ->
    case maps:find({credit, M}, Ds) of {ok, #{amount := A}} -> A; error -> 0 end.

%% a write-off of zero (empty fund) leaves the debt as it is
reduce_debt(_, 0, S) -> S;
reduce_debt(K, X, S) -> ars_state:debt_reduce(K, X, S).

reduce_oldest([], 0, S) -> S;
reduce_oldest(_, 0, S) -> S;
reduce_oldest([{_, K, A} | Rest], X, S) ->
    Take = min(A, X),
    reduce_oldest(Rest, X - Take, ars_state:debt_reduce(K, Take, S)).

unblock_if_clear(M, S = #{blocked := Bl}) ->
    case [x || {_, #{class := C}} <- ars_state:debts_of(M, S), C =/= performing] of
        [] -> S#{blocked := sets:del_element(M, Bl)};
        _ -> S
    end.
