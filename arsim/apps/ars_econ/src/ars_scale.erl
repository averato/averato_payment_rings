%% Large populations (500 thousand to 100 million households) as weighted cohorts on the same accounting kernel.
%%
%% A cohort is a group of identical members held in one account: every amount is the per-member amount times the
%% cohort's weight, in exact integers. The decision rules are those of ars_econ (D0, deterministic); what changes
%% with size is the structure, through explicit assumptions — every one a parameter:
%%
%%   regions      R = population / region_mean regions, sizes ∝ 1/rank^region_zipf (a few large cities, many small)
%%   income       income_classes classes per region with wage multipliers from a Pareto(pareto_alpha) quantile,
%%                normalised to mean 1; consumption, agent ownership scale with income
%%   firms        each region's local firms (one cohort, owned by the region's top income classes) and one national
%%                firm with branches everywhere, selling national_share of every basket, owned by the top classes of
%%                the headquarters regions (the hq_regions largest)
%%   energy       one producer per region (community-owned: its surplus returns to the region's households)
%%   compute      one national provider whose data centres are in the headquarters regions (energy bought there)
%%
%% Household cohorts: region × income class × employer (local | national). Without the Agent Ring (K-0) no agents.
%% Granularity: a cohort is blocked or served as a whole — results are at cohort resolution, and the resolution test
%% (ars_scale_tests) checks that they do not depend on it.
%%
%% Reports per month: the kernel's period report and payment outcomes (as ars_econ), plus by region group (HQ / other):
%% continuity, net money position (CT held minus debts), and the payment load the Ledger would carry (transactions per
%% second, from per-member payment rates).
-module(ars_scale).
-export([defaults/0, structure/1, build/2, run/3]).

-define(K, 1000000).

-spec defaults() -> map().
defaults() ->
    maps:merge(ars_econ:profile(human),
               #{population => 500000, region_mean => 250000, region_zipf => 1.0, hq_regions => 1,
                 income_classes => 5, pareto_alpha => 3.0, national_share_pct => 40,
                 %% per-member payment rates in the real economy, for the Ledger load estimate
                 purchases_per_day => 2, agent_calls_per_day => 50, inv_check => daily}).

%% -- Structure ----------------------------------------------------------------------------------------------------
-spec structure(map()) -> map().
structure(E) ->
    P = maps:get(population, E),
    R = max(1, round(P / maps:get(region_mean, E))),
    Raw = [1 / math:pow(I, maps:get(region_zipf, E)) || I <- lists:seq(1, R)],
    Sum = lists:sum(Raw),
    Sizes0 = [max(1, floor(P * X / Sum)) || X <- Raw],
    Sizes = [hd(Sizes0) + P - lists:sum(Sizes0) | tl(Sizes0)],
    C = maps:get(income_classes, E),
    Alpha = maps:get(pareto_alpha, E),
    %% Pareto quantile at class midpoints, normalised to mean 1, in per-mille (exact integer arithmetic afterwards)
    Q = [math:pow(1 - (I - 0.5) / C, -1 / Alpha) || I <- lists:seq(1, C)],
    Mean = lists:sum(Q) / C,
    Mult = [round(1000 * X / Mean) || X <- Q],
    Hq = lists:seq(1, min(R, maps:get(hq_regions, E))),
    #{regions => lists:zip(lists:seq(1, R), Sizes), mult => lists:zip(lists:seq(1, C), Mult), hq => Hq}.

