%% A participant of the Payment Rings as an eSE entity (quanterall/eagent-swarm-engine): a household, a firm, an
%% energy producer, the compute provider or an AI agent, each with its own owner process, stepped once a simulated day
%% by eSE's clock.
%%
%% A participant never touches the ledger. On each step it reads the Ledger's published view of yesterday (its
%% balances, what it owes, whether it is blocked, its credit headroom) and writes its proposals for today — energy
%% metered, wages, owners' income, purchases, agent top-ups and compute — into the proposals table, keyed
%% {Phase, Who, Seq}. After eSE's barrier the Ledger (ars_swarm_ledger, an on_step hook) applies them in that key's
%% order, so a run is the same however the partitions were scheduled. Decisions follow ars_scale's D0 rules, one day
%% behind the Ledger, as a real participant's would be.
%%
%% Payments are not eSE actuations (actions() is empty): the Ledger, not eSE's Safety Validator, decides them.
%% A participant blocked for unsettled debt raises the alert debt_blocked (eSE: degraded).
%%
%% Crises (ars_swarm_crisis) arrive as eSE faults — {set, Key, Value} / {clear, Key} — and change how a participant
%% behaves or what it reports each day in phase 0: a producer its generation capacity, a firm the share of demand it
%% keeps, the provider that it is down; households buy less; a compromised agent drains its wallet to a rogue provider
%% and floods the Ledger with tiny payments.
-module(ars_swarm_entity).
-behaviour(ese_entity).
-behaviour(ese_rules).

-export([init/1, telemetry/2, fault/2, limits/1, severity/1, valid/1, actions/0, validator_state/1,
         start_action/5, hold/1, advance/3, step_actions/2, report/2, summary/1, physics_state/1,
         limit_defaults/0, aggregate0/0, aggregate_merge/2, cluster_goal/2, procedures/0, plural/0]).
-export([default_policy/0, schema/2, checks/4, violations/0]).
-export([view/1, read_decision/2]).

-define(PROPS, ars_swarm_props).
-define(VIEW, ars_swarm_view).
-define(DAY_NS, 86400000000000).

%% Phases of a day, in the Ledger's order (as ars_scale's day); phase 0: conditions reported (crises).
-define(REPORT, 0).
-define(ENERGY, 1).
-define(AT_RETURN, 2).
-define(WAGES, 3).
-define(DISTRIBUTE, 4).
-define(PURCHASES, 5).
-define(TOP_UP, 6).
-define(COMPUTE, 7).

