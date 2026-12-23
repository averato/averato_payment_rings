%% Individual participants on eSE (quanterall/eagent-swarm-engine), the arsim kernel as their Ledger.
%%
%% The same city as ars_scale — regions with Zipf sizes, income classes, local firms and a national firm, a producer
%% per region, a national compute provider in the HQ region — but every household, firm and AI agent is its own eSE
%% entity (ars_swarm_entity) deciding for itself, and the Ledger (ars_swarm_ledger) applies what they propose after
%% each simulated day. Local firms employ about hh_per_firm households each; each household buys from three of its
%% region's local firms and from the national firm.
%%
%% One run per Erlang node: eSE's processes are registered by name. Reports: as ars_scale, plus the transitions the
%% Ledger actually applied per day, the slowest day's settlement, blocked firms and households, and principal losses.
%% A crisis (E crisis => c_b | c_c | c_d | c_e, ars_swarm_crisis) is scheduled on eSE's clock before the run starts.
-module(ars_swarm).
-export([build/2, run/3, run_replay/3]).

-define(K, 1000000).
-define(DAY_NS, 86400000000000).

-spec run(ars_exp_config:config() | map(), map(), pos_integer()) -> {ars_state:state(), [map()]}.
run(Config, E0, Months) ->
    {S, Rs, _} = run(Config, E0, Months, false),
    {S, Rs}.

%% A run with its day-by-day replay (ars_swarm_replay:write/4 turns it into arsim.replay/1).
-spec run_replay(ars_exp_config:config() | map(), map(), pos_integer()) -> {ars_state:state(), [map()], {[map()], map()}}.
%% E replay => individual also records every payment between individual participants (small economies).
run_replay(Config, E0, Months) -> run(Config, E0, Months, case maps:get(replay, E0, groups) of individual -> individual; _ -> true end).

