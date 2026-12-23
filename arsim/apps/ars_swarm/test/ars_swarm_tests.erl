%% Individual participants on eSE: the same run however the partitions are scheduled, the human economy paying its
%% way in every configuration, the Agent Ring by configuration, and a Ledger failure stopping the run (eSE itself
%% only logs a failing hook).
-module(ars_swarm_tests).
-include_lib("eunit/include/eunit.hrl").

-define(DAY_NS, 86400000000000).

quiet() -> logger:set_primary_config(level, error).

%% reports without wall-clock measurements (the slowest day's settlement time varies from run to run)
sim(Rs) -> [maps:remove(max_settle_ms, R) || R <- Rs].

same_run_any_partitions_test_() ->
    {timeout, 600, fun() ->
        quiet(),
        E = maps:merge(ars_econ:profile(agent_heavy), #{population => 300, region_mean => 150}),
        [A, B] = [begin {S, Rs} = ars_swarm:run(ars_exp_config:grid("K-4"), E#{partitions => Pt}, 1), {ars_trace:digest(S), sim(Rs)} end
                  || Pt <- [2, 16]],
        ?assertEqual(A, B)
    end}.

human_economy_test_() ->
    {timeout, 900,
     [{N, {timeout, 900, fun() ->
              quiet(),
              {_, Rs} = ars_swarm:run(ars_exp_config:grid(N), maps:merge(ars_econ:profile(human), #{population => 500, region_mean => 500}), 3),
              ?assertEqual(500, maps:get(population, hd(Rs))),
              [?assert(maps:get(payment_continuity_milli, R) >= 980) || R <- tl(Rs)],
              [?assertEqual(1000, maps:get(essential_consumption_milli, R)) || R <- Rs]
          end}} || N <- ["K-0", "K-4", "K-4b"]]}.

agent_ring_by_configuration_test_() ->
    {timeout, 600, fun() ->
        quiet(),
        E = maps:merge(ars_econ:profile(agent_heavy), #{population => 300, region_mean => 300}),
        {_, [R0]} = ars_swarm:run(ars_exp_config:grid("K-0"), E, 1),
        ?assertEqual(0, maps:get(agents, R0)),
        {S4b, [R4b]} = ars_swarm:run(ars_exp_config:grid("K-4b"), E, 1),
        ?assert(maps:get(agents, R4b) > 0),
        ?assertMatch(#{compute := #{paid := P}} when P > 0, maps:get(payments, R4b)),
        ?assertEqual(#{}, maps:get(bridged, S4b))
    end}.

%% A state that breaks an invariant: the Ledger records the failure and refuses further days.
ledger_failure_is_kept_test() ->
    quiet(),
    {S, Ctx, _} = ars_swarm:build(ars_exp_config:grid("K-0"), maps:merge(maps:merge(ars_scale:defaults(), #{hh_per_firm => 20}),
                                                                         #{population => 50, region_mean => 50})),
    {ok, L} = ars_swarm_ledger:start_link(#{state => S#{debt_sum := 1}, ctx => Ctx}),
    unlink(L),
    ok = ars_swarm_ledger:settle(?DAY_NS),
    ?assertMatch({failed, {1, {invariant_violated, _, _}}}, ars_swarm_ledger:status()),
    ok = ars_swarm_ledger:stop().

%% -- Crises -----------------------------------------------------------------------------------------------------------
crisis(Cfg, Profile, Crisis, Extra) ->
    E = maps:merge(maps:merge(ars_econ:profile(Profile), #{population => 400, region_mean => 200, crisis => Crisis,
                                                           crisis_start_month => 1, crisis_months => 1}), Extra),
    ars_swarm:run(ars_exp_config:grid(Cfg), E, 2).

%% Scheduled crises are reproducible too.
crisis_same_run_any_partitions_test_() ->
    {timeout, 900, fun() ->
        quiet(),
        [A, B] = [begin {S, Rs} = crisis("K-4", human, c_d, #{partitions => Pt}), {ars_trace:digest(S), sim(Rs)} end || Pt <- [2, 16]],
        ?assertEqual(A, B)
    end}.

%% C-C: generation −40 %; households are served first, firms lose electricity and sales; normal before.
energy_crisis_test_() ->
    {timeout, 900, fun() ->
        quiet(),
        {_, [Before, During]} = crisis("K-4", human, c_c, #{}),
        ?assertEqual(1000, maps:get(essential_consumption_milli, During)),
        #{energy := #{requested := Rq, paid := Pd}} = maps:get(payments, During),
        ?assert(Pd < Rq),
        ?assert(maps:get(payment_continuity_milli, During) < maps:get(payment_continuity_milli, Before))
    end}.

%% C-E under prefunded agents: what a compromised agent takes is bounded by its principal's ceiling.
agent_disruption_bounded_by_ceiling_test_() ->
    {timeout, 900, fun() ->
        quiet(),
        {_, [_, During]} = crisis("K-4", agent_heavy, c_e, #{}),
        #{total := T, max := Max, ceiling := Ceil} = maps:get(principal_losses, During),
        ?assert(T > 0),
        ?assert(Max =< Ceil)
    end}.

%% A crisis event that fails (here: a participant that does not exist) marks the Ledger failed, which stops the run;
%% eSE itself only logs failing events.
failing_crisis_event_is_kept_test() ->
    quiet(),
    {S, Ctx, _} = ars_swarm:build(ars_exp_config:grid("K-0"), maps:merge(maps:merge(ars_scale:defaults(), #{hh_per_firm => 20}),
                                                                         #{population => 50, region_mean => 50})),
    {ok, L} = ars_swarm_ledger:start_link(#{state => S, ctx => Ctx}),
    unlink(L),
    ok = ars_swarm_crisis:apply({fault, [nobody], {set, generation, 60}}),
    ?assertMatch({failed, {crisis_event, _, _, _}}, ars_swarm_ledger:status()),
    ok = ars_swarm_ledger:stop().

%% Finding F-8: payments from agents below the minimum or beyond their daily count are refused at admission.
rate_limits_test() ->
    Ops = [{{7, {a, h1}, N}, {tr, "TR-041", #{from => {a, h1}, to => dc, amount => A}, none}} || {N, A} <- [{1, 5}, {2, 20000}, {3, 20000}, {4, 20000}]]
          ++ [{{5, {h, 1, 1}, 1}, {tr, "TR-007", #{from => {h, 1, 1}, to => fn, amount => 1}, none}}],
    {Out, Limited} = ars_swarm_ledger:admit(Ops, #{agent_min_payment => 10000, agent_daily_limit => 3}),
    ?assertEqual(2, Limited),                                    % the 5-µAT payment and the 4th payment of the day
    ?assertMatch([{_, {refused, none}}, {_, {tr, _, _, _}}, {_, {tr, _, _, _}}, {_, {refused, none}}, {_, {tr, _, _, _}}], Out).

%% -- AI households (pilot step 3) ---------------------------------------------------------------------------------------
read_decision_test() ->
    ?assertEqual({ok, 12000000, {dc, 1}}, ars_swarm_entity:read_decision(<<"{\"top_up\": 12, \"provider\": \"regional\", \"reason\": \"x\"}">>, {dc, 1})),
    ?assertEqual({ok, 0, dc}, ars_swarm_entity:read_decision(<<"Sure: {\"top_up\": 0, \"provider\": \"national\"} done">>, {dc, 2})),
    ?assertEqual(error, ars_swarm_entity:read_decision(<<"{\"top_up\": -5, \"provider\": \"national\"}">>, {dc, 1})),
    ?assertEqual(error, ars_swarm_entity:read_decision(<<"{\"top_up\": 5, \"provider\": \"moon\"}">>, {dc, 1})),
    ?assertEqual(error, ars_swarm_entity:read_decision(<<"Analysis (fake model): 1a2b">>, {dc, 1})).

%% With eSE's fake model (its answers are not decisions) every AI decision falls back to the rule, and says so.
ai_households_fall_back_to_the_rule_test_() ->
    {timeout, 900, fun() ->
        quiet(),
        E = maps:merge(ars_econ:profile(agent_heavy), #{population => 120, region_mean => 60, hh_per_firm => 10, regional_dcs => true,
                                                         ai_agents => 3, model_backend => {fake, 1}}),
        {_, [R]} = ars_swarm:run(ars_exp_config:grid("K-4"), E, 1),
        #{decisions := N, paths := P, top_up := T, rule_top_up := Rt, regional := Reg} = maps:get(ai, R),
        ?assertEqual(3 * 5, N),                                   % weekly, on days 1, 8, 15, 22, 29
        ?assertEqual(#{<<"unreadable">> => N}, P),
        ?assertEqual(Rt, T),
        ?assertEqual(0, Reg)
    end}.

%% Finding F-10: with essential_first the Ledger caps a top-up at what the household has left after its electricity.
essential_first_caps_top_ups_test_() ->
    {timeout, 300, fun() ->
        quiet(),
        Run = fun(Ess) ->
            E = maps:merge(maps:merge(ars_scale:defaults(), #{hh_per_firm => 20}),
                           maps:merge(ars_econ:profile(agent_heavy), #{population => 50, region_mean => 50})),
            {S0, Ctx0, _} = ars_swarm:build(ars_exp_config:grid("K-4"), E),
            [H | _] = lists:sort(maps:keys(maps:get(agent_of, Ctx0))),
            {_, P, _} = H,
            %% the household owes 100 CT of electricity and holds 99 CT: nothing to spare
            Must = fun(Id, Pr, S) -> {ok, S1, _, _} = ars_tr:apply(Id, Pr, S), S1 end,
            S1 = Must("TR-029", #{delivery_id => d1}, Must("TR-028", #{delivery_id => d1, producer => {p, P}, consumer => H, quantity => 100000000}, S0)),
            S2 = Must("TR-007", #{from => {p, P}, to => H, amount => 99000000}, S1),
            Ctx = Ctx0#{household_kwh => 0, essential_first => Ess},
            {ok, L} = ars_swarm_ledger:start_link(#{state => S2, ctx => Ctx}),
            unlink(L),
            Ag = maps:get(H, maps:get(agent_of, Ctx)),
            true = ets:insert(ars_swarm_props, {{6, H, 1}, {tr, "TR-040", #{agent => Ag, amount => 50000000}, none}}),
            ok = ars_swarm_ledger:settle(86400000000000 * 30),
            At = maps:get(agent_at, ars_swarm_entity:view(H)),
            ok = ars_swarm_ledger:stop(),
            At
        end,
        ?assertEqual(50000000, Run(false)),
        ?assertEqual(0, Run(true))
    end}.

%% C-A: with an external economy, the crisis cuts firms' imported inputs (euros, at the Gate, nothing converts); payments
%% fall with production, households' electricity is untouched, and every euro flow is a Gate record.
external_collapse_test_() ->
    {timeout, 900, fun() ->
        quiet(),
        E = maps:merge(ars_econ:profile(human), #{population => 200, region_mean => 100, hh_per_firm => 10, external_economy => true,
                                                   crisis => c_a, crisis_start_month => 1, crisis_months => 1}),
        {S, [_, During, After]} = ars_swarm:run(ars_exp_config:grid("K-4"), E, 3),
        ?assert(maps:get(import_coverage, maps:get(external, During)) < 1000),
        ?assertEqual(1000, maps:get(import_coverage, maps:get(external, After))),
        ?assertEqual(1000, maps:get(essential_consumption_milli, During)),
        Classes = lists:usort([C || #{class := C} <- maps:get(external, S)]),
        ?assert(lists:member(goods_import, Classes) andalso lists:member(goods_export, Classes)),
        ?assertNot(lists:member(currency_conversion, Classes))
    end}.

%% Market (prices and employment): in C-A, prices rise (cost pass-through, scarcity), employment and real consumption fall.
market_test_() ->
    {timeout, 900, fun() ->
        quiet(),
        E = maps:merge(ars_econ:profile(human), #{population => 200, region_mean => 100, hh_per_firm => 10, external_economy => true,
                                                   market => true, crisis => c_a, crisis_start_month => 1, crisis_months => 1}),
        {_, [Before, During | _]} = ars_swarm:run(ars_exp_config:grid("K-4"), E, 3),
        #{price_index := P0} = maps:get(market, Before),
        #{price_index := P1, employment := Em, real_consumption := Rc} = maps:get(market, During),
        ?assertEqual(1000, P0),
        ?assert(P1 > 1000),
        ?assert(Em =< 1000 andalso Rc < 1000)
    end}.

%% Producing more inside the rings softens the external collapse (C-A): only the imported part of output depends on imports.
internal_share_test_() ->
    {timeout, 900, fun() ->
        quiet(),
        Run = fun(In) ->
            E = maps:merge(ars_econ:profile(human), #{population => 200, region_mean => 100, hh_per_firm => 10, market => true,
                                                       internal_share_pct => In, crisis => c_a, crisis_start_month => 2, crisis_months => 1}),
            %% two normal months first: the impact score measures against the last normal month
            {_, Rs} = ars_swarm:run(ars_exp_config:grid("K-4"), E, 4),
            ars_policy:impact(Rs)
        end,
        #{continuity_loss := Low, consumption_loss := LowC} = Run(95),
        #{continuity_loss := High, consumption_loss := HighC} = Run(20),
        ?assert(Low < High),
        ?assert(LowC < HighC)
    end}.

%% Crisis electricity reserve: in an energy crisis it fills the generation gap and softens the loss of goods.
energy_reserve_test_() ->
    {timeout, 900, fun() ->
        quiet(),
        Run = fun(Days) ->
            E = maps:merge(ars_econ:profile(human), #{population => 200, region_mean => 100, hh_per_firm => 10, market => true,
                                                       crisis => c_c, crisis_start_month => 2, crisis_months => 1, energy_reserve_days => Days}),
            {_, Rs} = ars_swarm:run(ars_exp_config:grid("K-4"), E, 4),
            {ars_policy:impact(Rs), lists:sum([maps:get(drawn_kwh, maps:get(energy_reserve, R, #{}), 0) || R <- Rs])}
        end,
        {#{consumption_loss := NoReserve}, 0} = Run(0),
        {#{consumption_loss := WithReserve}, Drawn} = Run(30),
        ?assert(Drawn > 0),
        ?assert(WithReserve < NoReserve)
    end}.

%% Sectors: producing food and health inside the rings protects them in an external collapse.
sectors_test_() ->
    {timeout, 900, fun() ->
        quiet(),
        Run = fun(Int) ->
            E = maps:merge(ars_econ:profile(human), #{population => 300, region_mean => 150, hh_per_firm => 10, market => true, sectors => true,
                                                       internal_sectors => Int, crisis => c_a, crisis_start_month => 2, crisis_months => 1}),
            {_, Rs} = ars_swarm:run(ars_exp_config:grid("K-4"), E, 4),
            {ars_policy:impact(Rs), maps:get(sectors, maps:get(market, lists:nth(3, Rs)))}
        end,
        {#{essential_goods_loss := Out}, _} = Run([]),
        {#{essential_goods_loss := In}, #{food := Food, health := Health}} = Run([food, health]),
        ?assert(In < Out),
        ?assert(Food >= 1000 andalso Health >= 1000)
    end}.

%% Owner-run agents: they buy services from each other in AT, bring earnings home, and add to their owners' electricity.
owner_agents_test_() ->
    {timeout, 900, fun() ->
        quiet(),
        Run = fun(P) ->
            E = maps:merge(ars_econ:profile(human), #{population => 120, region_mean => 60, hh_per_firm => 10, owner_agents_pct => P}),
            {_, [R]} = ars_swarm:run(ars_exp_config:grid("K-4"), E, 1),
            R
        end,
        R0 = Run(0), R1 = Run(100),
        ?assertEqual(0, maps:get(agents, R0)),
        ?assertEqual(120, maps:get(agents, R1)),
        #{agent_services := #{requested := Rq, paid := Pd}, energy := #{requested := E1}} = maps:get(payments, R1),
        #{energy := #{requested := E0}} = maps:get(payments, R0),
        ?assert(Pd > 0 andalso Pd =< Rq),
        ?assert(E1 > E0),
        ?assertEqual(0, maps:get(requested, maps:get(compute, maps:get(payments, R1))))
    end}.

%% A historical crisis applies its monthly shocks: a consumption cut lowers real consumption, then it recovers.
history_test_() ->
    {timeout, 900, fun() ->
        quiet(),
        N = #{import_price_pct => 100, export_index_pct => 100, credit_limit_pct => 100, consumption_pct => 100},
        Shocks = [N, N#{consumption_pct => 70, import_price_pct => 130, credit_limit_pct => 0}, N],
        E = maps:merge(ars_econ:profile(human), #{population => 200, region_mean => 100, hh_per_firm => 10, market => true, sectors => true,
                                                   crisis => history, crisis_start_month => 1, history_shocks => Shocks}),
        {_, Rs} = ars_swarm:run(ars_exp_config:grid("K-4"), E, 3),
        %% the level of real goods bought (a cut in what households want lowers it; the share of wants met need not fall)
        [C0, C1, C2] = [maps:get(real_goods_bought, maps:get(market, R)) || R <- Rs],
        ?assert(C1 < C0),
        ?assert(C2 > C1)
    end}.

%% Another seed is another draw of the same economy (here: which households run agents); the same seed gives the same
%% draw, and seed 0 the draw of the earlier runs.
seed_redraws_test() ->
    Agents = fun(Seed) ->
        E = maps:merge(maps:merge(ars_scale:defaults(), #{hh_per_firm => 20}),
                       maps:merge(ars_econ:profile(agent_heavy), #{population => 200, region_mean => 100, agent_share_pct => 50,
                                                                    seed => Seed})),
        {_, Ctx, _} = ars_swarm:build(ars_exp_config:grid("K-4"), E),
        lists:sort(maps:keys(maps:get(agent_of, Ctx)))
    end,
    A0 = Agents(0), A1 = Agents(1),
    ?assertNotEqual(A0, A1),
    ?assertEqual(length(A0) div 10, length(A1) div 10),
    ?assertEqual(A1, Agents(1)),
    ?assertEqual(A0, Agents(0)).
