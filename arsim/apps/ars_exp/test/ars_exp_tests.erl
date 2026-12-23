-module(ars_exp_tests).
-include_lib("eunit/include/eunit.hrl").

%% -- CSV ------------------------------------------------------------------------------------------------------------
csv_quotes_commas_newlines_test() ->
    ?assertEqual([[<<"a">>, <<"b,c">>, <<"say \"hi\"">>], [<<"1">>, <<"x\ny">>, <<>>]],
                 ars_csv:parse(<<"a,\"b,c\",\"say \"\"hi\"\"\"\n1,\"x\ny\",\n">>)).

csv_maps_and_bom_test() ->
    ?assertEqual([#{<<"id">> => <<"1">>, <<"name">> => <<"x">>}],
                 ars_csv:maps(<<16#EF, 16#BB, 16#BF, "id,name\r\n1,x\r\n">>)).

%% The specification's own registries load, with the expected sizes and first IDs.
registries_load_test_() ->
    [?_assertEqual(27, length(ars_registry:load(transitions))),
     ?_assertEqual(<<"TR-001">>, maps:get(<<"transition_id">>, hd(ars_registry:load(transitions)))),
     ?_assert(length(ars_registry:load(parameters)) >= 80),
     ?_assert(length(ars_registry:load(state_variables)) >= 60),
     ?_assertEqual(14, length(ars_registry:load(experiments)))].

%% -- Configurations -----------------------------------------------------------------------------------------------------
grid_all_valid_test() ->
    [?assertMatch({ok, _}, ars_exp_config:validate(ars_exp_config:grid(N))) || N <- ars_exp_config:grid_names()].

agent_ring_required_od1_test() ->
    ?assertMatch({error, [{agent_payment_model, {agent_ring_required, _}}]},
                 ars_exp_config:validate(#{agent_payment_model => none})),
    ?assertMatch({ok, #{control := true}}, ars_exp_config:validate(#{agent_payment_model => none, control => true})).

gate_never_converts_c2_test() ->
    ?assertMatch({error, [{gate_model, _}]}, ars_exp_config:validate(#{gate_model => currency_exchange})).

unknown_and_bad_values_test() ->
    {error, E} = ars_exp_config:validate(#{colour => blue, population => 0, seed => -1, loss_model => 'F1'}),
    ?assertEqual([colour, loss_model, population, seed], [K || {K, _} <- E]).

%% -- Runs as PQCF tasks ----------------------------------------------------------------------------------------------------
same_results_any_workers_test_() ->
    {timeout, 60, fun() ->
        One = ars_exp:run(["K-1", "K-4"], [1, 2, 3], local, #{workers => 1}),
        Four = ars_exp:run(["K-1", "K-4"], [1, 2, 3], local, #{workers => 4}),
        ?assertEqual(6, length(One)),
        ?assertEqual([R || #{result := R} <- One], [R || #{result := R} <- Four]),
        %% different seeds and configurations give different digests
        Digests = [D || #{result := #{digest := D}} <- One],
        ?assertEqual(6, length(lists:usort(Digests)))
    end}.

provenance_recorded_test_() ->
    {timeout, 60, fun() ->
        [#{provenance := P}] = ars_exp:run(["K-4"], [42], local, #{}),
        ?assertMatch(#{module := ars_run_task, node := _, pq_version := _,
                       describe := #{simulator := arsim, configuration := "K-4", seed := 42}}, P),
        ?assertEqual(64, byte_size(maps:get(task, P)))
    end}.
