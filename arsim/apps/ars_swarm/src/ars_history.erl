%% A check of arsim against the crises of 2000-2026 (docs/HISTORY_CHECK.md). An episode of data/history/episodes.json
%% (built by tools/history_episodes.py from Eurostat) gives, month by month, the shocks the economy met (import prices,
%% export demand, external credit, households' consumption) and what happened (employment, real consumption, prices).
%%
%%   run(Episode, euro)   today's economy: no rings protection, the measured shocks only. Its outcomes are compared with
%%                        what happened: the check of the model.
%%   run(Episode, rings)  the same shocks with the recommended parametrization (§13.6a): what the rings would have changed.
-module(ars_history).
-export([episodes/0, run/2, run_line/1, publish/3, replay_config/2]).

-define(WARMUP, 2).

-spec episodes() -> [map()].
episodes() ->
    %% run from arsim/ (or set ARSIM_HISTORY to the file)
    {ok, Bin} = file:read_file(os:getenv("ARSIM_HISTORY", "data/history/episodes.json")),
    maps:get(<<"episodes">>, json:decode(Bin)).

episode(<<"baseline:", N/binary>>) ->
    %% the same economy with no shocks, for N months: the model's own drift, divided out of every episode
    Neutral = #{<<"import_price_pct">> => 100, <<"export_index_pct">> => 100, <<"credit_limit_pct">> => 100,
                <<"consumption_pct">> => 100, <<"employment">> => null, <<"real_consumption">> => null, <<"prices">> => null},
    #{<<"id">> => <<"baseline">>, <<"title">> => <<"No shocks (the model's own drift)">>, <<"geo">> => null,
      <<"months">> => [Neutral#{<<"month">> => integer_to_binary(K)} || K <- lists:seq(1, binary_to_integer(N))]};
episode(Id) -> hd([E || E = #{<<"id">> := I} <- episodes(), I =:= Id]).

config(euro) ->
    #{sectors => true, internal_sectors => [], firm_credit_days => 10, household_essential_credit_days => 0,
      essential_first => false, domestic_credit_follows_stress => true};
config(rings) ->
    #{sectors => true, internal_sectors => [food, health, housing_utilities, services, transport_fuel], firm_credit_days => 80,
      household_essential_credit_days => 30, essential_first => true, energy_reserve_days => 60}.

%% An episode's simulation settings, its number of simulated months and the calendar month of each (for a replay).
-spec replay_config(binary(), euro | rings) -> {map(), pos_integer(), [binary()]}.
replay_config(Id, Mode) ->
    #{<<"months">> := Ms} = episode(Id),
    {config(Id, Mode, Ms), ?WARMUP + length(Ms) - 1,
     [<<"warm-up">> || _ <- lists:seq(1, ?WARMUP - 1)] ++ [maps:get(<<"month">>, M) || M <- Ms]}.

config(_Id, Mode, Ms) ->
    Shocks = [#{import_price_pct => maps:get(<<"import_price_pct">>, M), export_index_pct => maps:get(<<"export_index_pct">>, M),
                credit_limit_pct => maps:get(<<"credit_limit_pct">>, M), consumption_pct => maps:get(<<"consumption_pct">>, M),
                export_price_pct => maps:get(<<"export_price_pct">>, M, 100)}
              || M <- Ms],
    maps:merge(maps:merge(ars_econ:profile(human),
                          #{population => 2000, region_mean => 1000, market => true, agent_settlement => prudent,
                            crisis => history, crisis_start_month => ?WARMUP, history_shocks => Shocks,
                            labour_rule => {output_elasticity, 400}}),
               config(Mode)).

-spec run(binary(), euro | rings) -> map().
run(Id, Mode) ->
    #{<<"months">> := Ms} = Ep = episode(Id),
    Shocks = [#{import_price_pct => maps:get(<<"import_price_pct">>, M), export_index_pct => maps:get(<<"export_index_pct">>, M),
                credit_limit_pct => maps:get(<<"credit_limit_pct">>, M), consumption_pct => maps:get(<<"consumption_pct">>, M),
                export_price_pct => maps:get(<<"export_price_pct">>, M, 100)}
              || M <- Ms],
    E = maps:merge(maps:merge(ars_econ:profile(human),
                              #{population => 2000, region_mean => 1000, market => true, agent_settlement => prudent,
                                crisis => history, crisis_start_month => ?WARMUP, history_shocks => Shocks,
                                %% firms' jobs follow their sales with the euro area's short-run elasticity (Okun, about 0.4)
                                labour_rule => {output_elasticity, 400}}),
                   config(Mode)),
    N = ?WARMUP + length(Ms) - 1,
    {_, Rs} = ars_swarm:run(ars_exp_config:grid("K-4"), E, N),
    %% the model's months from the reference month (the last warmup month) on, rebased to it
    Path = fun(K) -> L = [maps:get(K, maps:get(market, R), null) || R <- lists:nthtail(?WARMUP - 1, Rs)],
                     B = hd(L), [X * 1000 div max(1, B) || X <- L] end,
    %% real consumption as a level (real goods bought), comparable with retail trade volumes
    Model = #{employment => Path(employment), real_consumption => Path(real_goods_bought), prices => Path(price_index)},
    Real = #{K => [maps:get(atom_to_binary(K), M) || M <- Ms] || K <- [employment, real_consumption, prices]},
    #{episode => Id, title => maps:get(<<"title">>, Ep), geo => maps:get(<<"geo">>, Ep), mode => Mode,
      months => [maps:get(<<"month">>, M) || M <- Ms], model => Model, real => Real,
      fit => case Real of
                 #{employment := [null | _]} -> #{};
                 _ -> maps:from_list([{K, fit(maps:get(K, Model), maps:get(K, Real))} || K <- [employment, real_consumption, prices]])
             end,
      cut_off_max => lists:max([maps:get(households_blocked, R) || R <- Rs])}.

