%% Results export: the data contract between arsim and the visualisation (TechUpgrade dashboards, a separate
%% "Averato Rings" tenant). Two files per experiment, both self-describing:
%%
%%   <name>.json   #{format => <<"arsim.results/1">>, experiment, created, runs => [Run]}
%%                 Run = #{id, configuration, parameters, seed, phase, final_state, provenance, months => [Month]}
%%   <name>.csv    one row per run × month (columns: csv_columns/0), for spreadsheet and BI tools
%%
%% Amounts are in whole units with six decimals as strings (1 CT = 1 AT = 1 kWh), never floats; ratios are per
%% mille (integers). Simulation output only — never real city or ledger data.
-module(ars_export).
-export([write/3, to_json/2, csv_columns/0, csv_rows/1, month/1, index/1, policy/3]).

-define(FORMAT, <<"arsim.results/1">>).

%% Runs as returned by ars_exp:run/4 (with an economy) or ars_sweep.
-spec write(file:filename(), string(), [map()]) -> {ok, [file:filename()]}.
write(Dir, Name, Runs) ->
    ok = filelib:ensure_path(Dir),
    Json = filename:join(Dir, Name ++ ".json"),
    Csv = filename:join(Dir, Name ++ ".csv"),
    ok = file:write_file(Json, json:encode(to_json(Name, Runs))),
    ok = file:write_file(Csv, [csv_line(csv_columns()) | [csv_line(R) || R <- csv_rows(Runs)]]),
    {ok, [Json, Csv]}.

-spec to_json(string(), [map()]) -> map().
to_json(Name, Runs) ->
    #{format => ?FORMAT, experiment => bin(Name),
      created => bin(calendar:system_time_to_rfc3339(erlang:system_time(second), [{offset, "Z"}])),
      units => #{amounts => <<"decimal string, 1 CT = 1 AT = 1 kWh">>, ratios => <<"per mille">>},
      runs => [run(R) || R <- Runs]}.

