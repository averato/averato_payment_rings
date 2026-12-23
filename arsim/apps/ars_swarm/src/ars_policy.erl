%% Which parameters reduce the effect of a crisis? A crisis-impact score for a run, the levers to try, and one run of a
%% study (one parameter set under one crisis), for tools/policy_study.sh, which runs a study one eSE run per Erlang node
%% and ranks the levers.
%%
%% Impact (all in per mille, lower is better), over the crisis and recovery months against the last normal month:
%%   continuity_loss      average shortfall of payment continuity
%%   employment_loss      average shortfall of employment                 (market on)
%%   consumption_loss     average shortfall of real consumption           (market on)
%%   essential_loss       average shortfall of households' electricity
%%   end_*                the level at the end of the run
%%   score                continuity_loss + employment_loss + consumption_loss + 10 × essential_loss (essentials weigh most)
-module(ars_policy).
-export([levers/0, baseline/0, impact/1, run/2, study_runs/2, grid_runs/2, run_line/1]).

%% The levers: parameter, values to try, and what it means. The baseline value comes first.
-spec levers() -> [{atom(), [term()], binary()}].
levers() ->
    [{internal_share_pct, [80, 40, 60, 95], <<"share of what is consumed that is produced inside the rings (%)">>},
     {household_essential_credit_days, [60, 0, 30, 120], <<"households' interest-free credit for electricity bills (days of consumption)">>},
     {firm_credit_days, [10, 5, 20, 40], <<"firms' interest-free credit (days of their wage bill)">>},
     {household_buffer_days, [3, 1, 6, 10], <<"money households hold before spending more (days of their basket)">>},
     {crisis_credit_cut, [true, false], <<"halve firms' credit limits in a credit crisis">>},
     {loss_fund_cap, [{2, 100}, none, {5, 100}], <<"loss-fund target size (share of the CT supply)">>},
     {essential_first, [true, false], <<"top-ups to agents capped at what is left after essential bills">>},
     {regional_dcs_rule, [national, regional], <<"agents buy compute from the national or their regional data centre">>}].

%% The reference economy of a study: 2,000 households in two regions, K-4, market, external economy, the tested protections.
-spec baseline() -> map().
baseline() ->
    maps:merge(maps:merge(ars_econ:profile(agent_heavy),
                          #{population => 2000, region_mean => 1000, market => true, crisis_start_month => 2, crisis_months => 6,
                            agent_settlement => prudent, regional_dcs => true, months => 12}),
               #{K => hd(Vs) || {K, Vs, _} <- levers()}).

%% Lever values that are not simulator parameters as such.
params(E0) ->
    E1 = case maps:take(regional_dcs_rule, E0) of
             {Rule, E} -> E#{rule_provider => Rule};
             error -> E0
         end,
    case maps:get(loss_fund_cap, E1, none) of
        none -> maps:remove(loss_fund_cap, E1);
        _ -> E1
    end.

