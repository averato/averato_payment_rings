%% The cohort engine (ars_scale): structure, conservation of population, homogeneity of the weighting, and the
%% Agent Ring by configuration. Every run also passes the kernel's full invariant check at the end of each day.
-module(ars_scale_tests).
-include_lib("eunit/include/eunit.hrl").

structure_test() ->
    #{regions := Rs, mult := M, hq := Hq} = ars_scale:structure(maps:merge(ars_scale:defaults(), #{population => 10000000})),
    ?assertEqual(40, length(Rs)),
    ?assertEqual(10000000, lists:sum([N || {_, N} <- Rs])),
    [?assert(A >= B) || {{_, A}, {_, B}} <- lists:zip(lists:droplast(Rs), tl(Rs))],      % largest region first
    ?assert(abs(lists:sum([X || {_, X} <- M]) div length(M) - 1000) =< 2),               % income multipliers average 1
    ?assertEqual([1], Hq).

population_conserved_test() ->
    {_, [R]} = ars_scale:run(ars_exp_config:grid("K-4"), #{population => 1234567}, 1),
    ?assertEqual(1234567, maps:get(population, R)).

%% Doubling every weight (population and region size together) leaves every ratio unchanged.
homogeneity_test_() ->
    {timeout, 300, fun() ->
        Run = fun(P, Rm) -> {_, Rs} = ars_scale:run(ars_exp_config:grid("K-4"),
                                                   maps:merge(ars_econ:profile(agent_heavy), #{population => P, region_mean => Rm}), 3),
                            [{maps:get(payment_continuity_milli, R), maps:get(groups, R)} || R <- Rs] end,
        [{C1, G1} | _] = A = Run(500000, 250000),
        B = Run(1000000, 500000),
        ?assertEqual([C || {C, _} <- A], [C || {C, _} <- B]),
        ?assertEqual(maps:get(continuity, maps:get(other, G1)), maps:get(continuity, maps:get(other, element(2, hd(B))))),
        ?assert(is_integer(C1))
    end}.

agent_ring_by_configuration_test() ->
    {_, [R0]} = ars_scale:run(ars_exp_config:grid("K-0"), maps:merge(ars_econ:profile(agent_heavy), #{population => 500000}), 1),
    ?assertEqual(0, maps:get(agents, R0)),
    {_, [R4]} = ars_scale:run(ars_exp_config:grid("K-4b"), maps:merge(ars_econ:profile(agent_heavy), #{population => 500000}), 1),
    ?assert(maps:get(agents, R4) > 0),
    ?assert(maps:get(ledger_tps, R4) > maps:get(ledger_tps, R0)).