init(Spec) -> {ok, maps:without([id, sim_ns, cluster_mgr, manager_epoch], Spec#{blocked => false, crisis => #{}})}.

telemetry(_, D) -> D.
fault({set, K, V}, D = #{crisis := C}) -> D#{crisis := C#{K => V}};
fault({clear, K}, D = #{crisis := C}) -> D#{crisis := maps:remove(K, C)};
fault(_, D) -> D.

limits(#{blocked := true}) -> [debt_blocked];
limits(_) -> [].
severity(_) -> warning.
valid(_) -> true.
actions() -> [].
validator_state(D) -> maps:with([who, kind], D).
start_action(_, _, _, _, D) -> D.
hold(D) -> D.

%% The Ledger's view of a participant, as published after the last step (zeros before the first).
-spec view(term()) -> map().
view(Who) ->
    case ets:lookup(?VIEW, Who) of
        [{_, V}] -> V;
        [] -> #{ct => 0, at => 0, it => 0, owed => 0, blocked => false, headroom => 0, agent_at => 0, received => 0,
                region_blocked => 0, sales_prev => 0, wanted_prev => 0, import_price_pct => 100, price => 1000}
    end.

advance(_Ctx, To, D = #{who := Who}) ->
    Day = To div ?DAY_NS,
    D1 = (rem_day(Day, D))#{blocked := maps:get(blocked, view(Who)), abs => Day},
    {Props, D2} = case decide(Day, D1) of {P, Dn} when is_map(Dn) -> {P, Dn}; P -> {P, D1} end,
    true = ets:insert(?PROPS, [{{Ph, Who, N}, Op} || {N, {Ph, Op}} <- lists:enumerate(Props)]),
    {ok, D2}.

rem_day(Day, D = #{days := Days}) -> D#{day => (Day - 1) rem Days + 1}.

%% -- Decisions (D0) ---------------------------------------------------------------------------------------------------
decide(_, D = #{kind := household}) -> household(D);
decide(_, D = #{kind := firm}) -> firm(D);
decide(_, D = #{kind := producer}) -> producer(D);
decide(_, D = #{kind := provider}) -> provider(D);
decide(_, D = #{kind := agent}) -> agent(D);
decide(_, D = #{kind := investor}) -> investor(D).

%% Investment Ring: subscribe on day 1 (euros, recorded at the Gate); from then on the investor's electricity is
%% delivered in kind against its units; on the 15th of a month it may sell a unit to another investor of its region at
%% the formula price.
investor(#{who := I, abs := 1, series := Sid, eur_cents := Eur}) ->
    [{?TOP_UP, {tr, "TR-046", #{series => Sid, investor => I, eur_cents => Eur}, none}}];
investor(#{who := I, abs := Abs, day := Day, series := Sid, producer := P, region := R, kwh := Kwh, partner := Pt}) ->
    #{it := Units} = view(I),
    [{?ENERGY, {energy_it, P, I, Kwh, R, Sid}} || Units > 0]
    ++ [{?TOP_UP, {tr, "TR-052", #{series => Sid, from => I, to => Pt, units => 1}, none}}
        || Day =:= 15, Units > 1, Pt =/= I, ars_seed:h({I, Abs}, 100) < 25].

household(#{who := H, region := R, producer := P, kwh := Kwh, basket := Basket, shops := Shops, days := Days,
            day := Day, buffer_days := Bd, agent := Agent, group := G, crisis := Cr} = D) ->
    #{ct := B, owed := Owed} = HV = view(H),
    %% the basket in real goods (CT at base prices); with the market on, buying it takes the shops' average price
    RealWant = Basket * maps:get(consumption, Cr, 100) div 100,
    %% sectors (sectors => true): the basket is split by sector, each bought from a firm of that sector
    Sectors = case {maps:get(sector_shops, D, none), maps:get(smart, D, false)} of
                  {none, _} -> none;
                  {Ss, false} -> Ss;
                  %% an owner-run agent shops for its owner: in each sector, the firm with supply and the best price
                  {Ss, true} -> Cands = maps:from_list(maps:get(sector_cands, D, [])),
                                [{S, Sh, best_firm(maps:get(S, Cands, []), F)} || {S, Sh, F} <- Ss]
              end,
    AvgP = case {maps:get(market, D, false), Sectors} of
               {true, [_ | _]} -> lists:sum([Sh * maps:get(price, view(F), 1000) || {_, Sh, F} <- Sectors]) div 100;
               {false, _} -> 1000;
               {true, none} -> Ns = maps:get(national_share_pct, D),
                       (Ns * maps:get(price, view(fn), 1000)
                        + (100 - Ns) * lists:sum([maps:get(price, view(S), 1000) || S <- Shops]) div length(Shops)) div 100
           end,
    Want = RealWant * AvgP div 1000,
    Keep = Owed + (Days - Day) * Kwh,
    Free = B - Keep,
    Extra = max(0, Free - Bd * Want) div 10,
    Can = max(0, min(Want + Extra, Free)),
    Nat = Can * maps:get(national_share_pct, D) div 100,
    Local = Can - Nat,
    %% local spending follows the share of demand each shop keeps (a firm in difficulty loses customers to the others)
    Weights = [{Shop, maps:get(demand_share, view(Shop), 1000)} || Shop <- Shops],
    Wsum = max(1, lists:sum([W || {_, W} <- Weights])),
    Split = [{Shop, Local * W div Wsum} || {Shop, W} <- Weights],
    Buys0 = case Sectors of
                none -> [{fn, Nat} | Split] ++ [{hd(Shops), Local - lists:sum([X || {_, X} <- Split])}];
                _ -> BySector = [{F, Can * Sh div 100} || {_, Sh, F} <- Sectors],
                     [{F0, X0 + Can - lists:sum([X || {_, X} <- BySector])} || {F0, X0} <- [hd(BySector)]] ++ tl(BySector)
            end,
    %% a firm short of electricity (or of imported inputs) can sell only in proportion to what it got yesterday; with
    %% the market on, every CT amount buys goods at the shop's price
    Buys1 = [{To, X, X * maps:get(supply, view(To), 1000) div 1000} || {To, X} <- Buys0, X > 0],
    Buys = Buys1,
    %% real goods wanted (the basket, plus savings spent, at base prices) and bought (CT paid at each shop's price)
    RealAll = RealWant + Extra * 1000 div max(1, AvgP),
    Got = fun(To, Y) -> Y * 1000 div maps:get(price, view(To), 1000) end,
    Real = case {maps:get(market, D, false), Sectors} of
               {false, none} -> [];
               %% real goods WANTED here; what is BOUGHT is counted by the Ledger only for purchases it accepts (a refused
               %% payment -- the Ledger down, a bank closed -- buys nothing), from each purchase's `real' below
               {true, none} -> [{?PURCHASES, {real, G, RealAll, 0}}];
               {_, _} ->
                   [{?PURCHASES, {real, G, RealAll, 0}},
                    %% partial adoption: what was bought against the normal basket (crisis cuts included), inside and outside
                    {?PURCHASES, {real_by, maps:get(adopter, D, true), Basket, 0}}
                    | [{?PURCHASES, {real_sector, S, RealAll * Sh div 100, 0}} || {S, Sh, _} <- Sectors]]
           end,
    SectorOf = fun(To) -> case Sectors of none -> none; _ -> case lists:keyfind(To, 3, Sectors) of {S, _, _} -> S; false -> none end end end,
    RealOf = fun(To, Y) -> case Real of
                               [] -> #{};
                               _ -> #{real => {Got(To, Y), SectorOf(To), maps:get(adopter, D, true), Sectors =/= none}}
                           end end,
    Purchases = [{?PURCHASES, {tr, "TR-007", (RealOf(To, Y))#{from => H, to => To, amount => Y}, {purchases, G, X, Y}}} || {To, X, Y} <- Buys, Y > 0]
                ++ [{?PURCHASES, {req, purchases, G, X}} || {_, X, 0} <- Buys]
                ++ [{?PURCHASES, {req, purchases, G, Want + Extra - Can}} || Want + Extra > Can] ++ Real,
    TopUp = case Agent of
                none -> [];
                {Ag, Budget, Model} when Model =:= prefunded, Day rem 7 =:= 1 ->
                    %% the weekly decision: the rule tops the wallet up to the budget from money not kept for the
                    %% bill and buys from the cheapest data centre; an AI household asks the model (ai_decide/4)
                    Spent = lists:sum([Y || {_, _, Y} <- Buys]),
                    Rule = max(0, min(Budget - maps:get(agent_at, view(H)), Free - Spent)),
                    {X, Prov, Log} = case maps:get(ai, D, false) of
                                         true -> ai_decide(D, Rule, #{balance => B, owed => Owed, kwh_left => (Days - Day) * Kwh,
                                                                      spent => Spent, want_week => 7 * Want}, Ag);
                                         false -> {Rule, case maps:get(rule_provider, D, national) of
                                                             regional -> maps:get(regional_dc, D, dc);
                                                             national -> dc
                                                         end, []}
                                     end,
                    [{?TOP_UP, {tr, "TR-040", #{agent => Ag, amount => X}, none}} || X > 0]
                    ++ [{?TOP_UP, {choose_provider, Ag, Prov}} || maps:is_key(regional_dc, D)] ++ Log;
                %% AT-1 settlement: automatic (every agent debt, as a standing order) or prudent (only from money not
                %% kept for the electricity bill; the rest waits, and the ceiling stops the agent meanwhile)
                {_, _, locked_issuance} when Day rem 7 =:= 0 ->
                    case maps:get(agent_settlement, D, automatic) of
                        automatic -> [{?TOP_UP, {settle_agent, H, infinity}}];
                        prudent -> [{?TOP_UP, {settle_agent, H, max(0, Free - lists:sum([Y || {_, _, Y} <- Buys]))}}]
                    end;
                _ -> []
            end,
    %% Investment (invest_mode, docs/INVESTMENT_AGENT.md): on day 10 a household puts CT into its producer's capacity
    %% series (project capital in CT, P1a), returned in kind as free electricity over ten years (1 CT = 1 kWh).
    %%   unrestricted  invest_pct (default 50) % of its whole balance, whatever its electricity needs (today's freedom)
    %%   restricted    the Investment eAgent's rules: at most it_household_pct (default 20) % of the balance above its
    %%                 essential cover (I-6), and nothing while it owes on a credit line (I-5)
    Invest = case {maps:get(invest_mode, D, none), Day} of
                 {unrestricted, 10} -> B * maps:get(invest_pct, D, 50) div 100;
                 {restricted, 10} -> case maps:get(credit_drawn, HV, 0) of
                                         0 -> max(0, B - Can - Keep) * maps:get(it_household_pct, D, 20) div 100;
                                         _ -> 0
                                     end;
                 _ -> 0
             end,
    FreeKwh = maps:get(it_kwh_day, D, 0),
    Props = [{?ENERGY, {energy, P, H, max(0, Kwh - FreeKwh), R, true}}]
            ++ [{?ENERGY, {energy, P, H, AgK, R, false}} || AgK <- [maps:get(agent_kwh, D, 0)], AgK > 0]
            ++ Purchases ++ TopUp
            ++ [{?PURCHASES, {tr, "TR-007", #{from => H, to => P, amount => Invest}, {investment, G, Invest, Invest}}} || Invest > 0],
    case Invest > 0 of
        true -> {Props, D#{it_kwh_day => FreeKwh + Invest div 3650, invested => maps:get(invested, D, 0) + Invest}};
        false -> Props
    end.

%% Market (market => true): once a month the firm sets its price and how many of its staff it employs (market/2); it
%% pays wages to the employed only, and reports its price and employment every day.
firm(#{market := true} = D0) ->
    D = market(D0),
    #{staff := Staff, active := Active, price := Price, who := F} = D,
    {Props, _} = firm_day(D#{staff := lists:sublist(Staff, Active)}),
    {[{?REPORT, {firm_state, F, Price, Active, length(Staff)}} | Props], D};
firm(D) -> element(1, firm_day(D)).

%% Prices: never below cost (imported inputs at today's euro prices pass through by their share of costs); up to 5 % a
%% month while customers want more than the firm can supply; otherwise back towards cost by 2 % a month.
%% Employment: sales below 90 % of the wage bill lay off a tenth of the staff; above 105 % re-hire a tenth.
market(D = #{who := F, day := 1, abs := Abs, days := Days, staff := Staff}) when Abs > Days ->
    #{sales_prev := Sales, wanted_prev := Wanted, import_price_pct := Ip} = view(F),
    P0 = maps:get(price, D, 1000),
    Cost = 1000 * (100 + maps:get(import_share_pct, D, 0) * (Ip - 100) div 100) div 100,
    Scarce = Sales > 0 andalso Wanted * 100 > Sales * 105,
    P1 = case Scarce of
             true -> P0 * (1000 + min(50, (Wanted - Sales) * 500 div Sales)) div 1000;
             false -> P0 * 98 div 100
         end,
    Total = length(Staff),
    A0 = maps:get(active, D, Total),
    MonthBill = Days * lists:sum([X || {_, X, _} <- lists:sublist(Staff, A0)]),
    Step = max(1, (Total + 9) div 10),
    %% job_retention_pct (short-time work inside the rings): a firm keeps that share of the jobs falling sales alone
    %% would cut, paying them from its interest-free credit
    Keep = maps:get(job_retention_pct, D, 0),
    case maps:get(labour_rule, D, wage_bill) of
        wage_bill ->
            A1 = if Sales * 100 < MonthBill * 90 * (100 - Keep) div 100 -> max(1, A0 - Step);
                    Sales * 100 > MonthBill * 105 -> min(Total, A0 + Step);
                    true -> A0
                 end,
            D#{price => max(Cost, P1), active => A1};
        {output_elasticity, El} ->
            %% employment follows real sales against the firm's normal level, with elasticity El (‰): a 10 % fall in
            %% sales costs El/100 % of jobs; falls under 3 % are ignored (labour hoarding); at most one step a month.
            %% The normal level is a slow moving average (a twelfth of each month's difference), not the best month
            %% so far, so ordinary ups and downs cause no drift.
            Real = Sales * 1000 div max(1, P0),
            Ref0 = maps:get(sales_ref, D, Real),
            Ref = Ref0 + (Real - Ref0) div 12,
            Short0 = max(0, 1000 - Real * 1000 div max(1, Ref0)),
            Short = case Short0 < 30 of true -> 0; false -> Short0 end,
            Target = max(1, Total * (1000 - El * Short * (100 - Keep) div 100 div 1000) div 1000),
            A1 = if Target < A0 -> max(Target, A0 - Step);
                    Target > A0 -> min(Target, A0 + Step);
                    true -> A0
                 end,
            D#{price => max(Cost, P1), active => A1, sales_ref => Ref}
    end;
market(D = #{staff := Staff}) -> maps:merge(#{price => 1000, active => length(Staff)}, D).

firm_day(#{who := F, staff := Staff, owners := Owners, region_kwh := RegionKwh, days := Days, day := Day, crisis := Cr} = D) ->
    Bill = lists:sum([X || {_, X, _} <- Staff]),
    #{ct := B, owed := Owed, headroom := Room, blocked := Blocked} = view(F),
    Draw = case Blocked of true -> 0; false -> min(Room, max(0, Bill - B)) end,
    Can = min(Bill, B + Draw),
    Div = max(1, Bill),
    Wages = [{?WAGES, {tr, "TR-007", #{from => F, to => H, amount => X * Can div Div}, {wages, Gh, X, X * Can div Div}}}
             || {H, X, Gh} <- Staff, X * Can div Div > 0]
            ++ [{?WAGES, {req, wages, Gh, X}} || {_, X, Gh} <- Staff, X * Can div Div =:= 0],
    Keep = 3 * Bill + Owed * Days div max(1, Days - Day + 1),
    Surplus = B + Draw - Can - Keep,
    {[{?REPORT, {demand_share, F, Ds}} || Ds <- [maps:get(demand_share, Cr, 1000)], Ds =/= 1000]
    %% external economy (crisis C-A): the euros the firm needs for imported inputs today and earns by exporting, in
    %% euro cents at normal prices; the Ledger keeps its euro account at the Gate, outside the token rings
    %% import_output: share (only the imported part of output depends on imports) or full (all output does: the rule
    %% of the first C-A runs, F-12 / F-13)
    ++ [{?REPORT, {external_day, F, Need, Earn, Limit, case maps:get(import_output, D, share) of
                                                           full -> 100;
                                                           share -> maps:get(import_share_pct, D, 100)
                                                       end}}
        || {Need, Earn, Limit} <- [maps:get(external, D, none)], Need > 0]
    ++ [{?ENERGY, {energy, P, F, Q, R, false}} || {P, Q, R} <- RegionKwh]
    ++ [{?WAGES, {tr, "TR-034", #{member => F, amount => Draw}, none}} || Draw > 0]
    ++ Wages ++ distribute(F, Surplus, Owners), D}.

producer(#{who := P, owners := Owners, crisis := Cr} = D) ->
    #{ct := B, at := At} = view(P),
    Issue = case D of
                #{abs := 2, series := Sid} when Sid =/= none -> [{?TOP_UP, {tr, "TR-047", #{series => Sid}, none}}];
                _ -> []
            end,
    [{?REPORT, {capacity, P, Pct}} || Pct <- [maps:get(generation, Cr, 100)], Pct =/= 100] ++
    Issue ++ [{?AT_RETURN, {tr, "TR-042", #{holder => P, amount => At}, none}} || At > 0] ++ distribute(P, B, Owners).

provider(#{who := Dc, owners := Owners, producer := P, region := R, crisis := Cr} = D) ->
    #{ct := B, at := At, owed := Owed} = view(Dc),
    %% with regional data centres, each draws the electricity for the compute it sold yesterday
    {Kwh, Week} = case D of
                      #{kwh_per_at := {N, Dn}} -> K = maps:get(received, view(Dc), 0) * N div Dn, {K, 7 * K};
                      #{kwh := K0, week := W0} -> {K0, W0}
                  end,
    [{?REPORT, {down, Dc}} || maps:get(down, Cr, false)] ++
    [{?ENERGY, {energy, P, Dc, Kwh, R, false}} || Kwh > 0]
    ++ [{?AT_RETURN, {tr, "TR-042", #{holder => Dc, amount => At - Week}, none}} || At > Week]
    ++ distribute(Dc, B - Owed, Owners).

agent(#{who := Ag, compute := X, model := Model, group := G, crisis := #{compromised := Flood}}) ->
    %% compromised: everything it can reach goes to the rogue provider, plus a flood of tiny payments
    Steal = case Model of
                prefunded -> [{tr, "TR-041", #{from => Ag, to => rogue, amount => A}, {stolen, G, A, A}} || A <- [maps:get(at, view(Ag))], A > 0];
                locked_issuance -> [{tr, "TR-K08", #{provider => rogue, agent => Ag, amount => 10 * X}, {stolen, G, 10 * X, 10 * X}}]
            end,
    Tiny = case Model of
               prefunded -> {tr, "TR-041", #{from => Ag, to => rogue, amount => 1}, {stolen, G, 1, 1}};
               locked_issuance -> {tr, "TR-K08", #{provider => rogue, agent => Ag, amount => 1}, {stolen, G, 1, 1}}
           end,
    [{?COMPUTE, Op} || Op <- Steal ++ lists:duplicate(Flood, Tiny)];
%% An owner-run agent: buys digital services from other owners' agents (in AT, from its wallet), and brings what it
%% earned above its weekly budget back to its owner's CT.
agent(#{who := Ag, owner_agent := true, want := Want, budget := Budget, sellers := Sellers, abs := Abs, day := Day, group := G}) ->
    At = maps:get(at, view(Ag)),
    Buy = case Sellers of
              [] -> [];
              _ -> Seller = lists:nth(ars_seed:h({Ag, Abs}, length(Sellers)) + 1, Sellers),
                   [{?COMPUTE, {tr, "TR-041", #{from => Ag, to => Seller, amount => Want}, {agent_services, G, Want, Want}}}]
          end,
    Home = [{?COMPUTE, {tr, "TR-042", #{holder => Ag, amount => At - Budget}, none}} || Day rem 7 =:= 3, At > Budget],
    Buy ++ Home;
agent(#{who := Ag, compute := X0, model := Model, group := G} = D) ->
    %% from the data centre its owner chose (default the national one), at that data centre's price
    Prov = maps:get(provider, view(Ag), dc),
    X = X0 * maps:get(Prov, maps:get(prices, D, #{}), 100) div 100,
    case Model of
        prefunded -> [{?COMPUTE, {tr, "TR-041", #{from => Ag, to => Prov, amount => X}, {compute, G, X, X}}}];
        locked_issuance -> [{?COMPUTE, {tr, "TR-K08", #{provider => dc, agent => Ag, amount => X}, {compute, G, X, X}}}]
    end.

%% -- AI households (pilot step 3) ------------------------------------------------------------------------------------
%% Once a week an AI household asks the model, through eSE's model gate (ese_model: budget, no-model path, every
%% answer recorded for replay), how much to move into its agent's wallet and which data centre the agent uses. The
%% rule's decision is the no-model answer; an answer that cannot be read falls back to it too, and says so.
ai_decide(#{who := H, region := R, abs := Abs, days := Days, day := Day, agent := {_, Budget, _}, compute := Compute,
            regional_dc := RegDc, prices := Prices, hq := Hq} = D0, Rule, F, Ag) ->
    U = fun(X) -> X div 1000000 end,
    #{agent_at := AgAt, region_blocked := Rb} = view(H),
    RegPrice = maps:get(RegDc, Prices),
    Prompt = iolist_to_binary(io_lib:format(
        "Week ~b of the month, ~b days left.~n"
        "Household money: ~b CT. Electricity bill so far this month: ~b CT; electricity still to come this month: about ~b CT.~n"
        "The household spends about ~b CT a week on goods (this week so far: ~b CT).~n"
        "Agent wallet: ~b AT. The agent needs about ~b AT of compute a week at the national price; its usual weekly budget is ~b AT.~n"
        "Data centres: national, 1.00 AT per unit, owned by and buying its electricity in region ~w; regional, ~.2f AT per unit, "
        "owned by and buying its electricity in your region (region ~b).~n"
        "Your region now: ~.1f % of households are cut off for unpaid bills.~n"
        "Answer with JSON only: {\"top_up\": <AT to move from the household's money into the wallet now, 0 or more>, "
        "\"provider\": \"national\" or \"regional\", \"reason\": <one short sentence>}",
        [(Day - 1) div 7 + 1, Days - Day, U(maps:get(balance, F)), U(maps:get(owed, F)), U(maps:get(kwh_left, F)),
         U(maps:get(want_week, F)), U(maps:get(spent, F)), U(AgAt), U(7 * Compute), U(Budget), Hq, RegPrice / 100, R, Rb / 10])),
    NoModel = iolist_to_binary(json:encode(#{top_up => U(Rule), provider => <<"national">>, reason => <<"rule">>})),
    Key = iolist_to_binary(io_lib:format("arsim/~w/~b", [H, Abs])),
    Ref = make_ref(),
    %% the wall-clock deadline must cover the whole week's queue of AI households (model_deadline_ms); a decision
    %% past it takes the rule, recorded as deadline_passed
    ese_model:ask(household, #{key => Key, prompt => Prompt, sim_ns => Abs * ?DAY_NS, deadline_ms => maps:get(model_deadline_ms, D0, 3600000),
                               system => <<"You are the assistant of a household in a simulated economy (Averato Payment Rings). "
                                           "Once a week you decide how much of the household's money (CT) to move into its AI agent's "
                                           "wallet (AT), and which data centre the agent buys compute from.">>},
                  NoModel, self(), Ref),
    Res = receive {model_result, Ref, R0} -> R0
          after maps:get(model_deadline_ms, D0, 3600000) + 300000 -> #{path => no_model, reason => no_reply, answer => NoModel} end,
    {TopUp, Prov, Read} = case read_decision(maps:get(answer, Res), RegDc) of
                              {ok, T, P} -> {T, P, maps:get(path, Res)};
                              error -> {Rule, dc, unreadable}
                          end,
    %% what the household could spare: its money after this week's shopping, and that less the electricity still owed
    Money = maps:get(balance, F) - maps:get(spent, F),
    Spare = Money - maps:get(owed, F) - maps:get(kwh_left, F),
    {TopUp, Prov, [{?TOP_UP, {ai_decision, H, #{path => Read, reason => maps:get(reason, Res, null), top_up => TopUp,
                                                 rule_top_up => Rule, provider => Prov, agent => Ag,
                                                 money => Money, spare => Spare}}}]}.

read_decision(Answer, RegDc) ->
    try
        [_, Rest] = binary:split(Answer, <<"{">>),
        Obj = <<"{", (hd(binary:split(Rest, <<"}">>)))/binary, "}">>,
        #{<<"top_up">> := T, <<"provider">> := P} = json:decode(Obj),
        true = is_number(T) andalso T >= 0,
        Prov = case P of <<"regional">> -> RegDc; <<"national">> -> dc end,
        {ok, round(T * 1000000), Prov}
    catch _:_ -> error
    end.

%% The firm with the most supply, then the lowest price (ties: the household's usual shop first).
best_firm([], Usual) -> Usual;
best_firm(Cands, Usual) ->
    Score = fun(F) -> V = view(F), {maps:get(supply, V, 1000), -maps:get(price, V, 1000), F =:= Usual} end,
    hd(lists:sort(fun(A, B) -> Score(A) >= Score(B) end, Cands)).

%% Surplus to the owners, evenly; the remainder stays.
distribute(_, Surplus, Owners) when Surplus =< 0; Owners =:= [] -> [];
distribute(From, Surplus, Owners) ->
    Each = Surplus div length(Owners),
    [{?DISTRIBUTE, {tr, "TR-007", #{from => From, to => O, amount => Each}, none}} || Each > 0, O <- Owners].

step_actions(_, _) -> [].
report(_, _) -> #{}.
summary(D) -> maps:with([who, kind, blocked], D).
physics_state(D) -> maps:with([who, kind], D).
limit_defaults() -> #{}.
aggregate0() -> #{}.
aggregate_merge(_, _) -> #{}.
cluster_goal(Goal, _) -> Goal.
procedures() -> [].
plural() -> "participants".

%% -- ese_rules: no actuations ------------------------------------------------------------------------------------------
default_policy() -> #{version => <<"arsim-no-actuations-1">>}.
schema(_, _) -> {error, [no_actuations]}.
checks(_, _, _, _) -> {[no_actuations], #{}}.
violations() -> [no_actuations].