run(#{configuration := C, seed := Seed, result := Res, provenance := Prov} = R) ->
    #{id => bin(maps:get(id, R, C)), configuration => bin(C), seed => Seed,
      phase => maps:get(phase, Res), engine => maps:get(engine, Res, econ), profile => maps:get(profile, Res, null),
      parameters => plain(maps:get(economy, Res, #{})),
      final_state => maps:get(final_state, Res, null),
      provenance => plain(Prov),
      months => [month(M) || M <- maps:get(reports, Res, [])]}.

%% One month's report, flattened to plain JSON values.
-spec month(map()) -> map().
month(R) -> maps:merge(core(R), scale(R)).

core(R = #{period := P}) ->
    Pay = maps:get(payments, R, #{}),
    Debts = maps:get(debts, R, #{}),
    Classes = maps:get(ct_classes, R, #{}),
    #{month => P,
      payment_continuity => maps:get(payment_continuity_milli, R, null),
      essential_consumption => maps:get(essential_consumption_milli, R, null),
      velocity => maps:get(velocity_milli, R, null),
      ct_total => amt(maps:get(ct_total, R, 0)), ct_available => amt(maps:get(ct_available, R, 0)),
      at_total => amt(maps:get(at_total, R, 0)),
      ct_classes => maps:from_list([{K, amt(V)} || {K, V} <- maps:to_list(Classes)]),
      loss_fund => amt(maps:get(locked, Classes, 0)),
      debts => [#{kind => K, class => Cl, amount => amt(V)} || {{K, Cl}, V} <- lists:sort(maps:to_list(Debts))],
      payments => maps:from_list([{K, #{requested => amt(Rq), paid => amt(Pd)}}
                                  || {K, #{requested := Rq, paid := Pd}} <- maps:to_list(Pay)])}.

%% cohort engine (ars_scale): population, structure, region groups, Ledger load
scale(R) ->
    lists:foldl(fun maps:merge/2, #{},
                [maps:with([population, regions, cohorts, agents, ledger_tps, transitions_per_day,
                            firms_blocked, households_blocked, max_settle_ms], R),
                 case R of
                     #{groups := G} -> #{groups => maps:map(fun(_, X = #{position := P0}) -> X#{position := amt(P0)} end, G)};
                     _ -> #{}
                 end,
                 %% crisis C-E: what compromised agents took, by principal, against the ceiling
                 case R of
                     #{principal_losses := #{total := T, max := Mx, principals := N, ceiling := C}} ->
                         #{principal_losses => #{total => amt(T), max => amt(Mx), principals => N, ceiling => amt(C)}};
                     _ -> #{}
                 end]).

-spec csv_columns() -> [string()].
csv_columns() ->
    ["run", "configuration", "seed", "month", "payment_continuity", "essential_consumption", "velocity",
     "ct_total", "ct_available", "at_total", "loss_fund", "debt_performing", "debt_delinquent", "debt_bad",
     "credit_owed", "population", "regions", "cohorts", "agents", "ledger_tps",
     "hq_continuity", "other_continuity", "hq_essential", "other_essential", "hq_position", "other_position"]
    ++ lists:append([[atom_to_list(K) ++ "_requested", atom_to_list(K) ++ "_paid"] || K <- kinds()])
    %% added within arsim.results/1, at the end (11 Dec 2026): crisis runs
    ++ ["crisis", "firms_blocked", "households_blocked", "principal_loss_max", "principal_ceiling", "max_settle_ms"].

kinds() -> [energy, essential_energy, wages, purchases, compute, settlement, written_off].

-spec csv_rows([map()]) -> [[iodata()]].
csv_rows(Runs) ->
    [begin
         Pay = maps:get(payments, M, #{}),
         Debts = maps:get(debts, M, #{}),
         ByClass = fun(Cl) -> lists:sum([V || {{_, Cx}, V} <- maps:to_list(Debts), Cx =:= Cl]) end,
         Credit = lists:sum([V || {{credit, _}, V} <- maps:to_list(Debts)]),
         [maps:get(id, R, C), C, integer_to_list(Seed), integer_to_list(maps:get(period, M)),
          num(maps:get(payment_continuity_milli, M, null)), num(maps:get(essential_consumption_milli, M, null)),
          num(maps:get(velocity_milli, M, null)),
          amt(maps:get(ct_total, M, 0)), amt(maps:get(ct_available, M, 0)), amt(maps:get(at_total, M, 0)),
          amt(maps:get(locked, maps:get(ct_classes, M, #{}), 0)),
          amt(ByClass(performing)), amt(ByClass(delinquent)), amt(ByClass(bad)), amt(Credit)]
         ++ [num(maps:get(K, M, null)) || K <- [population, regions, cohorts, agents, ledger_tps]]
         ++ [case M of #{groups := #{G := #{K := V}}} when K =:= position -> amt(V);
                       #{groups := #{G := #{K := V}}} -> num(V);
                       _ -> <<>> end
             || {G, K} <- [{hq, continuity}, {other, continuity}, {hq, essential}, {other, essential},
                           {hq, position}, {other, position}]]
         ++ lists:append([[amt(maps:get(requested, maps:get(K, Pay, #{}), 0)), amt(maps:get(paid, maps:get(K, Pay, #{}), 0))]
                          || K <- kinds()])
         ++ [bin(maps:get(crisis, maps:get(economy, Res, #{}), none)),
             num(maps:get(firms_blocked, M, null)), num(maps:get(households_blocked, M, null)),
             case M of #{principal_losses := #{max := Mx}} -> amt(Mx); _ -> <<>> end,
             case M of #{principal_losses := #{ceiling := Ce}} -> amt(Ce); _ -> <<>> end,
             num(maps:get(max_settle_ms, M, null))]
     end
     || R = #{configuration := C, seed := Seed, result := Res} <- Runs, M <- maps:get(reports, Res, [])].

%% The experiment index of a results directory (index.json): every arsim.results/1 file in it and in its
%% subdirectories, with what a dashboard needs to list it — so new experiments are found without guessing names.
-spec index(file:filename()) -> {ok, file:filename()}.
index(Dir) ->
    Files = lists:sort(filelib:wildcard("**/*.json", Dir)) -- ["index.json"],
    Entries = lists:filtermap(
                fun(Rel) ->
                        {ok, Bin} = file:read_file(filename:join(Dir, Rel)),
                        case catch json:decode(Bin) of
                            #{<<"format">> := ?FORMAT, <<"experiment">> := X, <<"created">> := C, <<"runs">> := Runs} ->
                                Csv = filename:rootname(Rel) ++ ".csv",
                                Uniq = fun(K) -> lists:usort([maps:get(K, R, null) || R <- Runs]) end,
                                {true, #{experiment => X, created => C, json => bin(Rel),
                                         csv => case filelib:is_regular(filename:join(Dir, Csv)) of true -> bin(Csv); false -> null end,
                                         runs => length(Runs), configurations => Uniq(<<"configuration">>),
                                         months => lists:max([0 | [length(maps:get(<<"months">>, R, [])) || R <- Runs]]),
                                         profiles => lists:usort([profile(R) || R <- Runs]),
                                         populations => lists:usort([P || R <- Runs, #{<<"population">> := P} <- [hd(maps:get(<<"months">>, R, [#{}]))]])}};
                            _ -> false
                        end
                end, Files),
    %% process-view replays (arsim.replay/1), added within arsim.index/1
    Replays = lists:filtermap(
                fun(Rel) ->
                        {ok, Bin} = file:read_file(filename:join(Dir, Rel)),
                        case catch json:decode(Bin) of
                            #{<<"format">> := <<"arsim.replay/1">>, <<"run">> := Run, <<"days">> := Days} = R ->
                                {true, #{replay => maps:get(<<"name">>, Run, bin(filename:basename(Rel, ".json"))), json => bin(Rel),
                                         detail => case maps:is_key(<<"participants">>, R) of true -> individual; false -> groups end,
                                         configuration => maps:get(<<"configuration">>, Run, null),
                                         profile => maps:get(<<"profile">>, Run, null), crisis => maps:get(<<"crisis">>, Run, null),
                                         households => maps:get(<<"population">>, Run, null), days => length(Days),
                                         %% pairing (docs/REPLAY_FORMAT.md §6.1), when the replay has them
                                         economy => maps:get(<<"economy">>, Run, null), study => maps:get(<<"study">>, Run, null),
                                         episode => maps:get(<<"episode">>, Run, null), label => maps:get(<<"label">>, Run, null),
                                         pair => maps:get(<<"pair">>, Run, null), sample => maps:get(<<"sample">>, Run, false)}};
                            _ -> false
                        end
                end, Files),
    %% policy studies (arsim.policy/1), added within arsim.index/1
    Policies = lists:filtermap(
                 fun(Rel) ->
                         {ok, Bin} = file:read_file(filename:join(Dir, Rel)),
                         case catch json:decode(Bin) of
                             #{<<"format">> := <<"arsim.policy/1">>, <<"study">> := St, <<"runs">> := Runs} = P ->
                                 {true, #{study => St, json => bin(Rel), title => maps:get(<<"title">>, P, null),
                                          created => maps:get(<<"created">>, P, null), runs => length(Runs),
                                          crises => lists:usort([maps:get(<<"crisis">>, R, null) || R <- Runs]),
                                          levers => lists:usort(lists:append([maps:keys(maps:get(<<"levers">>, R, #{})) || R <- Runs]))}};
                             _ -> false
                         end
                 end, Files),
    %% historical checks (arsim.history_check/1), added within arsim.index/1
    History = lists:filtermap(
                fun(Rel) ->
                        {ok, Bin} = file:read_file(filename:join(Dir, Rel)),
                        case catch json:decode(Bin) of
                            #{<<"format">> := <<"arsim.history_check/1">>, <<"episodes">> := Eps} = H ->
                                {true, #{json => bin(Rel), created => maps:get(<<"created">>, H, null),
                                         episodes => [maps:get(<<"id">>, E) || E <- Eps]}};
                            _ -> false
                        end
                end, Files),
    Out = filename:join(Dir, "index.json"),
    ok = file:write_file(Out, json:encode(#{format => <<"arsim.index/1">>, experiments => Entries, replays => Replays,
                                            policy_studies => Policies, history_checks => History})),
    {ok, Out}.

%% the run's profile; files written before it was recorded carry it as the id's second part ("K-0/agent_heavy/...")
profile(#{<<"profile">> := P}) when is_binary(P) -> P;
profile(#{<<"id">> := Id}) ->
    case binary:split(Id, <<"/">>, [global]) of [_, P | _] -> P; _ -> null end.

%% micro-units → "12.345678"
amt(X) when is_integer(X) ->
    Sign = case X < 0 of true -> "-"; false -> "" end,
    A = abs(X),
    bin(io_lib:format("~s~b.~6..0b", [Sign, A div 1000000, A rem 1000000])).

num(null) -> <<>>;
num(undefined) -> <<>>;
num(N) when is_integer(N) -> integer_to_binary(N).

csv_line(Fields) -> [lists:join($,, [field(F) || F <- Fields]), $\n].
field(F) ->
    B = bin(F),
    case binary:match(B, [<<",">>, <<"\"">>, <<"\n">>]) of
        nomatch -> B;
        _ -> [$", binary:replace(B, <<"\"">>, <<"\"\"">>, [global]), $"]
    end.

bin(B) when is_binary(B) -> B;
bin(A) when is_atom(A) -> atom_to_binary(A);
bin(L) -> unicode:characters_to_binary(L).

%% Any Erlang term → JSON-encodable value (atoms and strings as text, tuples as lists, map keys as text).
plain(M) when is_map(M) -> maps:from_list([{key(K), plain(V)} || {K, V} <- maps:to_list(M)]);
plain(T) when is_tuple(T) -> [plain(X) || X <- tuple_to_list(T)];
plain(L) when is_list(L) ->
    case io_lib:printable_unicode_list(L) of
        true when L =/= [] -> unicode:characters_to_binary(L);
        _ -> [plain(X) || X <- L]
    end;
plain(A) when is_atom(A), A =/= true, A =/= false, A =/= null -> atom_to_binary(A);
plain(X) when is_pid(X); is_reference(X); is_function(X) -> bin(io_lib:format("~p", [X]));
plain(X) -> X.

key(K) when is_atom(K) -> K;
key(K) when is_binary(K) -> K;
key(K) -> bin(io_lib:format("~0p", [K])).

%% A policy study (arsim.policy/1, docs/POLICY_FORMAT.md) from the JSON lines of tools/policy_study.sh, policy_grid.sh or a
%% study script: each run's crisis, the lever values it used (as JSON values), its score, impact and costs.
%% Meta: study, title, question, baseline (map), created, and lever_fields (fields of a line that are lever values when
%% the line has no "value").
-spec policy(file:filename(), file:filename(), map()) -> ok.
policy(Jsonl, Out, Meta) ->
    {ok, Bin} = file:read_file(Jsonl),
    Lines = [json:decode(L) || L <- binary:split(Bin, <<"\n">>, [global]), L =/= <<>>],
    Impact = [<<"continuity_loss">>, <<"employment_loss">>, <<"consumption_loss">>, <<"essential_loss">>, <<"essential_goods_loss">>,
              <<"end_continuity">>, <<"end_employment">>, <<"end_consumption">>, <<"end_essential_goods">>, <<"households_cut_off_max">>,
              <<"households_cut_off">>],
    Costs = [<<"written_off">>, <<"credit_drawn_end">>, <<"bad_debt_end">>, <<"prices_max">>, <<"reserve_size_kwh">>,
             <<"reserve_drawn_kwh">>, <<"reserve_level_min">>],
    LeverFields = [bin(F) || F <- maps:get(lever_fields, Meta, [])],
    Runs = [begin
                Levers = case L of
                             #{<<"value">> := V, <<"lever">> := <<"combined">>} -> term_json(term(V));
                             #{<<"value">> := V, <<"lever">> := <<"baseline">>} when V =:= <<>>; V =:= <<"-">> -> #{};
                             #{<<"value">> := V, <<"lever">> := K} -> #{K => term_json(term(V))};
                             _ -> maps:with(LeverFields, L)
                         end,
                Known = [<<"crisis">>, <<"score">>, <<"lever">>, <<"value">>, <<"sectors_end">> | Impact ++ Costs ++ LeverFields],
                #{crisis => maps:get(<<"crisis">>, L, null), levers => Levers, score => maps:get(<<"score">>, L, null),
                  impact => maps:with(Impact, L), costs => maps:with(Costs, L),
                  sectors_end => maps:get(<<"sectors_end">>, L, null), other => maps:without(Known, L)}
            end || L <- Lines],
    Doc = #{format => <<"arsim.policy/1">>, study => bin(maps:get(study, Meta)), title => bin(maps:get(title, Meta)),
            question => bin(maps:get(question, Meta, <<>>)), created => bin(maps:get(created, Meta)),
            baseline => term_json(maps:get(baseline, Meta, #{})),
            score => <<"continuity_loss + employment_loss + consumption_loss + 10 x essential_loss + 3 x essential_goods_loss; per mille; lower is better">>,
            runs => Runs},
    ok = file:write_file(Out, json:encode(Doc)).

term(V) -> {ok, T, _} = erl_scan:string(binary_to_list(V) ++ "."), {ok, X} = erl_parse:parse_term(T), X.

term_json(M) when is_map(M) -> maps:from_list([{bin(K), term_json(V)} || {K, V} <- maps:to_list(M)]);
term_json(L) when is_list(L) -> [term_json(X) || X <- L];
term_json(T) when is_tuple(T) -> [term_json(X) || X <- tuple_to_list(T)];
term_json(A) when is_atom(A), A =/= true, A =/= false, A =/= null -> atom_to_binary(A);
term_json(X) -> X.