run(Config, E0, Months, Replay) ->
    E = owner_agents(sectors(internal_share(maps:merge(maps:merge(ars_scale:defaults(), #{hh_per_firm => 20}), E0)))),
    {S, Ctx0, Specs} = build(Config, E),
    Ctx = maps:merge(Ctx0#{replay => Replay, household_kwh => maps:get(household_kwh_day, E) * ?K,
                           replay_economy => maps:get(replay_economy, E, rings)},
                     maps:with([agent_min_payment, agent_daily_limit, essential_first, energy_reserve_days], E)),
    Crisis = maps:get(crisis, E, none),
    _ = application:load(ese),
    NAi = sets:size(maps:get(ai_households, Ctx)),
    %% AI households ask the model through eSE's gate: its backend, a budget for their level, a record of every answer
    %% (model_log; with model_mode replay a recorded run is replayed exactly), and steps long enough to wait for answers
    Model = case NAi of
                0 -> [];
                _ -> %% default: an OpenAI-compatible server on this machine (ars_model_openai; E's openai overrides it)
                     ok = application:set_env(ars_swarm, openai, maps:get(openai, E, #{base_url => "http://127.0.0.1:18002/v1",
                                                                                       model => "Qwen3-Coder-Next", max_tokens => 200})),
                     [{model_backend, maps:get(model_backend, E, {module, ars_model_openai})},
                      {model_budget, #{household => #{per_sim_minute => max(10, NAi), concurrent => maps:get(model_concurrency, E, 2),
                                                      queue => NAi + 10}}},
                      {model_mode, maps:get(model_mode, E, live)},
                      {step_timeout_ms, 3600000}]
                     ++ [{model_log, F} || F <- [maps:get(model_log, E, undefined)], F =/= undefined]
            end,
    [application:set_env(ese, K, V) || {K, V} <- [{entity, ars_swarm_entity}, {safety_rules, ars_swarm_entity},
                                                   {partitions, maps:get(partitions, E, 16)}, {metrics, false},
                                                   {snapshot_interval_s, 86400 * 365}] ++ Model],
    {ok, Sup} = ese_sup:start_link(),
    unlink(Sup),
    {ok, L} = ars_swarm_ledger:start_link(#{state => S, ctx => Ctx}),
    unlink(L),
    try
        lists:foreach(fun(Spec) -> {ok, _} = ese:start_entity(Spec) end, Specs),
        {ok, C} = ese_clock:start_link(#{run_id => <<"arsim">>, step_ns => ?DAY_NS,
                                         on_step => [{ars_swarm_ledger, settle, []}]}),
        unlink(C),
        Days = maps:get(days, E),
        lists:foreach(fun({N, {Day, Action}}) ->
                              ok = ese_clock:schedule(#{sim_ns => Day * ?DAY_NS, priority => 0, partition => 0,
                                                        event_id => N, mfa => {ars_swarm_crisis, apply, [Action]}})
                      end, lists:enumerate(ars_swarm_crisis:events(Crisis, E, maps:get(crisis_who, Ctx)))),
        lists:foreach(fun(M) ->
                              {ok, _} = ese_clock:step(Days),
                              case ars_swarm_ledger:status() of
                                  ok -> ok;
                                  {failed, Why} -> erlang:error({ledger_failed, M, Why})
                              end
                      end, lists:seq(1, Months)),
        {ars_swarm_ledger:final_state(), ars_swarm_ledger:reports(),
         case Replay of false -> none; _ -> {ars_swarm_ledger:replay(), Ctx#{economy => E}} end}
    after
        catch ese_clock:stop(),
        catch ars_swarm_ledger:stop(),
        stop_sup(Sup),
        [application:unset_env(ese, K) || K <- [entity, safety_rules, partitions, metrics, snapshot_interval_s,
                                                 model_backend, model_budget, model_mode, model_log, step_timeout_ms]]
    end.

stop_sup(Sup) ->
    Ref = monitor(process, Sup),
    exit(Sup, shutdown),
    receive {'DOWN', Ref, process, _, _} -> ok after 30000 -> exit(Sup, kill) end.

%% -- The city of individuals -----------------------------------------------------------------------------------------
-spec build(map(), map()) -> {ars_state:state(), map(), [map()]}.
%% Targeted adoption (adoption_mode => essential | region, with adoption_pct): the adopters are chosen in an order
%% instead of by a random draw, until adoption_pct % of households and firms are in the rings:
%%   essential  firms by sector (food, health, housing and utilities, transport and fuel, services, then the national
%%              firm), each with all its workers
%%   region     region by region, every household and firm of a region
%% A first build gives who works where; the second uses the chosen set.
build(Config, E) ->
    ok = ars_seed:set(maps:get(seed, E, 0)),                          % the draw of this run (ars_seed)
    case {maps:get(adoption_mode, E, random), maps:is_key(adopter_set, E), maps:is_key(adoption_pct, E)} of
        {Mode, false, true} when Mode =/= random ->
            {_, _, Specs} = build1(Config, E),
            build1(Config, E#{adopter_set => targeted(Mode, Specs, maps:get(adoption_pct, E))});
        _ -> build1(Config, E)
    end.

targeted(Mode, Specs, Pct) ->
    %% who works where comes from the firms' staff lists (a household's spec no longer names its employer)
    EmployerOf = maps:from_list([{H, F} || #{kind := firm, who := F, staff := St} <- Specs, {H, _, _} <- St]),
    Hh = [{H, maps:get(H, EmployerOf, none), R} || #{kind := household, who := H, region := R} <- Specs],
    First = lists:min([R || {_, _, R} <- Hh]),
    Firms = [{F, maps:get(sector, S, none), case F of {f, R, _} -> R; _ -> First end} || S = #{kind := firm, who := F} <- Specs],
    Want = (length(Hh) + length(Firms)) * Pct div 100,
    Order = case Mode of
                essential ->
                    Rank = fun(manufactured) -> 9; (none) -> 9; (S) ->
                                   length(lists:takewhile(fun(X) -> X =/= S end,
                                                          [food, health, housing_utilities, transport_fuel, services])) end,
                    [[F | [H || {H, F1, _} <- Hh, F1 =:= F]] || {_, F} <- lists:sort([{{Rank(S), F}, F} || {F, S, _} <- Firms])];
                region ->
                    %% region by region; within a region each firm with its workers, then households working elsewhere
                    Rs = lists:usort([R || {_, _, R} <- Hh]),
                    lists:append([[[F | [H || {H, F1, _} <- Hh, F1 =:= F]] || {F, _, R1} <- Firms, R1 =:= R]
                                  ++ [[H] || {H, F, R1} <- Hh, R1 =:= R, not lists:member(F, [Fx || {Fx, _, Rx} <- Firms, Rx =:= R])]
                                  || R <- Rs])
            end,
    {Set, _} = lists:foldl(fun(Block, {Acc, N}) when N < Want -> {sets:union(Acc, sets:from_list(Block)), N + length(Block)};
                              (_, Done) -> Done
                           end, {sets:new([{version, 2}]), 0}, Order),
    Set.

build1(Config, E) ->
    #{regions := Regions, mult := Mult, hq := Hq} = ars_scale:structure(E),
    MultOf = maps:from_list(Mult),
    C = maps:get(income_classes, E),
    Ns = maps:get(national_share_pct, E),
    Agents = maps:get(agent_payment_model, Config, prefunded),
    Model = case Agents of none -> prefunded; A -> A end,
    maps:get(consumer_money_model, Config, mutual_credit) =:= mutual_credit orelse erlang:error({not_supported_yet, reserve}),
    Params = maps:merge(#{money_model => mutual_credit, agent_model => Model, loss_model => maps:get(loss_model, Config, 'F4'),
                          a_loss => maps:get(loss_share, E), inv => touched},
                        maps:with([loss_fund_cap, at1_period_cap, c8], E)),
    Group = fun(R) -> case lists:member(R, Hq) of true -> hq; false -> other end end,
    Wd = maps:get(wage_day, E) * ?K,
    %% households, per region: national employees by a stable hash, the rest in blocks of C (one of each class) per firm
    Hh0 = lists:append(
           [begin
                Idx = lists:seq(1, N),
                {Nat, Loc} = lists:partition(fun(I) -> ars_seed:h({n, R, I}, 100) < Ns end, Idx),
                Fr = max(1, length(Loc) div maps:get(hh_per_firm, E)),
                Shops = fun(P) -> [{f, R, (P + J) rem Fr + 1} || J <- lists:seq(0, min(2, Fr - 1))] end,
                [household(R, I, P rem C + 1, {f, R, (P div C) rem Fr + 1}, Shops(P), MultOf, Agents, E)
                 || {P, I} <- lists:zip(lists:seq(0, length(Loc) - 1), Loc)]
                ++ [household(R, I, P rem C + 1, fn, Shops(P), MultOf, Agents, E)
                    || {P, I} <- lists:zip(lists:seq(0, length(Nat) - 1), Nat)]
            end || {R, N} <- Regions]),
    %% sectors: each local firm's sector, and each household's firm per sector (manufactured goods from the national firm)
    FirmSector = case maps:get(sectors, E, false) of
                     false -> #{};
                     true -> Local = [{S, Sh} || {S, Sh, _, _} <- maps:get(sector_list, E), S =/= manufactured],
                             %% interleaved in proportion to the shares, so that every region's first firms cover every sector
                             Slots = [{(J + 0.5) / max(1, Sh div 5), S} || {S, Sh} <- Local, J <- lists:seq(0, max(1, Sh div 5) - 1)],
                             Pattern = [S || {_, S} <- lists:sort(Slots)],
                             maps:from_list([{{f, R, K}, lists:nth((K - 1) rem length(Pattern) + 1, Pattern)}
                                             || {R, _} <- Regions,
                                                K <- lists:seq(1, max(1, lists:max([Kk || #{employer := {f, R1, Kk}} <- Hh0, R1 =:= R] ++ [1])))])
                 end,
    Hh = case maps:get(sectors, E, false) of
             false -> Hh0;
             true -> [Hd#{sector_cands => [{S, lists:sort([F || {F = {f, R1, _}, S1} <- maps:to_list(FirmSector), R1 =:= R, S1 =:= S])}
                                           || {S, _, _, _} <- maps:get(sector_list, E), S =/= manufactured],
                          sector_shops => [{S, Sh, case S of
                                                         manufactured -> fn;
                                                         _ -> Cands = case lists:sort([F || {F = {f, R1, _}, S1} <- maps:to_list(FirmSector), R1 =:= R, S1 =:= S]) of
                                                                          [] -> lists:sort([F || {F = {f, R1, _}, _} <- maps:to_list(FirmSector), R1 =:= R]);
                                                                          Cs -> Cs
                                                                      end,
                                                              lists:nth(ars_seed:h({W, S}, length(Cands)) + 1, Cands)
                                                     end} || {S, Sh, _, _} <- maps:get(sector_list, E)]}
                      || Hd = #{who := W, region := R} <- Hh0]
         end,
    Staff = lists:foldl(fun(#{who := H, employer := F, mult := M, region := R}, Acc) ->
                                maps:update_with(F, fun(L) -> [{H, Wd * M div 1000, Group(R), R} | L] end,
                                                 [{H, Wd * M div 1000, Group(R), R}], Acc)
                        end, #{}, Hh),
    ClassOf = maps:from_list([{H, I} || #{who := H, class := I} <- Hh]),
    Top = fun(R) -> [H || #{who := H, region := R1, class := I} <- Hh, R1 =:= R, I >= C - 1] end,
    HqTop = lists:append([Top(R) || R <- Hq]),
    Fk = maps:get(firm_kwh_day, E) * ?K div 5,
    Firms = [{F, lists:reverse(L)} || {F, L} <- lists:sort(maps:to_list(Staff))],
    FirmSpecs = [begin
                     Bill = lists:sum([X || {_, X, _, _} <- L]),
                     Owners = case F of
                                  fn -> HqTop;
                                  {f, _, _} -> [H || {H, _, _, _} <- L, maps:get(H, ClassOf) >= C - 1]
                              end,
                     ByRegion = lists:foldl(fun({_, _, _, R}, M) -> maps:update_with(R, fun(X) -> X + 1 end, 1, M) end, #{}, L),
                     #{who => F, kind => firm, staff => [{H, X, G} || {H, X, G, _} <- L], bill => Bill,
                       external => external_terms(Bill, E, firm_import(F, FirmSector, E)),
                       sector => maps:get(F, FirmSector, case F of fn -> manufactured; _ -> none end),
                       market => maps:get(market, E, false),
                       import_output => maps:get(import_output, E, share),
                       import_share_pct => case maps:get(external_economy, E, false) of true -> firm_import(F, FirmSector, E); false -> 0 end,
                       labour_rule => maps:get(labour_rule, E, wage_bill),
                       job_retention_pct => maps:get(job_retention_pct, E, 0),
                       owners => Owners, region_kwh => [{{p, R}, Fk * Cnt, R} || {R, Cnt} <- lists:sort(maps:to_list(ByRegion))],
                       group => case F of fn -> hq; {f, R, _} -> Group(R) end}
                 end || {F, L} <- Firms],
    AgentList = [{Ag, H, R} || #{who := H, agent := {Ag, _, _}, region := R} <- Hh],
    NAgents = length(AgentList),
    Ak = maps:get(provider_kwh_per_agent_day, E) * ?K,
    [Hq1 | _] = Hq,
    Compute = maps:get(agent_compute_day, E) * ?K,
    %% AI pilot: a data centre in every region (regional_dcs), at a premium over the national one, owned by and buying
    %% electricity in its region; and ai_agents agent owners (a stable sample) deciding through the model
    RegionalDcs = maps:get(regional_dcs, E, false) andalso NAgents > 0,
    Premium = maps:get(regional_dc_premium_pct, E, 10),
    Prices = maps:from_list([{dc, 100} | [{{dc, R}, 100 + Premium} || RegionalDcs, {R, _} <- Regions]]),
    AiHouseholds = sets:from_list(lists:sublist([H || {_, H} <- lists:sort([{ars_seed:h({ai, H}), H} || {_, H, _} <- AgentList])],
                                                maps:get(ai_agents, E, 0)), [{version, 2}]),
    %% Investment Ring: in each region, investors_per_region investors subscribe (in euros, outside the token rings) to
    %% a capacity series of the region's producer; units of it_unit_kwh are fulfilled in kind as their electricity
    NInv = maps:get(investors_per_region, E, 4),
    Unit = maps:get(it_unit_kwh, E, 100) * ?K,
    InvKwh = maps:get(investor_kwh_day, E, 5) * ?K,
    Eur = maps:get(investor_eur_cents, E, 500000),
    Series = [{{solar, R}, R} || NInv > 0, {R, _} <- Regions],
    Investors = [{{i, R, N}, R} || NInv > 0, {R, _} <- Regions, N <- lists:seq(1, NInv)],
    InvSpecs = [#{who => I, kind => investor, region => R, producer => {p, R}, series => {solar, R}, kwh => InvKwh,
                  eur_cents => Eur, partner => {i, R, N rem NInv + 1}, group => Group(R)} || {I = {i, R, N}, R} <- Investors],
    Specs0 = [maps:merge((maps:remove(employer, H))#{group := Group(R), compute => Compute, prices => Prices, hq => Hq,
                                                     ai => sets:is_element(Who, AiHouseholds)},
                         case RegionalDcs of true -> #{regional_dc => {dc, R}}; false -> #{} end)
              || H = #{region := R, who := Who} <- Hh] ++ FirmSpecs ++ InvSpecs
             ++ [#{who => {p, R}, kind => producer, owners => [H || #{who := H, region := R1} <- Hh, R1 =:= R],
                   series => case NInv of 0 -> none; _ -> {solar, R} end} || {R, _} <- Regions]
             ++ [case RegionalDcs of
                     false -> #{who => dc, kind => provider, owners => HqTop, kwh => Ak * NAgents, week => 7 * Ak * NAgents,
                                producer => {p, Hq1}, region => Hq1};
                     true -> #{who => dc, kind => provider, owners => HqTop, kwh_per_at => {Ak, Compute}, producer => {p, Hq1}, region => Hq1}
                 end || NAgents > 0]
             ++ [#{who => {dc, R}, kind => provider, owners => Top(R), kwh_per_at => {Ak * 100, Compute * (100 + Premium)},
                   producer => {p, R}, region => R} || RegionalDcs, {R, _} <- Regions]
             ++ [maps:merge(#{who => Ag, kind => agent, compute => Compute, model => Model, group => Group(R), prices => Prices},
                            case maps:get(owner_agents, E, false) of
                                false -> #{};
                                true -> #{owner_agent => true, want => maps:get(agent_service_ct_day, E, 10) * ?K,
                                          budget => maps:get(agent_budget_week, E) * ?K,
                                          sellers => [S || S <- [element(1, lists:nth(ars_seed:h({Ag, K}, NAgents) + 1, AgentList))
                                                                  || K <- lists:seq(1, 8)], S =/= Ag]}
                            end) || {Ag, _, R} <- AgentList],
    Specs = [Sp#{id => iolist_to_binary(io_lib:format("~w", [W])), sim_ns => 0, days => maps:get(days, E),
                 agent_settlement => maps:get(agent_settlement, E, automatic),
                 rule_provider => maps:get(rule_provider, E, national),
                 model_deadline_ms => maps:get(model_deadline_ms, E, 3600000),
                 market => maps:get(market, E, false),
                 buffer_days => maps:get(household_buffer_days, E), national_share_pct => Ns}
             || Sp = #{who := W} <- Specs0],
    %% the kernel: participants, agent ceilings, firms' credit lines
    Reg = [#{id => dc, type => provider} || NAgents > 0]
          ++ [#{id => {dc, R}, type => provider} || RegionalDcs, {R, _} <- Regions]
          ++ [#{id => rogue, type => provider} || maps:get(crisis, E, none) =:= c_e]
          ++ [#{id => {p, R}, type => producer} || {R, _} <- Regions]
          ++ [#{id => F, type => firm} || {F, _} <- Firms]
          ++ [#{id => H, type => household, rings => adopts(H, E)} || #{who := H} <- Hh]
          ++ [#{id => Ag, type => agent, principal => H} || {Ag, H, _} <- AgentList]
          ++ [#{id => I, type => investor, eligible => true} || {I, _} <- Investors],
    Must = fun(Id, P, S) -> {ok, S1, _, _} = ars_tr:apply(Id, P, S), S1 end,
    S00 = lists:foldl(fun(P, S) -> Must("TR-K01", P, S) end, ars_state:new(Params), Reg),
    %% ten years of the investors' electricity, P90; capital = what they subscribe
    S0 = lists:foldl(fun({Sid, R}, S) ->
                             Mine = [I || {I, R1} <- Investors, R1 =:= R],
                             Must("TR-S01", #{series => Sid, owner => {p, R}, unit => Unit,
                                              p90 => InvKwh * 365 * 10 * length(Mine), capital_eur => Eur * length(Mine),
                                              capital_ct => 0}, S)
                     end, S00, Series),
    Ceil = 5 * max(maps:get(agent_budget_week, E), 7 * maps:get(agent_compute_day, E)) * ?K,
    S1 = lists:foldl(fun({_, H, _}, S) -> Must("TR-039", #{principal => H, ceiling => Ceil}, S) end, S0, AgentList),
    S2a = case maps:get(credit, E) of
              true -> lists:foldl(fun(#{who := F, bill := B}, S) ->
                                          Days = case adopts(F, E) of
                                                     true -> maps:get(firm_credit_days, E);
                                                     false -> maps:get(non_adopter_credit_days, E, 10)
                                                 end,
                                          Must("TR-033", #{member => F, limit => Days * B}, S) end,
                                  S1, [Fs || Fs = #{bill := B} <- FirmSpecs, B > 0]);
              false -> S1
          end,
    %% essential credit for households (household_essential_credit_days): an interest-free line the Ledger draws only to
    %% settle a household's electricity bill when its money does not cover it (month-end settlement)
    S2 = case maps:get(household_essential_credit_days, E, 0) of
             0 -> S2a;
             Dd -> Lim = Dd * maps:get(household_kwh_day, E) * ?K,
                   lists:foldl(fun(#{who := H}, S) -> Must("TR-033", #{member => H, limit => Lim}, S) end, S2a,
                               [Hd || Hd = #{who := H} <- Hh, adopts(H, E)])
         end,
    Ctx = maps:merge(#{days => maps:get(days, E), hq => Hq, regions => Regions,
            households => [{H, R} || #{who := H, region := R} <- Hh],
            region_of => maps:from_list([{H, R} || #{who := H, region := R} <- Hh]),
            debtors => [{H, R} || #{who := H, region := R} <- Hh] ++ [{F, 0} || {F, _} <- Firms] ++ [{dc, 0} || NAgents > 0],
            firms => [{F, B} || #{who := F, bill := B} <- FirmSpecs],
            %% energy_priority [Sector]: these sectors' firms get electricity after households, before other firms
            energy_priority_firms => [F || #{who := F, sector := S} <- FirmSpecs, lists:member(S, maps:get(energy_priority, E, []))],
            who => [W || #{who := W} <- Specs0],
            agent_of => maps:from_list([{H, Ag} || {Ag, H, _} <- AgentList]),
            %% external economy: each firm starts with ten days of imports in euros (outside the token rings)
            eur_start => maps:from_list([{F, {10 * Need, 0}} || #{who := F, external := {Need, _, _}} <- FirmSpecs]),
            ai_households => AiHouseholds,
            ceiling => Ceil,
            %% for the replay: every participant with its kind, region and (households) income class
            participants => [{W, K, region_of(W), maps:get(class, Sp, 0)} || Sp = #{who := W, kind := K} <- Specs0],
            series => [Sid || {Sid, _} <- Series],
            crisis_who => #{producers => [{p, R} || {R, _} <- Regions],
                            local_firms => [F || {F = {f, _, _}, _} <- Firms],
                            firm_bills => maps:from_list([{F, B} || #{who := F, bill := B} <- FirmSpecs]),   % daily wages
                            households => [H || #{who := H} <- Hh],
                            agents => [Ag || {Ag, _, _} <- AgentList],
                            provider => [dc || NAgents > 0],
                            %% only with partial adoption are some participants exempt from today's banks
                            adopters => [W || maps:is_key(adoption_pct, E), W <- [H || #{who := H} <- Hh] ++ [F || {F, _} <- Firms],
                                              adopts(W, E)]}},
          maps:from_list([{adopters, sets:from_list([H || #{who := H} <- Hh, adopts(H, E)])} || maps:is_key(adoption_pct, E)])),
    {S2, Ctx, Specs}.

household(R, I, Class, Employer, Shops, MultOf, Agents, E) ->
    M = maps:get(Class, MultOf),
    Who = {h, R, I},
    Owns = Agents =/= none andalso
           case maps:get(owner_agents, E, false) of
               true -> ars_seed:h({oa, R, I}, 100) < maps:get(owner_agents_pct, E);
               false -> ars_seed:h({a, R, I}, 100000) < maps:get(agent_share_pct, E) * M
           end,
    AgentKwh = case Owns andalso maps:get(owner_agents, E, false) of true -> maps:get(owner_agent_kwh_day, E, 2) * ?K; false -> 0 end,
    %% agent_electricity => non_essential: the agent's computer is a separate delivery, served after firms in a shortage
    {EssKwh, AgKwh} = case maps:get(agent_electricity, E, essential) of
                          essential -> {maps:get(household_kwh_day, E) * ?K + AgentKwh, 0};
                          non_essential -> {maps:get(household_kwh_day, E) * ?K, AgentKwh}
                      end,
    #{who => Who, kind => household, region => R, class => Class, mult => M, employer => Employer, shops => Shops,
      producer => {p, R}, kwh => EssKwh, agent_kwh => AgKwh, smart => Owns andalso maps:get(owner_agents, E, false),
      adopter => adopts(Who, E),
      invest_mode => maps:get(invest_mode, E, none), invest_pct => maps:get(invest_pct, E, 50),
      it_household_pct => maps:get(it_household_pct, E, 20),
      basket => maps:get(basket_day, E) * ?K * M div 1000,
      group => undefined,
      agent => case Owns of
                   true -> {{a, Who}, maps:get(agent_budget_week, E) * ?K, case Agents of locked_issuance -> locked_issuance; _ -> prefunded end};
                   false -> none
               end}.

%% Sectors (sectors => true): the household basket is split into sectors, each with its share of the basket, the imported
%% content it has when produced outside the rings, and whether it is essential. internal_sectors names the sectors
%% produced inside the rings (imported content internal_import_pct, default 5 %). Local firms belong to the local sectors in
%% proportion to their shares; the national firm supplies manufactured goods, so its share of the basket is the national share.
%% Owner-run agents (owner_agents_pct => P): P % of households run their own eagent on their own computer. It shops for its
%% owner (in each sector, the firm with supply and the best price), produces digital services that other owners' agents
%% buy (agent to agent, in AT), and brings its earnings back to its owner's CT weekly. It uses the owner's electricity
%% (owner_agent_kwh_day) and buys no data-centre compute. Each agent wants agent_service_ct_day of others' services a day.
owner_agents(E = #{owner_agents_pct := _}) ->
    Want = maps:get(agent_service_ct_day, E, 10),
    E#{agent_compute_day => 0, provider_kwh_per_agent_day => 0, agent_budget_week => 7 * Want, owner_agents => true};
owner_agents(E) -> E.

-spec default_sectors() -> [{atom(), pos_integer(), non_neg_integer(), boolean()}].
default_sectors() ->
    [{food, 25, 30, true}, {housing_utilities, 15, 10, false}, {health, 10, 60, true},
     {transport_fuel, 10, 70, false}, {manufactured, 20, 80, false}, {services, 20, 5, false}].

sectors(E = #{sectors := true}) ->
    Sec = maps:get(sector_list, E, default_sectors()),
    E#{sector_list => Sec, external_economy => true,
       national_share_pct => hd([Sh || {manufactured, Sh, _, _} <- Sec] ++ [0])};
sectors(E) -> E.

sector_import(S, E) ->
    case lists:member(S, maps:get(internal_sectors, E, [])) of
        true -> maps:get(internal_import_pct, E, 5);
        false -> hd([Imp || {S1, _, Imp, _} <- maps:get(sector_list, E), S1 =:= S])
    end.

%% The share of what is consumed that is produced inside the rings (internal_share_pct): firms' imported content is
%% the rest, and their exports are sized to pay for it (1.1 × imports). Without it, import_share_pct / export_share_pct
%% apply as given (20 / 22).
internal_share(E = #{internal_share_pct := In}) ->
    Imp = 100 - In,
    E#{external_economy => Imp > 0 orelse maps:get(external_economy, E, false), import_share_pct => Imp,
       export_share_pct => Imp * 11 div 10};
internal_share(E) -> E.

%% External economy (E external_economy => true; crisis C-A): a firm's daily euro need for imported inputs and its
%% euro income from exports, in euro cents, sized from its wage bill at a reference price (eur_cents_per_ct, for sizing
%% only: nothing converts), and an external euro credit line of ext_credit_days of imports.
external_terms(Bill, E, ImportPct) ->
    case maps:get(external_economy, E, false) of
        false -> none;
        true ->
            Ct = Bill div ?K,
            Ref = maps:get(eur_cents_per_ct, E, 25),
            Need = Ct * Ref * ImportPct div 100,
            %% exports pay for imports: in proportion when sectors give each firm its own imported content
            Earn = case maps:get(sectors, E, false) of
                       true -> Need * 11 div 10;
                       false -> Ct * Ref * maps:get(export_share_pct, E, 22) div 100
                   end,
            {Need, Earn, maps:get(ext_credit_days, E, 30) * Need}
    end.

%% A firm's imported content (%): its sector's (sectors on), else the economy's import share. With partial adoption,
%% only a firm inside the rings produces its sector inside the rings.
firm_import(F, FirmSector, E) ->
    case maps:get(sectors, E, false) of
        false -> maps:get(import_share_pct, E, 20);
        true -> case adopts(F, E) of
                    true -> sector_import(maps:get(F, FirmSector, manufactured), E);
                    false -> sector_import(maps:get(F, FirmSector, manufactured), E#{internal_sectors => []})
                end
    end.

%% Partial adoption (adoption_pct => P): P % of households and firms, by a stable draw, use the rings (their credit
%% lines, their essential credit, production inside the rings, payments that don't depend on banks); the others stay in
%% today's economy (bank credit of non_adopter_credit_days, no essential credit, normal imports, bank deposits).
%% Without adoption_pct everyone adopts.
adopts(W, E) ->
    case {maps:get(adopter_set, E, none), maps:get(adoption_pct, E, none)} of
        {none, none} -> true;
        {none, P} -> ars_seed:h({adopt, W}, 100) < P;
        {Set, _} -> sets:is_element(W, Set)
    end.

region_of({h, R, _}) -> R;
region_of({f, R, _}) -> R;
region_of({p, R}) -> R;
region_of({i, R, _}) -> R;
region_of({dc, R}) -> R;
region_of({a, W}) -> region_of(W);
region_of(_) -> 0.
