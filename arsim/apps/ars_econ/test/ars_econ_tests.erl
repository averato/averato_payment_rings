%% The simulated economy (D0): determinism, payment continuity of the human economy in every configuration, the
%% Agent Ring's presence by configuration, and runs through PQCF with provenance.
-module(ars_econ_tests).
-include_lib("eunit/include/eunit.hrl").

-define(GRID, ["K-0", "K-1", "K-2", "K-3", "K-4", "K-4b"]).

small(P) -> maps:merge(ars_econ:profile(P), #{households => 10, firms => 3}).

determinism_test() ->
    {S1, R1} = ars_econ:run(ars_exp_config:grid("K-4"), small(agent_heavy), 3),
    {S2, R2} = ars_econ:run(ars_exp_config:grid("K-4"), small(agent_heavy), 3),
    ?assertEqual(ars_trace:digest(S1), ars_trace:digest(S2)),
    ?assertEqual(R1, R2).

%% The human economy pays its way in every configuration once the first month's start-up is over.
human_economy_continuity_test_() ->
    {timeout, 600,
     [{N, {timeout, 600, fun() ->
              {_, Rs} = ars_econ:run(ars_exp_config:grid(N), small(human), 4),
              [?assert(maps:get(payment_continuity_milli, R) >= 990) || R <- tl(Rs)],
              [?assertEqual(1000, maps:get(essential_consumption_milli, R)) || R <- tl(Rs)]
          end}} || N <- ?GRID]}.

agent_ring_by_configuration_test() ->
    {S0, R0} = ars_econ:run(ars_exp_config:grid("K-0"), small(agent_heavy), 2),
    ?assertEqual([], [x || {_, #{type := agent}} <- maps:to_list(maps:get(participants, S0))]),
    ?assertEqual(0, maps:get(requested, maps:get(compute, maps:get(payments, lists:last(R0))))),
    {S4, R4} = ars_econ:run(ars_exp_config:grid("K-4"), small(agent_heavy), 2),
    ?assert(length([x || {_, #{type := agent}} <- maps:to_list(maps:get(participants, S4))]) > 0),
    #{compute := #{requested := Req, paid := Paid}} = maps:get(payments, lists:last(R4)),
    ?assert(Req > 0 andalso Paid =:= Req),
    %% AT-1: providers' AT is locked until principals settle; prefunding never happens
    {S4b, _} = ars_econ:run(ars_exp_config:grid("K-4b"), small(agent_heavy), 2),
    ?assertEqual(#{}, maps:get(bridged, S4b)).

pqcf_economy_runs_test_() ->
    {timeout, 600, fun() ->
        Opts = #{economy => #{profile => agent_heavy, overrides => #{households => 10, firms => 3}, months => 2}},
        One = ars_exp:run(["K-0", "K-4"], [1], local, Opts#{workers => 1}),
        Two = ars_exp:run(["K-0", "K-4"], [1], local, Opts#{workers => 2}),
        [?assertMatch(#{phase := s3_d0, reports := [_, _], final_state := _}, R) || #{result := R} <- One],
        ?assertEqual([maps:get(final_state, R) || #{result := R} <- One], [maps:get(final_state, R) || #{result := R} <- Two]),
        [?assertMatch(#{}, P) || #{provenance := P} <- One]
    end}.
