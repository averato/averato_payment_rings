%% Results export (data contract arsim.results/1) and the E-16 sweep.
-module(ars_export_tests).
-include_lib("eunit/include/eunit.hrl").

small() -> #{households => 10, firms => 3}.

sweep() ->
    ars_sweep:grid(["K-0", "K-4"], agent_heavy,
                   [maps:merge(small(), #{household_buffer_days => 3, firm_credit_days => C}) || C <- [5, 20]], 3, local).

export_test_() ->
    {timeout, 600, fun() ->
        Runs = sweep(),
        ?assertEqual(4, length(Runs)),
        Dir = filename:join(os:getenv("TMPDIR", "/tmp"), "arsim_export_test"),
        {ok, [Json, Csv]} = ars_export:write(Dir, "t", Runs),
        %% JSON: self-describing, every run with its months and provenance
        D = json:decode(element(2, file:read_file(Json))),
        ?assertMatch(#{<<"format">> := <<"arsim.results/1">>, <<"runs">> := [_, _, _, _]}, D),
        [R | _] = maps:get(<<"runs">>, D),
        ?assertMatch(#{<<"months">> := [_, _, _], <<"provenance">> := #{<<"module">> := <<"ars_run_task">>}}, R),
        [_, M1 | _] = maps:get(<<"months">>, R),
        %% amounts as exact decimal strings, never floats
        ?assertMatch(<<_/binary>>, maps:get(<<"ct_total">>, M1)),
        ?assertMatch({match, _}, re:run(maps:get(<<"ct_total">>, M1), "^-?[0-9]+\\.[0-9]{6}$")),
        %% CSV: header + one row per run × month, same column count everywhere
        {ok, Bin} = file:read_file(Csv),
        Lines = binary:split(Bin, <<"\n">>, [global, trim]),
        ?assertEqual(1 + 4 * 3, length(Lines)),
        Cols = length(ars_export:csv_columns()),
        [?assertEqual(Cols, length(binary:split(L, <<",">>, [global]))) || L <- Lines],
        ok = file:delete(Json), ok = file:delete(Csv), ok = file:del_dir(Dir)
    end}.

%% E-16: deeper interest-free credit never lowers continuity (monotone in credit depth here).
credit_depth_test_() ->
    {timeout, 600, fun() ->
        Runs = sweep(),
        Min = fun(K, C) -> hd([ars_sweep:min_continuity(R) || R = #{configuration := K1, overrides := #{firm_credit_days := C1}} <- Runs,
                                                             K1 =:= K, C1 =:= C]) end,
        [?assert(Min(K, 20) >= Min(K, 5)) || K <- ["K-0", "K-4"]],
        [?assertEqual(999, Min(K, 20)) || K <- ["K-0", "K-4"]]
    end}.

amounts_test() ->
    ?assertMatch(#{ct_total := <<"1.500000">>}, ars_export:month(#{period => 0, ct_total => 1500000})),
    ?assertMatch(#{ct_total := <<"-0.000001">>}, ars_export:month(#{period => 0, ct_total => -1})).