%% -- Building -------------------------------------------------------------------------------------------------------
-spec build(map(), map()) -> {ars_state:state(), map()}.
build(Config, E) ->
    St = #{regions := Regions, mult := Mult, hq := Hq} = structure(E),
    C = maps:get(income_classes, E),
    Ns = maps:get(national_share_pct, E),
    Agents = maps:get(agent_payment_model, Config, prefunded),
    Money = case maps:get(consumer_money_model, Config, mutual_credit) of reserve -> reserve_rc1; M -> M end,
    Money =:= mutual_credit orelse erlang:error({not_supported_yet, reserve_at_scale}),
    Params = maps:merge(#{money_model => Money, agent_model => case Agents of none -> prefunded; A -> A end,
               loss_model => maps:get(loss_model, Config, 'F4'), a_loss => maps:get(loss_share, E), inv => touched},
                        maps:with([loss_fund_cap, at1_period_cap], E)),
    %% household cohorts: weight = members
    Hh = [#{id => {h, R, I, Emp}, region => R, class => I, employer => Emp, mult => maps:get(I, maps:from_list(Mult)),
            weight => W}
          || {R, N} <- Regions, I <- lists:seq(1, C), {Emp, Share} <- [{local, 100 - Ns}, {national, Ns}],
             %% whole members: the national firm's share rounded down, the local firms take the rest
             W <- [case Emp of national -> split(N, C, I) * Share div 100;
                               local -> split(N, C, I) - split(N, C, I) * (100 - Share) div 100 end],
             W > 0],
    AgentPct = maps:get(agent_share_pct, E),
    Owners = case Agents of
                 none -> [];
                 _ -> [{H, Aw} || H = #{weight := W, mult := M} <- Hh,
                                  Aw <- [min(W, W * AgentPct * M div 100000)], Aw > 0]
             end,
    Reg = [#{id => dc, type => provider}, #{id => fn, type => firm}]
          ++ [#{id => {p, R}, type => producer} || {R, _} <- Regions]
          ++ [#{id => {f, R}, type => firm} || {R, _} <- Regions]
          ++ [#{id => Id, type => household} || #{id := Id} <- Hh]
          ++ [#{id => {a, Id}, type => agent, principal => Id} || {#{id := Id}, _} <- Owners],
    S0 = lists:foldl(fun(P, S) -> must("TR-K01", P, S) end, ars_state:new(Params), Reg),
    Staff = staff(Hh),
    Wage = fun(Firm) -> lists:sum([maps:get(wage_day, E) * ?K * M div 1000 * W || #{weight := W, mult := M} <- maps:get(Firm, Staff, [])]) end,
    Ceil = fun(Aw) -> 5 * max(maps:get(agent_budget_week, E), 7 * maps:get(agent_compute_day, E)) * ?K * Aw end,
    S1 = lists:foldl(fun({#{id := Id}, Aw}, S) -> must("TR-039", #{principal => Id, ceiling => Ceil(Aw)}, S) end, S0, Owners),
    Firms = [fn | [{f, R} || {R, _} <- Regions]],
    S2 = case maps:get(credit, E) of
             true -> lists:foldl(fun(F, S) -> must("TR-033", #{member => F, limit => maps:get(firm_credit_days, E) * Wage(F)}, S) end,
                                 S1, [F || F <- Firms, Wage(F) > 0]);
             false -> S1
         end,
    Ctx = St#{e => E, hh => Hh, owners => Owners, staff => Staff, firms => Firms,
              byid => maps:from_list([{Id, H} || H = #{id := Id} <- Hh]),
              region_of => maps:from_list([{Id, R} || #{id := Id, region := R} <- Hh]),
              top => [Id || #{id := Id, class := I} <- Hh, I >= C - 1],
              %% precomputed per region, so a simulated day is linear in the number of cohorts
              region_hh => group_by([{R, Id} || #{id := Id, region := R} <- Hh]),
              region_top => group_by([{R, Id} || #{id := Id, region := R, class := I} <- Hh, I >= C - 1]),
              branches => maps:to_list(lists:foldl(fun(#{region := R, employer := Emp, weight := W}, M) ->
                                                           F = case Emp of local -> {f, R}; national -> fn end,
                                                           maps:update_with({F, R}, fun(X) -> X + W end, W, M)
                                                   end, #{}, Hh)),
              locked => maps:get(agent_model, Params) =:= locked_issuance, hq_set => Hq},
    {S2, Ctx}.

group_by(Pairs) -> lists:foldl(fun({K, V}, M) -> maps:update_with(K, fun(L) -> [V | L] end, [V], M) end, #{}, Pairs).

split(N, C, I) -> N div C + case I =< N rem C of true -> 1; false -> 0 end.

staff(Hh) ->
    lists:foldl(fun(H = #{region := R, employer := Emp}, M) ->
                        F = case Emp of local -> {f, R}; national -> fn end,
                        maps:update_with(F, fun(L) -> [H | L] end, [H], M)
                end, #{}, Hh).

must(Id, P, S) ->
    case ars_tr:apply(Id, P, S) of
        {ok, S1, _, _} -> S1;
        {error, Code, _} -> erlang:error({setup_failed, Id, P, Code})
    end.

try_tr(Id, P, S) ->
    case ars_tr:apply(Id, P, S) of
        {ok, S1, _, _} -> {ok, S1};
        {error, {invariant_violated, V}, _} -> erlang:error({invariant_violated, Id, P, V});
        {error, Code, _} -> {error, Code}
    end.

pay(From, To, X, S) when X > 0 ->
    case try_tr("TR-007", #{from => From, to => To, amount => X}, S) of {ok, S1} -> S1; {error, _} -> S end;
pay(_, _, _, S) -> S.

%% -- Running --------------------------------------------------------------------------------------------------------
-spec run(ars_exp_config:config() | map(), map(), pos_integer()) -> {ars_state:state(), [map()]}.
run(Config, E0, Months) ->
    E = maps:merge(defaults(), E0),
    {S0, Ctx} = build(Config, E),
    {S, Rs} = lists:foldl(fun(M, {S1, Acc}) -> {S2, R} = month(M, S1, Ctx), {S2, [R | Acc]} end,
                          {S0, []}, lists:seq(0, Months - 1)),
    {S, lists:reverse(Rs)}.

month(M, S0, Ctx = #{e := E}) ->
    Days = maps:get(days, E),
    {S1, A1} = lists:foldl(fun(D, {S, A}) -> day(M * Days + D, D, S, A, Ctx) end, {S0, #{}}, lists:seq(1, Days)),
    {S2, A2} = month_end(S1, A1, Ctx),
    full_check(S2, month_end),
    {ok, S3, _, [{period_closed, _, Report}]} = ars_tr:apply("TR-K02", #{}, S2),
    {S3, maps:merge(Report, outcomes(A2, S3, Ctx))}.

full_check(S, When) ->
    case ars_inv:check(S) of
        ok -> ok;
        {error, V} -> erlang:error({invariant_violated, When, V})
    end.

count(Kind, Group, Req, Paid, A) ->
    lists:foldl(fun(K, Acc) -> maps:update_with(K, fun({R0, P0}) -> {R0 + Req, P0 + Paid} end, {Req, Paid}, Acc) end,
                A, [Kind, {Kind, Group}]).

group(R, #{hq_set := Hq}) -> case lists:member(R, Hq) of true -> hq; false -> other end.

day(N, D, S0, A0, Ctx = #{e := E, hh := Hh, owners := Owners}) ->
    Hk = maps:get(household_kwh_day, E) * ?K,
    Fk = maps:get(firm_kwh_day, E) * ?K div 5,                       % per employee (a firm of five)
    Ak = maps:get(provider_kwh_per_agent_day, E) * ?K,
    AgentsTotal = lists:sum([Aw || {_, Aw} <- Owners]),
    [Hq1 | _] = maps:get(hq, Ctx),
    %% 1. energy: households, firms' branches per region, the provider's data centres in the first HQ region
    Deliveries = [{{p, R}, Id, Hk * W, R} || #{id := Id, region := R, weight := W} <- Hh]
                 ++ [{{p, R}, F, Fk * W, R} || {{F, R}, W} <- maps:get(branches, Ctx)]
                 ++ [{{p, Hq1}, dc, Ak * AgentsTotal, Hq1} || AgentsTotal > 0],
    {S1, A1} = lists:foldl(fun({P, C, Q, R}, Acc) when Q > 0 -> energy(N, P, C, Q, R, Acc, Ctx); (_, Acc) -> Acc end,
                           {S0, A0}, Deliveries),
    S2 = return_at(S1, Ctx),
    {S3, A3} = wages(S2, A1, Ctx),
    S4 = distribute(D, S3, Ctx),
    {S5, A5} = lists:foldl(fun(H, Acc) -> spend(H, D, Acc, Ctx) end, {S4, A3}, Hh),
    {S6, A6} = agents(D, S5, A5, Ctx),
    case maps:get(inv_check, E) of daily -> full_check(S6, {day, N}); _ -> ok end,
    {S6, A6}.

energy(N, P, C, Q, R, {S, A}, Ctx) ->
    Id = {N, P, C},
    {ok, S1} = try_tr("TR-028", #{delivery_id => Id, producer => P, consumer => C, quantity => Q}, S),
    Attempt = case C of
                  dc -> case try_tr("TR-032", #{delivery_id => Id}, S1) of
                            {ok, X} -> {ok, X};
                            _ -> try_tr("TR-029", #{delivery_id => Id}, S1)
                        end;
                  _ -> try_tr("TR-029", #{delivery_id => Id}, S1)
              end,
    G = group(R, Ctx),
    Ess = is_tuple(C) andalso element(1, C) =:= h,
    case Attempt of
        {ok, S2} -> {S2, ess(Ess, G, Q, Q, count(energy, G, Q, Q, A))};
        {error, _} -> {S1, ess(Ess, G, Q, 0, count(energy, G, Q, 0, A))}
    end.

ess(true, G, R, P, A) -> count(essential_energy, G, R, P, A);
ess(false, _, _, _, A) -> A.

%% AT the producers do not need goes back to CT; the provider keeps a week of its electricity.
return_at(S0, #{e := E, owners := Owners, regions := Regions}) ->
    Week = 7 * maps:get(provider_kwh_per_agent_day, E) * ?K * lists:sum([Aw || {_, Aw} <- Owners]),
    lists:foldl(fun({B, Keep}, S) ->
                        X = ars_state:balance({at, B}, S) - Keep,
                        case X > 0 andalso try_tr("TR-042", #{holder => B, amount => X}, S) of {ok, S1} -> S1; _ -> S end
                end, S0, [{dc, Week} | [{{p, R}, 0} || {R, _} <- Regions]]).

wages(S0, A0, Ctx = #{e := E, staff := Staff}) ->
    Wd = maps:get(wage_day, E) * ?K,
    maps:fold(
      fun(F, Emps, {S, A}) ->
              Dues = [{H, Wd * M div 1000 * W} || H = #{weight := W, mult := M} <- Emps],
              Due = lists:sum([X || {_, X} <- Dues]),
              Have = ars_state:balance({ct, F}, S),
              S1 = case Have < Due andalso try_tr("TR-034", #{member => F, amount => Due - Have}, S) of
                       {ok, X} -> X;
                       _ -> S
                   end,
              %% pro rata if short
              Can = min(Due, ars_state:balance({ct, F}, S1)),
              lists:foldl(fun({#{id := Id, region := R}, X}, {Sa, Aa}) ->
                                  Pd = X * Can div Due,
                                  {pay(F, Id, Pd, Sa), count(wages, group(R, Ctx), X, Pd, Aa)}
                          end, {S1, A}, Dues)
      end, {S0, A0}, Staff).

%% Businesses keep three days of wages plus the energy they owe; the rest goes to their owners.
distribute(D, S0, Ctx = #{e := E, staff := Staff, top := Top, regions := Regions, hq := Hq}) ->
    Wd = maps:get(wage_day, E) * ?K,
    Days = maps:get(days, E),
    Bill = fun(F) -> lists:sum([Wd * M div 1000 * W || #{weight := W, mult := M} <- maps:get(F, Staff, [])]) end,
    HqTop = [Id || Id = {h, R, _, _} <- Top, lists:member(R, Hq)],
    Business = [{{p, R}, maps:get(R, maps:get(region_hh, Ctx), []), 0} || {R, _} <- Regions]
               ++ [{{f, R}, maps:get(R, maps:get(region_top, Ctx), []), Bill({f, R})} || {R, _} <- Regions]
               ++ [{fn, HqTop, Bill(fn)}, {dc, HqTop, 0}],
    W = maps:get(byid, Ctx),
    lists:foldl(
      fun({B, Owners, B3}, S) ->
              Keep = 3 * B3 + owed(B, S) * Days div max(1, Days - D + 1),
              Surplus = ars_state:balance({ct, B}, S) - Keep,
              Tot = lists:sum([maps:get(weight, maps:get(O, W)) || O <- Owners]),
              case Surplus > 0 andalso Tot > 0 of
                  true -> lists:foldl(fun(O, Sa) -> pay(B, O, Surplus * maps:get(weight, maps:get(O, W)) div Tot, Sa) end, S, Owners);
                  false -> S
              end
      end, S0, Business).

owed(C, S) -> lists:sum([A || {_, #{kind := delivery, amount := A}} <- ars_state:debts_of(C, S)]).

spend(#{id := Id, region := R, weight := W, mult := M}, D, {S, A}, Ctx = #{e := E}) ->
    Want = maps:get(basket_day, E) * ?K * M div 1000 * W,
    Keep = owed(Id, S) + (maps:get(days, E) - D) * maps:get(household_kwh_day, E) * ?K * W,
    Free = ars_state:balance({ct, Id}, S) - Keep,
    Extra = max(0, Free - maps:get(household_buffer_days, E) * Want) div 10,
    Can = max(0, min(Want + Extra, Free)),
    Nat = Can * maps:get(national_share_pct, E) div 100,
    S1 = pay(Id, fn, Nat, pay(Id, {f, R}, Can - Nat, S)),
    {S1, count(purchases, group(R, Ctx), Want + Extra, Can, A)}.

agents(D, S0, A0, Ctx = #{e := E, owners := Owners, locked := Locked}) ->
    lists:foldl(
      fun({#{id := O, region := R, weight := W}, Aw}, {S, A}) ->
              Ag = {a, O},
              Compute = maps:get(agent_compute_day, E) * ?K * Aw,
              G = group(R, Ctx),
              case Locked of
                  false ->
                      S1 = case D rem 7 =:= 1 of
                               true ->
                                   Keep = owed(O, S) + (maps:get(days, E) - D) * maps:get(household_kwh_day, E) * ?K * W,
                                   Top = min(maps:get(agent_budget_week, E) * ?K * Aw - ars_state:balance({at, Ag}, S),
                                             ars_state:balance({ct, O}, S) - Keep),
                                   case Top > 0 andalso try_tr("TR-040", #{agent => Ag, amount => Top}, S) of {ok, X} -> X; _ -> S end;
                               false -> S
                           end,
                      case try_tr("TR-041", #{from => Ag, to => dc, amount => Compute}, S1) of
                          {ok, S2} -> {S2, count(compute, G, Compute, Compute, A)};
                          {error, _} -> {S1, count(compute, G, Compute, 0, A)}
                      end;
                  true ->
                      {S1, A1} = case try_tr("TR-K08", #{provider => dc, agent => Ag, amount => Compute}, S) of
                                     {ok, X} -> {X, count(compute, G, Compute, Compute, A)};
                                     {error, _} -> {S, count(compute, G, Compute, 0, A)}
                                 end,
                      S2 = case D rem 7 =:= 0 of
                               true -> lists:foldl(fun(K, Acc) -> case try_tr("TR-K09", #{debt_id => K}, Acc) of {ok, Sk} -> Sk; _ -> Acc end end,
                                                   S1, [K || {K, #{kind := agent_resource}} <- ars_state:debts_of(O, S1)]);
                               false -> S1
                           end,
                      {S2, A1}
              end
      end, {S0, A0}, Owners).

month_end(S0, A0, Ctx = #{hh := Hh, firms := Firms, owners := Owners, e := E, staff := Staff}) ->
    {S1, A1} = write_off(S0, A0, Ctx),
    Debtors = [{Id, R} || #{id := Id, region := R} <- Hh] ++ [{F, 0} || F <- Firms] ++ [{dc, 0} || Owners =/= []],
    {S2, A2} = lists:foldl(fun({C, R}, Acc) -> settle(C, R, Acc, Ctx) end, {S1, A1}, Debtors),
    Wd = maps:get(wage_day, E) * ?K,
    S3 = lists:foldl(fun(F, S) ->
                             Owed = case maps:find({credit, F}, maps:get(debts, S)) of {ok, #{amount := X}} -> X; error -> 0 end,
                             Reserve = 3 * lists:sum([Wd * M div 1000 * W || #{weight := W, mult := M} <- maps:get(F, Staff, [])]),
                             Spare = min(Owed, ars_state:balance({ct, F}, S) - Reserve),
                             case Spare > 0 andalso try_tr("TR-035", #{member => F, amount => Spare}, S) of {ok, Sr} -> Sr; _ -> S end
                     end, S2, Firms),
    {S3, A2}.

settle(C, R, {S, A}, Ctx) ->
    case owed(C, S) of
        0 -> {S, A};
        Owed ->
            Pay = min(Owed, ars_state:balance({ct, C}, S)),
            S1 = case Pay > 0 of true -> {ok, X} = try_tr("TR-030", #{debtor => C, amount => Pay}, S), X; false -> S end,
            Rest = Owed - Pay,
            S2 = case Rest > 0 andalso try_tr("TR-034", #{member => C, amount => Rest}, S1) of
                     {ok, X1} -> {ok, X2} = try_tr("TR-030", #{debtor => C, amount => Rest}, X1), X2;
                     _ -> S1
                 end,
            Left = owed(C, S2),
            S3 = case Left > 0 of
                     true -> lists:foldl(fun(K, Acc) -> case try_tr("TR-036", #{debt_id => K, to => delinquent}, Acc) of {ok, Sd} -> Sd; _ -> Acc end end,
                                         S2, [K || {K, #{kind := delivery, class := performing}} <- ars_state:debts_of(C, S2)]);
                     false -> S2
                 end,
            G = case R of 0 -> business; _ -> group(R, Ctx) end,
            {S3, count(settlement, G, Owed, Owed - Left, A)}
    end.

write_off(S0, A0, Ctx) ->
    Old = lists:sort([K || {K, #{class := delinquent}} <- maps:to_list(maps:get(debts, S0))]),
    lists:foldl(fun(K, {S, A}) ->
                        #{amount := Before, debtor := Db} = maps:get(K, maps:get(debts, S)),
                        G = case maps:find(Db, maps:get(region_of, Ctx)) of {ok, R} -> group(R, Ctx); error -> business end,
                        {ok, S1} = try_tr("TR-036", #{debt_id => K, to => bad}, S),
                        case try_tr("TR-037", #{debt_id => K}, S1) of
                            {ok, S2} -> After = case maps:find(K, maps:get(debts, S2)) of {ok, #{amount := X}} -> X; error -> 0 end,
                                        {S2, count(written_off, G, Before, Before - After, A)};
                            {error, _} -> {S1, count(written_off, G, Before, 0, A)}
                        end
                end, {S0, A0}, Old).

%% -- Reporting --------------------------------------------------------------------------------------------------------
outcomes(Acc, S, Ctx = #{e := E, hh := Hh, owners := Owners}) ->
    Kinds = [wages, purchases, energy, essential_energy, compute, settlement, written_off],
    Get = fun(K) -> maps:get(K, Acc, {0, 0}) end,
    Per = maps:from_list([{K, #{requested => element(1, Get(K)), paid => element(2, Get(K))}} || K <- Kinds]),
    Cont = fun(G) ->
                   Ks = [case G of all -> K; _ -> {K, G} end || K <- [wages, purchases, energy, compute]],
                   milli(lists:sum([element(2, Get(K)) || K <- Ks]), lists:sum([element(1, Get(K)) || K <- Ks]))
           end,
    Ess = fun(G) -> {Rq, Pd} = Get(case G of all -> essential_energy; _ -> {essential_energy, G} end), milli(Pd, Rq) end,
    Position = fun(G) ->
                       lists:sum([ars_state:balance({ct, Id}, S) - ars_state:debt_total(Id, S)
                                  || #{id := Id, region := R} <- Hh, group(R, Ctx) =:= G])
               end,
    Members = lists:sum([W || #{weight := W} <- Hh]),
    Agents = lists:sum([Aw || {_, Aw} <- Owners]),
    Workers = Members,
    %% payments per day in the real economy: purchases, agent calls; wages and energy bills monthly
    PerDay = Members * maps:get(purchases_per_day, E) + Agents * maps:get(agent_calls_per_day, E)
             + (Workers + Members) div maps:get(days, E),
    #{payments => Per,
      payment_continuity_milli => Cont(all), essential_consumption_milli => Ess(all),
      groups => #{hq => #{continuity => Cont(hq), essential => Ess(hq), position => Position(hq)},
                  other => #{continuity => Cont(other), essential => Ess(other), position => Position(other)}},
      population => Members, agents => Agents, regions => length(maps:get(regions, Ctx)),
      cohorts => length(Hh), ledger_tps => PerDay div 86400}.

milli(_, 0) -> undefined;
milli(N, D) -> N * 1000 div D.
