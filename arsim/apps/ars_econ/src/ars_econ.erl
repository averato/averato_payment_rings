%% The simulated economy, decision level D0 (model v0.2.0 §0.7; plan v0.1 phase S3): transparent, deterministic rules
%% for every participant, all acting through the accounting kernel (ars_tr), so every invariant and constitutional rule
%% (FI-01…FI-12) holds throughout. One period = one month of `days' daily rounds.
%%
%% Participants: household cohorts h1…hH (each stands for many people; amounts are per cohort), firms f1…fF, one
%% electricity producer p1, one compute provider dc, and — unless the configuration has no Agent Ring (control K-0) —
%% one AI agent for a share of the households.
%%
%% Each day:
%%   1. Energy: p1 delivers electricity to every household, firm and (with agents) dc.
%%        mutual credit: delivery issuance (the consumer owes it at month end); dc pays in AT when it holds enough.
%%        reserve: paid directly in CT; a consumer who cannot pay is not served (counted as unpaid energy).
%%   2. AT that a business does not need goes back to CT (p1: all of it; dc: above a week of its own electricity).
%%   3. Wages: households work for the firms (household i for firm i rem F); a firm short of CT draws on its
%%      interest-free credit line (mutual credit, if enabled).
%%   4. Businesses (firms, p1, dc) keep a working buffer — three days of wages, plus the energy they will owe at
%%      month end — and distribute what exceeds it to the households (owners' income), so money returns to the
%%      people who must settle their debts (the circulation lesson of the test city, 10 Dec 2026).
%%   5. Households buy goods from firms, each in proportion to its size (employment): the daily basket plus a tenth of their savings above a buffer
%%      (energy owed + household_buffer_days of basket) — the households' money demand.
%%   6. Agents: owners top their agents' wallets up to the weekly budget (AT-3) or settle their agents' locked debts weekly (AT-1); agents buy
%%      compute from dc daily.
%% Month end: debts delinquent since last month become bad and are written off from the loss fund (F4/F6) — the
%% fund exists because F4 withholds part of issuance, so debtors as a whole can never repay everything; then delivery
%% debts are settled from balances, then from credit; what cannot be settled becomes delinquent (the debtor is
%% blocked from new issuance and credit); firms repay credit from surplus; the period closes.
%%
%% Reported per month: the kernel's period report plus payment outcomes (wages, purchases, energy, compute: requested
%% and paid, by value), the Payment Continuity Ratio and Essential Consumption Coverage (spec v0.0.5 §13.5).
-module(ars_econ).
-export([defaults/0, profile/1, build/2, run/3]).

-define(K, 1000000).

%% Amounts in CT/kWh units (converted to micro-units internally). Illustrative D0 values, not calibrated data.
-spec defaults() -> map().
defaults() ->
    #{households => 20, firms => 5, days => 30,
      agent_share_pct => 50,                 % households owning an agent
      household_kwh_day => 5, firm_kwh_day => 40, provider_kwh_per_agent_day => 4,
      wage_day => 40, basket_day => 36,
      agent_budget_week => 30, agent_compute_day => 4,
      credit => true,
      firm_credit_days => 10,                 % firm credit line, in days of its wage bill
      household_credit_limit => 0,
      household_buffer_days => 3,             % money households hold before spending more (money demand)
      buffer_days => 3,                       % businesses' working buffer, in days of wages
      loss_share => {1, 100},                 % F4: 1 % of delivery issuance to the loss fund
      reserve_months => 1}.                   % reserve model: initial reserve = this many months of spending

%% Scenario presets (spec v0.0.5 P-105–P-108): energy's share of the economy.
-spec profile(human | agent_heavy) -> map().
profile(human) ->
    maps:merge(defaults(), #{household_kwh_day => 3, basket_day => 60, wage_day => 60, agent_share_pct => 10,
                             agent_compute_day => 1, provider_kwh_per_agent_day => 1});
profile(agent_heavy) ->
    maps:merge(defaults(), #{household_kwh_day => 5, basket_day => 20, wage_day => 60, agent_share_pct => 90,
                             agent_budget_week => 150, agent_compute_day => 20, provider_kwh_per_agent_day => 12}).

%% -- Building the city from a configuration -------------------------------------------------------------------------
-spec build(ars_exp_config:config() | map(), map()) -> ars_state:state().
build(Config, E) ->
    Money = case maps:get(consumer_money_model, Config, mutual_credit) of reserve -> reserve_rc1; M -> M end,
    Agents = maps:get(agent_payment_model, Config, prefunded),
    Params = maps:merge(#{money_model => Money, agent_model => case Agents of none -> prefunded; A -> A end,
               loss_model => maps:get(loss_model, Config, 'F4'), a_loss => maps:get(loss_share, E)},
                        maps:with([loss_fund_cap, at1_period_cap], E)),
    H = households(E), F = firms(E),
    Owners = case Agents of none -> []; _ -> lists:sublist(H, length(H) * maps:get(agent_share_pct, E) div 100) end,
    Reg = [#{id => p1, type => producer}, #{id => dc, type => provider}]
          ++ [#{id => X, type => firm} || X <- F] ++ [#{id => X, type => household} || X <- H]
          ++ [#{id => agent(O), type => agent, principal => O} || O <- Owners],
    S0 = lists:foldl(fun(P, S) -> must("TR-K01", P, S) end, ars_state:new(Params), Reg),
    %% agent owners' ceilings: four weeks of budget (AT-3) or of compute (AT-1)
    Ceiling = 5 * max(maps:get(agent_budget_week, E), 7 * maps:get(agent_compute_day, E)) * ?K,
    S1 = lists:foldl(fun(O, S) -> must("TR-039", #{principal => O, ceiling => Ceiling}, S) end, S0, Owners),
    case Money of
        mutual_credit ->
            Staff = fun(X) -> length([x || I <- lists:seq(1, length(H)), employer(I, F) =:= X]) end,
            Lines = [{X, maps:get(firm_credit_days, E) * maps:get(wage_day, E) * Staff(X)} || X <- F, maps:get(credit, E)]
                    ++ [{X, maps:get(household_credit_limit, E)} || X <- H, maps:get(credit, E),
                                                                    maps:get(household_credit_limit, E) > 0],
            lists:foldl(fun({M, L}, S) -> must("TR-033", #{member => M, limit => L * ?K}, S) end, S1, Lines);
        reserve_rc1 ->
            %% the original architecture: a verified reserve lot; the money stock minted to the producer
            %% (provider-compensation distribution), which pays it out as wages
            Monthly = (length(H) * (maps:get(basket_day, E) + maps:get(household_kwh_day, E))
                       + length(F) * maps:get(firm_kwh_day, E)) * maps:get(days, E),
            Q = Monthly * maps:get(reserve_months, E) * ?K,
            lists:foldl(fun({Id, P}, S) -> must(Id, P, S) end, S1,
                        [{"TR-001", #{lot => lot0, class => battery, quantity => Q, attestor => attestor}},
                         {"TR-002", #{lot => lot0}}, {"TR-003", #{lot => lot0}},
                         {"TR-005", #{recipient => p1, amount => Q}}])
    end.

households(E) -> [list_to_atom("h" ++ integer_to_list(I)) || I <- lists:seq(1, maps:get(households, E))].
firms(E) -> [list_to_atom("f" ++ integer_to_list(I)) || I <- lists:seq(1, maps:get(firms, E))].
agent(O) -> list_to_atom("a_" ++ atom_to_list(O)).

must(Id, P, S) ->
    case ars_tr:apply(Id, P, S) of
        {ok, S1, _, _} -> S1;
        {error, Code, _} -> erlang:error({setup_failed, Id, P, Code})
    end.

%% -- Running ----------------------------------------------------------------------------------------------------------
-spec run(ars_exp_config:config() | map(), map(), pos_integer()) -> {ars_state:state(), [map()]}.
run(Config, E, Months) ->
    S0 = build(Config, E),
    Ctx = #{e => E, h => households(E), f => firms(E), days => maps:get(days, E),
            owners => [O || O <- households(E), ars_state:participant(agent(O), S0) =/= undefined],
            mutual => maps:get(money_model, maps:get(params, S0)) =:= mutual_credit,
            locked => maps:get(agent_model, maps:get(params, S0)) =:= locked_issuance},
    {S, Reports} = lists:foldl(fun(M, {S1, Acc}) ->
                                       {S2, R} = month(M, S1, Ctx),
                                       {S2, [R | Acc]}
                               end, {S0, []}, lists:seq(0, Months - 1)),
    {S, lists:reverse(Reports)}.

month(M, S0, Ctx = #{days := Days}) ->
    Acc0 = #{},
    {S1, Acc1} = lists:foldl(fun(D, {S, A}) -> day(M * Days + D, D, S, A, Ctx) end, {S0, Acc0}, lists:seq(1, Days)),
    {S2, Acc2} = month_end(S1, Acc1, Ctx),
    {ok, S3, _, [{period_closed, _, Report}]} = ars_tr:apply("TR-K02", #{}, S2),
    {S3, maps:merge(Report, outcomes(Acc2))}.

%% Payment outcomes, by value (µ): requested and paid per kind.
count(Kind, Requested, Paid, Acc) ->
    maps:update_with({Kind, requested}, fun(X) -> X + Requested end, Requested,
                     maps:update_with({Kind, paid}, fun(X) -> X + Paid end, Paid, Acc)).

%% A refusal is an economic outcome (counted as unpaid); a broken invariant is a defect and stops the run.
try_tr(Id, P, S) ->
    case ars_tr:apply(Id, P, S) of
        {ok, S1, _, _} -> {ok, S1};
        {error, {invariant_violated, V}, _} -> erlang:error({invariant_violated, Id, P, V});
        {error, Code, _} -> {error, Code}
    end.

day(N, D, S0, A0, Ctx = #{e := E, h := H, f := F, owners := Owners}) ->
    Kwh = fun(C) -> case C of
                        dc -> maps:get(provider_kwh_per_agent_day, E) * length(Owners);
                        _ -> case lists:member(C, F) of true -> maps:get(firm_kwh_day, E);
                                                        false -> maps:get(household_kwh_day, E) end
                    end end,
    Consumers = H ++ F ++ [dc || Owners =/= []],
    {S1, A1} = lists:foldl(fun(C, Acc) -> energy(N, C, Kwh(C) * ?K, Acc, Ctx) end, {S0, A0}, Consumers),
    {S2, A2} = wages(S1, A1, Ctx),
    S2b = distribute(D, S2, Ctx),
    {S3, A3} = lists:foldl(fun(Hh, Acc) -> spend(Hh, D, Acc, Ctx) end, {S2b, A2}, H),
    agents(D, S3, A3, Ctx).

%% Surplus above the working buffer goes to the households, evenly (owners' income; not a payment outcome).
distribute(D, S0, #{e := E, h := H, f := F, days := Days, mutual := Mutual}) ->
    W = maps:get(wage_day, E) * ?K,
    Staff = fun(B) -> length([x || {I, _} <- lists:enumerate(H), employer(I, F) =:= B]) end,
    Buffer = fun(B) ->
                     Wages = maps:get(buffer_days, E) * W * Staff(B),
                     Energy = case {Mutual, is_firm(B), B} of
                                  {true, true, _} -> delivery_owed(B, S0) + (Days - D) * maps:get(firm_kwh_day, E) * ?K;
                                  {true, _, dc} -> delivery_owed(dc, S0);
                                  _ -> 0
                              end,
                     Wages + Energy
             end,
    lists:foldl(fun(B, S) ->
                        Surplus = ars_state:balance({ct, B}, S) - Buffer(B),
                        Each = Surplus div length(H),
                        case Each > 0 of
                            true -> lists:foldl(fun(Hh, Acc) -> {ok, X} = try_tr("TR-007", #{from => B, to => Hh, amount => Each}, Acc), X end, S, H);
                            false -> S
                        end
                end, S0, [p1, dc | F]).

energy(N, C, Q, {S, A}, #{mutual := Mutual}) ->
    Id = {N, C},
    {ok, S1} = try_tr("TR-028", #{delivery_id => Id, producer => p1, consumer => C, quantity => Q}, S),
    Attempt = case {Mutual, C} of
                  {_, dc} -> case try_tr("TR-032", #{delivery_id => Id}, S1) of
                                 {ok, X} -> {ok, X};
                                 _ when Mutual -> try_tr("TR-029", #{delivery_id => Id}, S1);
                                 _ -> try_tr("TR-031", #{delivery_id => Id}, S1)
                             end;
                  {true, _} -> try_tr("TR-029", #{delivery_id => Id}, S1);
                  {false, _} -> try_tr("TR-031", #{delivery_id => Id}, S1)
              end,
    Essential = C =/= dc andalso not is_firm(C),
    case Attempt of
        {ok, S2} -> {S2, count(energy, Q, Q, essential(Essential, Q, Q, A))};
        {error, _} -> {S1, count(energy, Q, 0, essential(Essential, Q, 0, A))}    % not served: supply withheld
    end.

essential(true, R, P, A) -> count(essential_energy, R, P, A);
essential(false, _, _, A) -> A.

is_firm(X) -> lists:prefix("f", atom_to_list(X)).

employer(I, F) -> lists:nth((I rem length(F)) + 1, F).

wages(S0, A0, #{e := E, h := H, f := F, mutual := Mutual}) ->
    W = maps:get(wage_day, E) * ?K,
    Staff = lists:foldl(fun({I, Hh}, M) -> maps:update_with(employer(I, F), fun(L) -> [Hh | L] end, [Hh], M) end,
                        #{}, lists:enumerate(H)),
    Agents = length([x || {_, #{type := agent}} <- maps:to_list(maps:get(participants, S0))]),
    Need = #{p1 => 0, dc => 7 * maps:get(provider_kwh_per_agent_day, E) * ?K * Agents},
    S1 = maps:fold(fun(B, Keep, S) ->
                           Surplus = ars_state:balance({at, B}, S) - Keep,
                           case Surplus > 0 andalso try_tr("TR-042", #{holder => B, amount => Surplus}, S) of
                               {ok, Sx} -> Sx;
                               _ -> S
                           end
                   end, S0, Need),
    lists:foldl(
      fun({Emp, Emps}, {S, A}) ->
              Due = W * length(Emps),
              %% the producer pays out a share of its balance; others pay the wage bill, firms drawing credit if short
              Budget = Due,
              S2 = case Mutual andalso is_firm(Emp) andalso ars_state:balance({ct, Emp}, S) < Budget of
                       true -> case try_tr("TR-034", #{member => Emp, amount => Budget - ars_state:balance({ct, Emp}, S)}, S) of
                                   {ok, Sc} -> Sc;
                                   _ -> S
                               end;
                       false -> S
                   end,
              Each = min(Budget, ars_state:balance({ct, Emp}, S2)) div length(Emps),
              S3 = lists:foldl(fun(Hh, Acc) when Each > 0 -> {ok, Sw} = try_tr("TR-007", #{from => Emp, to => Hh, amount => Each}, Acc), Sw;
                                  (_, Acc) -> Acc end, S2, Emps),
              {S3, count(wages, Due, Each * length(Emps), A)}
      end, {S1, A0}, maps:to_list(Staff)).

spend(Hh, D, {S, A}, #{e := E, f := F, days := Days, mutual := Mutual}) ->
    Want = maps:get(basket_day, E) * ?K,
    %% keep back what will be owed for energy at month end (mutual credit) or paid tomorrow (reserve)
    Keep = case Mutual of
               true -> delivery_owed(Hh, S) + (Days - D) * maps:get(household_kwh_day, E) * ?K;
               false -> 2 * maps:get(household_kwh_day, E) * ?K
           end,
    Free = ars_state:balance({ct, Hh}, S) - Keep,
    Extra = max(0, Free - maps:get(household_buffer_days, E) * Want) div 10,   % a tenth of savings above the buffer
    Can = max(0, min(Want + Extra, Free)),
    %% each firm sells in proportion to its size (its share of employment), so no firm runs a structural loss
    H = maps:get(households, E),
    Shares = [{Fm, Can * staff(Fm, H, F) div H} || Fm <- F],
    S1 = lists:foldl(fun({Fm, X}, Acc) when X > 0 -> {ok, Sx} = try_tr("TR-007", #{from => Hh, to => Fm, amount => X}, Acc), Sx;
                        (_, Acc) -> Acc end, S, Shares),
    {S1, count(purchases, Want + Extra, lists:sum([X || {_, X} <- Shares]), A)}.

staff(Fm, H, F) -> length([x || I <- lists:seq(1, H), employer(I, F) =:= Fm]).

agents(D, S0, A0, #{e := E, owners := Owners, locked := Locked, days := Days, mutual := Mutual}) ->
    Spendable = fun(O, S) ->
                        Keep = case Mutual of
                                   true -> delivery_owed(O, S) + (Days - D) * maps:get(household_kwh_day, E) * ?K;
                                   false -> 2 * maps:get(household_kwh_day, E) * ?K
                               end,
                        max(0, ars_state:balance({ct, O}, S) - Keep)
                end,
    Budget = maps:get(agent_budget_week, E) * ?K,
    Compute = maps:get(agent_compute_day, E) * ?K,
    lists:foldl(
      fun(O, {S, A}) ->
              Ag = agent(O),
              case Locked of
                  false ->
                      S1 = case D rem 7 =:= 1 of
                               %% standing order: top the agent's wallet up to its weekly budget, not beyond
                               true -> case try_tr("TR-040", #{agent => Ag, amount => min(Budget - ars_state:balance({at, Ag}, S), Spendable(O, S))}, S) of
                                           {ok, X} -> X;
                                           _ -> S
                                       end;
                               false -> S
                           end,
                      case try_tr("TR-041", #{from => Ag, to => dc, amount => Compute}, S1) of
                          {ok, S2} -> {S2, count(compute, Compute, Compute, A)};
                          {error, _} -> {S1, count(compute, Compute, 0, A)}
                      end;
                  true ->
                      {S1, A1} = case try_tr("TR-K08", #{provider => dc, agent => Ag, amount => Compute}, S) of
                                     {ok, X} -> {X, count(compute, Compute, Compute, A)};
                                     {error, _} -> {S, count(compute, Compute, 0, A)}
                                 end,
                      S2 = case D rem 7 =:= 0 of true -> settle_agent_debts(O, S1); false -> S1 end,
                      {S2, A1}
              end
      end, {S0, A0}, Owners).

settle_agent_debts(O, S) ->
    Keys = [K || {K, #{kind := agent_resource}} <- ars_state:debts_of(O, S)],
    lists:foldl(fun(K, Acc) -> case try_tr("TR-K09", #{debt_id => K}, Acc) of {ok, X} -> X; _ -> Acc end end, S, Keys).

month_end(S0, A0, #{mutual := false}) -> {S0, A0};
month_end(S0, A0, #{h := H, f := F, owners := Owners, e := E}) ->
    Debtors = H ++ F ++ [dc || Owners =/= []],
    {S0b, A0b} = write_off(S0, A0),
    {S1, A1} = lists:foldl(fun(C, Acc) -> settle(C, Acc) end, {S0b, A0b}, Debtors),
    %% firms repay credit from what exceeds three days of wages
    Reserve = 3 * maps:get(wage_day, E) * ?K * (length(H) div (length(F) + 2) + 1),
    S2 = lists:foldl(fun(Fm, S) ->
                             Owed = credit_owed(Fm, S),
                             Spare = ars_state:balance({ct, Fm}, S) - Reserve,
                             case min(Owed, Spare) > 0 of
                                 true -> case try_tr("TR-035", #{member => Fm, amount => min(Owed, Spare)}, S) of {ok, X} -> X; _ -> S end;
                                 false -> S
                             end
                     end, S1, F),
    {S2, A1}.

settle(C, {S, A}) ->
    Owed = delivery_owed(C, S),
    case Owed of
        0 -> {S, A};
        _ ->
            Pay = min(Owed, ars_state:balance({ct, C}, S)),
            S1 = case Pay > 0 of true -> {ok, Sp} = try_tr("TR-030", #{debtor => C, amount => Pay}, S), Sp; false -> S end,
            Rest = Owed - Pay,
            S2 = case Rest > 0 andalso try_tr("TR-034", #{member => C, amount => Rest}, S1) of
                     {ok, X1} -> {ok, X2} = try_tr("TR-030", #{debtor => C, amount => Rest}, X1), X2;
                     _ -> S1
                 end,
            Left = delivery_owed(C, S2),
            S3 = lists:foldl(fun(K, Acc) -> case try_tr("TR-036", #{debt_id => K, to => delinquent}, Acc) of
                                                {ok, Sd} -> Sd; _ -> Acc end end,
                             S2, [K || {K, #{kind := delivery, class := performing}} <- ars_state:debts_of(C, S2), Left > 0]),
            {S3, count(settlement, Owed, Owed - Left, A)}
    end.

%% Debts still delinquent a month later become bad and are written off from the loss fund (as far as it covers).
write_off(S0, A0) ->
    Old = lists:sort([K || {K, #{class := delinquent}} <- maps:to_list(maps:get(debts, S0))]),
    lists:foldl(fun(K, {S, A}) ->
                        Before = maps:get(amount, maps:get(K, maps:get(debts, S))),
                        {ok, S1} = try_tr("TR-036", #{debt_id => K, to => bad}, S),
                        case try_tr("TR-037", #{debt_id => K}, S1) of
                            {ok, S2} -> After = case maps:find(K, maps:get(debts, S2)) of {ok, #{amount := X}} -> X; error -> 0 end,
                                        {S2, count(written_off, Before, Before - After, A)};
                            {error, _} -> {S1, count(written_off, Before, 0, A)}
                        end
                end, {S0, A0}, Old).

delivery_owed(C, S) ->
    lists:sum([A || {_, #{kind := delivery, amount := A}} <- ars_state:debts_of(C, S)]).
credit_owed(C, #{debts := Ds}) ->
    case maps:find({credit, C}, Ds) of {ok, #{amount := A}} -> A; error -> 0 end.

outcomes(Acc) ->
    Kinds = [wages, purchases, energy, essential_energy, compute, settlement, written_off],
    Per = maps:from_list([{K, #{requested => maps:get({K, requested}, Acc, 0), paid => maps:get({K, paid}, Acc, 0)}} || K <- Kinds]),
    Req = lists:sum([maps:get({K, requested}, Acc, 0) || K <- [wages, purchases, energy, compute]]),
    Paid = lists:sum([maps:get({K, paid}, Acc, 0) || K <- [wages, purchases, energy, compute]]),
    Ess = maps:get(essential_energy, Per),
    #{payments => Per,
      payment_continuity_milli => milli(Paid, Req),
      essential_consumption_milli => milli(maps:get(paid, Ess), maps:get(requested, Ess))}.

milli(_, 0) -> undefined;
milli(N, D) -> N * 1000 div D.
