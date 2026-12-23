%% The day-by-day replay of an individual-participant run, as arsim.replay/1 — the process view's data (and the
%% basis for TechUpgrade's live runs, phase C). Amounts are whole CT/AT for display, rounded down; exact values are
%% in arsim.results/1.
%%
%%   {_, Reports, Replay} = ars_swarm:run_replay(Config, E, Months),
%%   ok = ars_swarm_replay:write("run.json", Meta, Reports, Replay).
-module(ars_swarm_replay).
-export([write/4, to_json/3]).

-define(K, 1000000).

-spec write(file:filename(), map(), [map()], {[map()], map()}) -> ok.
write(File, Meta, Reports, Replay) ->
    file:write_file(File, json:encode(to_json(Meta, Reports, Replay))).

-spec to_json(map(), [map()], {[map()], map()}) -> map().
to_json(Meta, Reports, {Days, Ctx = #{economy := E}}) ->
    maps:merge(base(Meta, Reports, Days, Ctx, E), individual(Days, Ctx)).

base(Meta, Reports, Days, Ctx, E) ->
    Members = lists:foldl(fun(W, M) -> maps:update_with(name(group(W)), fun(X) -> X + 1 end, 1, M) end, #{}, maps:get(who, Ctx)),
    #{format => <<"arsim.replay/1">>,
      run => maps:merge(Meta, #{population => maps:get(population, E), days_per_month => maps:get(days, E),
                                crisis => maps:get(crisis, E, none), crisis_start_month => maps:get(crisis_start_month, E, 2),
                                crisis_months => maps:get(crisis_months, E, 6),
                                closure_start_day => closure_start(E), closure_days => closure_days(E),
                                outage_start_day => outage_start(E), outage_days => outage_days(E),
                                agent_settlement => maps:get(agent_settlement, E, automatic),
                                regions => [#{region => R, households => N} || {R, N} <- maps:get(regions, Ctx)],
                                hq_regions => maps:get(hq, Ctx)}),
      units => #{amounts => <<"whole CT / AT, rounded down, for display; exact values in arsim.results/1">>},
      groups => [#{id => G, members => N} || {G, N} <- lists:sort(maps:to_list(Members#{<<"gate">> => 0, <<"bank">> => 0}))],
      months => [#{month => maps:get(period, R), payment_continuity => maps:get(payment_continuity_milli, R),
                   essential_consumption => maps:get(essential_consumption_milli, R),
                   firms_blocked => maps:get(firms_blocked, R), households_blocked => maps:get(households_blocked, R)}
                 || R <- Reports],
      days => [day(D) || D <- Days]}.

%% replay => individual: every participant and every payment between them

individual(Days, Ctx = #{participants := Ps}) ->
    case lists:any(fun(#{payments := P}) -> P =/= []; (_) -> false end, Days) of
        false -> #{};
        true ->
            Special = [{mint, <<"issuance">>}, {burn, <<"burning">>}, {loss_fund, <<"loss_fund">>},
                       {locked_at, <<"locked_at">>}, {escrow, <<"escrow">>}, {rogue, <<"rogue">>}],
            Index = maps:from_list(lists:zip([W || {W, _} <- Special] ++ [W || {W, _, _, _} <- Ps],
                                             lists:seq(0, length(Special) + length(Ps) - 1))),
            #{participants => [#{i => maps:get(W, Index), kind => L} || {W, L} <- Special]
                              ++ [#{i => maps:get(W, Index), id => name_of(W), kind => K, region => R, class => C}
                                  || {W, K, R, C} <- Ps],
              hq_regions => maps:get(hq, Ctx),
              %% [day, minute of day, from, to, ring (0 CT, 1 AT, 2 bridge), amount in hundredths of a unit]
              payments => [[N, Min, maps:get(Fr, Index, -1), maps:get(To, Index, -1), ring_code(Ring),
                            case Ring of it -> X * 100; _ -> X div 10000 end]
                           || #{day := N, payments := Pay} <- Days, {Min, Fr, To, Ring, X} <- Pay,
                              (Ring =:= it andalso X > 0) orelse X div 10000 > 0]}
    end;
individual(_, _) -> #{}.

ring_code(ct) -> 0;
ring_code(at) -> 1;
ring_code(bridge) -> 2;
ring_code(it) -> 3.

%% Euro amounts of the Gate in cents.
event(Min, "TR-046", #{investor := I, eur_cents := E}, _) -> #{minute => Min, kind => subscription, investor => name_of(I), eur_cents => E};
event(Min, "TR-047", #{series := Sid}, Ev) ->
    #{minute => Min, kind => issue, series => name_of(Sid), units => hd([N || {issued, _, N, _} <- Ev] ++ [0])};
event(Min, "TR-052", #{from := F, to := T, units := U}, Ev) ->
    #{minute => Min, kind => transfer, from => name_of(F), to => name_of(T), units => U,
      eur_cents => hd([X || {transfer_price_eur_cents, X} <- Ev] ++ [0])}.

name_of(W) -> iolist_to_binary(io_lib:format("~w", [W])).

day(D0 = #{day := N, flows := F, stocks := St, debts := Db, blocked := Bl, paid := Pd, conditions := C}) ->
    #{day => N,
      %% IT amounts are units (1 unit = it_unit_kwh of electricity); CT and AT whole units
      flows => [[name(Fr), name(To), Ring, case Ring of it -> X; _ -> X div ?K end]
                || {{Fr, To, Ring}, X} <- lists:sort(maps:to_list(F)), (Ring =:= it andalso X > 0) orelse X div ?K > 0],
      events => [event(Min, Id, P, Ev) || {Min, Id, P, Ev} <- maps:get(events, D0, [])],
      stocks => maps:from_list([{name(G), #{ct => maps:get(ct, V, 0) div ?K, at => maps:get(at, V, 0) div ?K, it => maps:get(it, V, 0),
                                            eur => maps:get(eur, V, 0) div ?K, eur_frozen => maps:get(eur_frozen, V, 0) div ?K}}
                                || {G, V} <- maps:to_list(St)]),
      debts => maps:from_list([{name(G), X div ?K} || {G, X} <- maps:to_list(Db)]),
      blocked => maps:from_list([{name(G), X} || {G, X} <- maps:to_list(Bl)]),
      paid => maps:from_list([{K, [Rq div ?K, P div ?K]} || {K, {Rq, P}} <- maps:to_list(Pd)]),
      conditions => #{generation => maps:from_list([{name({producer, R}), Pct} || {{p, R}, Pct} <- maps:to_list(maps:get(capacity, C))]),
                      firms_losing_demand => maps:get(demand_shifted, C),
                      provider_down => maps:get(provider_down, C),
                      banks_closed => maps:get(banks_closed, C, false),
                      deposits_frozen => maps:get(deposits_frozen, C, false),
                      ledger_down => maps:get(ledger_down, C, false),
                      governance => [iolist_to_binary(io_lib:format("~w", [A])) || A <- maps:get(governance, C)]}}.

%% When a bank closure or a Ledger outage is in force (null for other crises): it starts at the end of month
%% crisis_start_month, i.e. on day crisis_start_month × days_per_month.
closure_start(E = #{crisis := bank_closure}) -> maps:get(crisis_start_month, E, 2) * maps:get(days, E);
closure_start(_) -> null.
closure_days(E = #{crisis := bank_closure}) -> maps:get(closure_days, E, 90);
closure_days(_) -> null.
outage_start(E = #{crisis := ledger_outage}) -> maps:get(crisis_start_month, E, 2) * maps:get(days, E);
outage_start(_) -> null.
outage_days(E = #{crisis := ledger_outage}) -> maps:get(outage_days, E, 3);
outage_days(_) -> null.

%% participant id → group, as the Ledger's group_of/1
group({h, R, _}) -> {households, R};
group({f, R, _}) -> {firms, R};
group(fn) -> national_firm;
group({p, R}) -> {producer, R};
group(dc) -> data_centre;
group(rogue) -> rogue;
group({a, {h, R, _}}) -> {agents, R};
group({i, R, _}) -> {investors, R};
group(X) -> X.

name({G, R}) when is_atom(G), is_integer(R) -> iolist_to_binary([atom_to_list(G), "/", integer_to_list(R)]);
name(G) when is_atom(G) -> atom_to_binary(G);
name(G) -> iolist_to_binary(io_lib:format("~w", [G])).