%% One run: a configuration, the crisis, and lever values over the baseline.
-spec run(atom(), map()) -> map().
run(Crisis, Levers) ->
    E = params(maps:merge(baseline(), Levers#{crisis => Crisis})),
    {_, Rs} = ars_swarm:run(ars_exp_config:grid("K-4"), E, maps:get(months, E)),
    (impact(Rs))#{crisis => Crisis, levers => Levers}.

%% The runs of a one-at-a-time study: the baseline, then each lever's other values, the rest at baseline.
-spec study_runs(atom(), [atom()] | all) -> [{atom(), map()}].
study_runs(Crisis, Which) ->
    [{Crisis, #{}} | [{Crisis, #{K => V}} || {K, [_ | Others], _} <- levers(), Which =:= all orelse lists:member(K, Which),
                                             V <- Others]].

%% The runs of a grid study: every combination of the given lever values ([{Lever, [Values]}]).
-spec grid_runs(atom(), [{atom(), [term()]}]) -> [{atom(), map()}].
grid_runs(Crisis, Grid) ->
    Combos = lists:foldr(fun({K, Vs}, Acc) -> [M#{K => V} || V <- Vs, M <- Acc] end, [#{}], Grid),
    [{Crisis, C} || C <- Combos].

-spec impact([map()]) -> map().
impact(Rs) ->
    Series = fun(F) -> [F(R) || R <- Rs] end,
    Market = fun(K) -> fun(R) -> maps:get(K, maps:get(market, R, #{}), null) end end,
    Loss = fun(L0) ->
                   L = [X || X <- L0, is_integer(X)],
                   case length(L) >= 3 of
                       false -> {null, null};
                       true -> Base = lists:nth(2, L), Tail = lists:nthtail(2, L),
                               {lists:sum([max(0, Base - X) || X <- Tail]) div length(Tail), lists:last(L)}
                   end
           end,
    {Cl, Ce} = Loss(Series(fun(R) -> maps:get(payment_continuity_milli, R) end)),
    {El, Ee} = Loss(Series(Market(employment))),
    {Rl, Re} = Loss(Series(Market(real_consumption))),
    %% essential goods (sectors on): food and health supplied, weighted by their basket shares (‰, capped at 1000)
    EssGoods = Series(fun(R) -> case maps:get(sectors, maps:get(market, R, #{}), #{}) of
                                    #{food := Fd, health := Hl} -> min(1000, (Fd * 25 + Hl * 10) div 35);
                                    _ -> null
                                end end),
    {Gl, Ge} = Loss(EssGoods),
    Ess = Series(fun(R) -> maps:get(essential_consumption_milli, R) end),
    EssLoss = lists:sum([1000 - X || X <- Ess, is_integer(X)]) div max(1, length(Ess)),
    N = fun(null) -> 0; (X) -> X end,
    #{continuity_loss => Cl, employment_loss => El, consumption_loss => Rl, essential_loss => EssLoss,
      end_continuity => Ce, end_employment => Ee, end_consumption => Re,
      households_cut_off_max => lists:max([maps:get(households_blocked, R) || R <- Rs]),
      %% the costs of a lever: debts written off over the run, credit still drawn at the end (CT), the highest price level
      written_off => lists:sum([maps:get(paid, maps:get(written_off, maps:get(payments, R))) || R <- Rs]) div 1000000,
      credit_drawn_end => lists:sum([V || {{credit, _}, V} <- maps:to_list(maps:get(debts, lists:last(Rs)))]) div 1000000,
      bad_debt_end => lists:sum([V || {{_, bad}, V} <- maps:to_list(maps:get(debts, lists:last(Rs)))]) div 1000000,
      prices_max => lists:max([0 | [P || R <- Rs, P <- [maps:get(price_index, maps:get(market, R, #{}), null)], is_integer(P)]]),
      %% crisis electricity reserve: its size, the energy drawn over the run, its lowest level (‰)
      reserve_size_kwh => lists:max([0 | [maps:get(size_kwh, maps:get(energy_reserve, R, #{}), 0) || R <- Rs]]),
      reserve_drawn_kwh => lists:sum([maps:get(drawn_kwh, maps:get(energy_reserve, R, #{}), 0) || R <- Rs]),
      reserve_level_min => lists:min([1000 | [L || R <- Rs, L <- [maps:get(level_min, maps:get(energy_reserve, R, #{}), null)], is_integer(L)]]),
      essential_goods_loss => Gl, end_essential_goods => Ge,
      sectors_end => maps:get(sectors, maps:get(market, lists:last(Rs), #{}), null),
      score => N(Cl) + N(El) + N(Rl) + 10 * EssLoss + 3 * N(Gl)}.

%% For tools/policy_study.sh: one run from its text form "Crisis|Lever|Value" (Lever "baseline" for none), printed as
%% one JSON line.
-spec run_line([string()]) -> no_return().
run_line([Line]) ->
    ok = logger:set_primary_config(level, error),
    [Cr, L, V] = string:split(Line, "|", all),
    Levers = case L of "baseline" -> #{}; "combined" -> value(V); _ -> #{list_to_atom(L) => value(V)} end,
    R = run(list_to_atom(Cr), Levers),
    io:format("~s~n", [json:encode(maps:merge(maps:without([levers, crisis], R),
                                               #{crisis => list_to_binary(Cr), lever => list_to_binary(L), value => list_to_binary(V)}))]),
    halt().

value(V) -> {ok, T, _} = erl_scan:string(V ++ "."), {ok, X} = erl_parse:parse_term(T), X.
