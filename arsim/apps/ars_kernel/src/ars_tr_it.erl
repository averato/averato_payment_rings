%% Transitions for the Investment Ring, the Gate and the loss models F5/F6 (Payment Rings v0.0.5 §8.6, §10, §11).
%% Called by ars_tr:apply/3 through the same atomic pipeline; each clause returns {ok, Postings, Update, Events} or
%% {error, Code}.
%%
%%   TR-S01 DefineSeries            TR-S02 OpenSeriesAccount       TR-046 SubscribeProjectCapital
%%   TR-047 IssueCapacityShares     TR-048 DeliverShareOutput      TR-051 WriteDownShares
%%   TR-052 TransferShares          TR-053 GateRecord              TR-038 AllocateLossProRata (F5)
%%   TR-K03 LockGuarantee (F6)      TR-K04 ReleaseGuarantee (F6)
%%
%% IT units of a series are a ring of their own, {it, SeriesId}: they never mix with CT, AT or another series.
%% Euros never enter a token ledger: subscriptions and Gate flows are recorded in the external ledger only (C-2).
-module(ars_tr_it).
-export([tr/3, ids/0, gate_classes/0]).

-spec ids() -> [string()].
ids() -> ["TR-S01", "TR-S02", "TR-046", "TR-047", "TR-048", "TR-051", "TR-052", "TR-053", "TR-038", "TR-K03", "TR-K04"].

%% The Gate's authorised classes (§11.1). Currency conversion is not among them, and is refused by name.
-spec gate_classes() -> [atom()].
gate_classes() ->
    [energy_export, energy_import, equipment_import, fuel_import, external_service, electricity_paid_in_euro,
     %% v0.0.6, for crisis C-A: firms' imported inputs and exports of goods, and their external euro credit, all in euros
     %% outside the token rings (no conversion to or from CT/AT/IT)
     goods_import, goods_export, external_credit_draw, external_credit_repayment].