%% How close the model's path is to the real one (both per mille of the reference month): the deepest point of each
%% (lowest; for prices the highest), the mean absolute gap, and the correlation of the deviations.
fit(M0, R0) ->
    Pairs = [{M, R} || {M, R} <- lists:zip(M0, R0), is_integer(M), is_integer(R)],
    {Ms, Rs} = lists:unzip(Pairs),
    Corr = case length(Pairs) > 2 of
               true -> corr([float(X) || X <- Ms], [float(X) || X <- Rs]);
               false -> null
           end,
    #{model_min => lists:min(Ms), real_min => lists:min(Rs), model_max => lists:max(Ms), real_max => lists:max(Rs),
      mean_abs_gap => lists:sum([abs(M - R) || {M, R} <- Pairs]) div max(1, length(Pairs)), correlation => Corr}.

corr(Xs, Ys) ->
    N = length(Xs), Mx = lists:sum(Xs) / N, My = lists:sum(Ys) / N,
    Sxy = lists:sum([(X - Mx) * (Y - My) || {X, Y} <- lists:zip(Xs, Ys)]),
    Sx = math:sqrt(lists:sum([(X - Mx) * (X - Mx) || X <- Xs])), Sy = math:sqrt(lists:sum([(Y - My) * (Y - My) || Y <- Ys])),
    case Sx * Sy of Z when Z == 0.0 -> null; Z -> round(1000 * Sxy / Z) / 1000 end.

%% One run, "Episode|Mode", printed as one JSON line.
-spec run_line([string()]) -> no_return().
run_line([Line]) ->
    ok = logger:set_primary_config(level, error),
    [Id, Mode] = string:split(Line, "|"),
    io:format("~s~n", [json:encode(run(list_to_binary(Id), list_to_atom(Mode)))]),
    halt().

%% The historical check as one file (arsim.history_check/1, docs/HISTORY_FORMAT.md): every episode with its shocks, what
%% happened, and the model's paths and fit without the rings (euro) and with them (rings). Jsonl: run_line/1 lines.
-spec publish(file:filename(), file:filename(), binary()) -> ok.
publish(Jsonl, Out, Created) ->
    {ok, Bin} = file:read_file(Jsonl),
    Runs = [json:decode(L) || L <- binary:split(Bin, <<"\n">>, [global]), L =/= <<>>],
    {ok, EpBin} = file:read_file(os:getenv("ARSIM_HISTORY", "data/history/episodes.json")),
    Src = json:decode(EpBin),
    Shock = [<<"import_price_pct">>, <<"export_index_pct">>, <<"credit_limit_pct">>, <<"consumption_pct">>],
    Eps = [begin
               Mine = [R || R = #{<<"episode">> := I} <- Runs, I =:= Id],
               Ms = maps:get(<<"months">>, Ep),
               #{id => Id, title => maps:get(<<"title">>, Ep), geo => maps:get(<<"geo">>, Ep), reference => maps:get(<<"reference">>, Ep),
                 months => [maps:get(<<"month">>, M) || M <- Ms],
                 shocks => maps:from_list([{K, [maps:get(K, M) || M <- Ms]} || K <- Shock]),
                 real => maps:from_list([{K, [maps:get(K, M) || M <- Ms]} || K <- [<<"employment">>, <<"real_consumption">>, <<"prices">>]]),
                 model => maps:from_list([{maps:get(<<"mode">>, R), maps:get(<<"model">>, R)} || R <- Mine]),
                 %% the raw paths (drift not removed): compare the two economies with these (F-22)
                 model_raw => maps:from_list([{maps:get(<<"mode">>, R), maps:get(<<"model_raw">>, R, maps:get(<<"model">>, R))} || R <- Mine]),
                 fit => maps:from_list([{maps:get(<<"mode">>, R), maps:get(<<"fit">>, R)} || R <- Mine])}
           end || Ep = #{<<"id">> := Id} <- maps:get(<<"episodes">>, Src)],
    Doc = #{format => <<"arsim.history_check/1">>, created => Created,
            data => #{source => maps:get(<<"source">>, Src), retrieved => maps:get(<<"retrieved">>, Src), rules => maps:get(<<"rules">>, Src)},
            economies => #{euro => #{description => <<"today's economy: no rings protection">>, parameters => term_json(config(euro))},
                           rings => #{description => <<"the recommended rings parametrization (spec 13.6a)">>, parameters => term_json(config(rings))}},
            episodes => Eps},
    ok = file:write_file(Out, json:encode(Doc)).

term_json(M) when is_map(M) -> maps:from_list([{atom_to_binary(K), term_json(V)} || {K, V} <- maps:to_list(M)]);
term_json(L) when is_list(L) -> [term_json(X) || X <- L];
term_json(A) when is_atom(A), A =/= true, A =/= false -> atom_to_binary(A);
term_json(X) -> X.