pos(X) -> is_integer(X) andalso X > 0.
none() -> fun(S) -> S end.
log(Rec) -> fun(S = #{external := E}) -> S#{external := [Rec | E]} end.

%% -- Capacity series ---------------------------------------------------------------------------------------------------
tr("TR-S01", #{series := Sid, owner := O, unit := U, p90 := P90, capital_eur := Ce, capital_ct := Cc},
   S = #{series := Ser, accounts := As}) ->
    case {maps:is_key(Sid, Ser), ars_state:participant(O, S), pos(U), pos(P90), pos(Ce), is_integer(Cc) andalso Cc >= 0} of
        {true, _, _, _, _, _} -> {error, series_exists};
        {false, #{type := producer}, true, true, true, true} when P90 >= U ->
            Max = P90 div U,                                          % E-093: issuance capped at the P90 output
            {ok, [], fun(S1) ->
                         S1#{series := Ser#{Sid => #{owner => O, unit => U, p90 => P90, capital_eur => Ce,
                                                     capital_ct => Cc, max_units => Max, issued => 0,
                                                     initial_output => Max * U, remaining_output => Max * U,
                                                     carry => #{}}},
                             accounts := As#{{{it, Sid}, issuer} => #{kind => issuer, owner => system, balance => 0}}}
                     end, []};
        _ -> {error, bad_series}
    end;

tr("TR-S02", #{series := Sid, investor := I}, S) ->
    open_series_account(Sid, I, S);

tr("TR-046", #{series := Sid, investor := I, eur_cents := E}, S = #{series := Ser, subscriptions := Subs}) ->
    case {maps:find(Sid, Ser), ars_state:participant(I, S), pos(E)} of
        {{ok, #{issued := 0, capital_eur := Ce}}, #{type := investor, eligible := true}, true} ->
            Mine = maps:get(Sid, Subs, #{}),
            Total = lists:sum(maps:values(Mine)),
            case Total + E =< Ce of
                false -> {error, over_subscribed};
                true ->
                    Open = case ars_state:account({{it, Sid}, I}, S) of
                               undefined -> fun(S1 = #{accounts := A1}) ->
                                                S1#{accounts := A1#{{{it, Sid}, I} => #{kind => participant, owner => I,
                                                                                         balance => 0}}} end;
                               _ -> none()
                           end,
                    Rec = #{class => project_capital_subscription, series => Sid, investor => I, eur_cents => E},
                    {ok, [], fun(S1) ->
                                 S2 = Open(S1),
                                 (log(Rec))(S2#{subscriptions := Subs#{Sid => maps:update_with(I, fun(X) -> X + E end, E, Mine)}})
                             end, []}
            end;
        {{ok, #{issued := N}}, _, _} when N > 0 -> {error, series_already_issued};
        {error, _, _} -> {error, no_such_series};
        {_, _, false} -> {error, bad_amount};
        _ -> {error, investor_not_eligible}
    end;

tr("TR-047", #{series := Sid}, #{series := Ser, subscriptions := Subs}) ->
    case maps:find(Sid, Ser) of
        {ok, Se = #{issued := 0, max_units := Max, capital_eur := Ce}} ->
            %% E-094/E-095: price = capital / units; each investor's units = contribution / price (floor; the
            %% rounding remainder is not issued — no unit without a matching contribution)
            Alloc = [{I, E * Max div Ce} || {I, E} <- lists:sort(maps:to_list(maps:get(Sid, Subs, #{})))],
            Units = lists:sum([N || {_, N} <- Alloc]),
            case Units > 0 of
                false -> {error, nothing_subscribed};
                true ->
                    Postings = [{{{it, Sid}, issuer}, -Units} | [{{{it, Sid}, I}, N} || {I, N} <- Alloc, N > 0]],
                    {ok, Postings, fun(S1 = #{series := Ser1}) -> S1#{series := Ser1#{Sid := Se#{issued := Units}}} end,
                     [{issued, Sid, Units, {price_eur_cents, Ce, Max}}]}
            end;
        {ok, _} -> {error, series_already_issued};
        error -> {error, no_such_series}
    end;

tr("TR-048", #{series := Sid, delivery_id := D}, S = #{series := Ser, deliveries := Ds}) ->
    case {maps:find(Sid, Ser), maps:find(D, Ds)} of
        {{ok, Se = #{owner := O, unit := U, carry := Carry, remaining_output := Rem}},
         {ok, Dl = #{producer := O, consumer := H, quantity := Q, attribution := none}}} ->
            Holding = ars_state:balance({{it, Sid}, H}, S),
            C0 = maps:get(H, Carry, 0),
            case C0 + Q =< Holding * U of
                false -> {error, over_fulfilment};                   % more than the holder's remaining claim
                true ->
                    Burn = (C0 + Q) div U,
                    Postings = [P || P = {_, X} <- [{{{it, Sid}, H}, -Burn}, {{{it, Sid}, issuer}, Burn}], X =/= 0],
                    {ok, Postings,
                     fun(S1 = #{series := Ser1, deliveries := Ds1}) ->
                         S1#{series := Ser1#{Sid := Se#{carry := Carry#{H => (C0 + Q) rem U}, remaining_output := Rem - Q}},
                             deliveries := Ds1#{D := Dl#{attribution := it_fulfilment}}}
                     end, [{fulfilled, Sid, H, Burn}]}
            end;
        {{ok, _}, {ok, #{attribution := A}}} when A =/= none -> {error, already_attributed};
        {{ok, _}, {ok, _}} -> {error, not_this_series_output};
        _ -> {error, no_such_series_or_delivery}
    end;

tr("TR-051", #{series := Sid, num := N, den := Dn}, #{series := Ser, accounts := As}) ->
    case maps:find(Sid, Ser) of
        {ok, _} when is_integer(N), is_integer(Dn), N > 0, Dn > 0, N =< Dn ->
            Burns = [{Id, B * N div Dn} || {Id = {{it, X}, _}, #{kind := participant, balance := B}} <- maps:to_list(As),
                                           X =:= Sid, B * N div Dn > 0],
            Total = lists:sum([B || {_, B} <- Burns]),
            Postings = [{Id, -B} || {Id, B} <- Burns] ++ [{{{it, Sid}, issuer}, Total} || Total > 0],
            {ok, Postings, none(), [{written_down, Sid, Total}]};
        {ok, _} -> {error, bad_fraction};
        error -> {error, no_such_series}
    end;

tr("TR-052", #{series := Sid, from := F, to := T, units := Un}, S = #{series := Ser}) ->
    case {maps:find(Sid, Ser), ars_state:participant(T, S), ars_state:account({{it, Sid}, T}, S), pos(Un)} of
        {{ok, #{capital_eur := Ce, max_units := Max, initial_output := Init, remaining_output := Rem}},
         #{type := investor, eligible := true}, #{}, true} when F =/= T ->
            %% E-096: the formula price — never a free price (C-2, FI-11). Settled in euros outside the token ledgers.
            Price = Un * Ce * Rem div (Max * Init),
            Rec = #{class => it_transfer_settlement, series => Sid, from => F, to => T, units => Un, eur_cents => Price},
            {ok, [{{{it, Sid}, F}, -Un}, {{{it, Sid}, T}, Un}], log(Rec), [{transfer_price_eur_cents, Price}]};
        {_, #{type := investor, eligible := true}, undefined, _} -> {error, buyer_has_no_series_account};
        {_, _, _, false} -> {error, bad_units};
        _ -> {error, transfer_not_allowed}
    end;

%% -- Gate ----------------------------------------------------------------------------------------------------------------
tr("TR-053", #{class := currency_conversion}, _) ->
    {error, currency_conversion_prohibited};
tr("TR-053", R = #{class := C}, _) ->
    case lists:member(C, gate_classes()) of
        true -> {ok, [], log(R), []};
        false -> {error, unknown_gate_class}
    end;

%% -- Loss models -----------------------------------------------------------------------------------------------------------
%% F5: an unrecoverable delivery debt is allocated to the producer that received its issuance (its creditor).
tr("TR-038", #{debt_id := K = {delivery, D}}, S = #{debts := Ds, deliveries := Dl, params := #{loss_model := 'F5'}}) ->
    case {maps:find(K, Ds), maps:find(D, Dl)} of
        {{ok, #{class := bad, amount := Y, debtor := Db}}, {ok, #{producer := Pr}}} ->
            W = min(Y, ars_state:balance({ct, Pr}, S)),
            Postings = [P || P = {_, X} <- [{{ct, Pr}, -W}, {{ct, issuer}, W}], X =/= 0],
            Events = case Y - W of 0 -> [{loss_allocated, K, Pr, W}];
                                   Rest -> [{loss_allocated, K, Pr, W}, {ring_state, ct, stress, {bad_debt_remaining, K, Rest}}]
                     end,
            {ok, Postings, fun(S1) -> ars_tr:unblock_if_clear(Db, case W of 0 -> S1; _ -> ars_state:debt_reduce(K, W, S1) end) end,
             Events};
        {{ok, _}, _} -> {error, debt_not_bad};
        _ -> {error, no_such_debt}
    end;
tr("TR-038", _, _) -> {error, loss_model_not_f5};

%% F6: voluntary, interest-free guarantees; a member's share of the pool shrinks pro rata with losses drawn.
tr("TR-K03", #{member := M, amount := X}, #{params := #{loss_model := 'F6'}, guarantees := G}) ->
    case pos(X) of
        false -> {error, bad_amount};
        true -> {ok, [{{ct, M}, -X}, {{ct, guarantee_pool}, X}],
                 fun(S1) -> S1#{guarantees := maps:update_with(M, fun(V) -> V + X end, X, G)} end, []}
    end;
tr("TR-K04", #{member := M, amount := X}, S = #{params := #{loss_model := 'F6'}, guarantees := G}) ->
    Contributed = maps:get(M, G, 0),
    TotalC = lists:sum(maps:values(G)),
    Pool = ars_state:balance({ct, guarantee_pool}, S),
    Share = case TotalC of 0 -> 0; _ -> Contributed * Pool div TotalC end,
    case pos(X) andalso X =< Share of
        false -> {error, over_share};
        true ->
            %% contributions are reduced in the proportion withdrawn, so remaining shares stay pro rata
            Reduce = case Share of 0 -> 0; _ -> Contributed * X div Share end,
            {ok, [{{ct, guarantee_pool}, -X}, {{ct, M}, X}],
             fun(S1) -> S1#{guarantees := G#{M := Contributed - Reduce}} end, []}
    end;
tr(Id, _, _) when Id =:= "TR-K03"; Id =:= "TR-K04" -> {error, loss_model_not_f6}.

open_series_account(Sid, I, S = #{series := Ser}) ->
    case {maps:is_key(Sid, Ser), ars_state:participant(I, S), ars_state:account({{it, Sid}, I}, S)} of
        {true, #{type := investor, eligible := true}, undefined} ->
            {ok, [], fun(S1 = #{accounts := A1}) ->
                         S1#{accounts := A1#{{{it, Sid}, I} => #{kind => participant, owner => I, balance => 0}}} end, []};
        {true, #{type := investor, eligible := true}, _} -> {error, account_exists};
        {false, _, _} -> {error, no_such_series};
        _ -> {error, investor_not_eligible}
    end.
