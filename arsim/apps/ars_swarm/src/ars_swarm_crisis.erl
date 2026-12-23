%% Crisis scenarios of the Payment Rings specification v0.0.5 §13.6, as scheduled eSE clock events: each event either
%% injects faults into participants (eSE's fault call on their owners) or gives the Ledger a governance action.
%% Events run after a step's barrier and before the Ledger settles, in a fixed order — a crisis run is reproducible.
%%
%%   c_b  internal credit contraction: 30 % of local firms lose half their customers (to the other firms — the money
%%        stays in the economy); every firm's credit limit is cut to half, never below what it has drawn
%%   c_c  energy crisis: generation −40 % (of the producers in crisis_regions, default all) for crisis_months;
%%        households are served first, firms short of electricity sell less
%%   c_d  simultaneous: c_b + c_c + households consuming 20 % less
%%   c_e  agent economy disruption: the compute provider is down for 14 days; 10 % of agents are compromised for 30 days,
%%        draining what they can reach to a rogue provider and flooding the Ledger (200 tiny payments a day each)
%%
%%   c_a  external financial collapse (with external_economy => true): import prices +50 % (euro depreciation), export
%%        demand −30 %, external credit frozen, for crisis_months; firms that cannot pay their imported inputs produce less
%%   c_d  is c_a + c_b + c_c + households consuming 20 % less (c_a has no effect without the external economy)
%%   history  a historical crisis (ars_history, data/history/episodes.json): history_shocks is one map per month of the
%%        episode, the first being the reference month; from the end of month crisis_start_month, each month sets the
%%        external conditions (import_price_pct, export_index_pct, credit_limit_pct) and households' consumption_pct
%%   ledger_outage  the Averato Ledger down for outage_days; offline_cap: offline payments per payer
%%   bank_closure  every bank in the world closed for closure_days (default 90): no euro moves at the Gate (imports cannot be
%%        paid, exports are not paid, external credit stops). With banks_are_ledger (today's economy, where domestic money
%%        is bank money) deposits are frozen too, except bank_cash_pct (default 20) % held as cash, and bank credit is
%%        paused. bank_aftermath_months: after reopening, C-A conditions for that many months
%% Timing: the crisis starts at the end of month crisis_start_month (default 2) and lasts crisis_months (default 6).
-module(ars_swarm_crisis).
-export([events/3, apply/1]).

-define(DAY_NS, 86400000000000).

%% [{Day, Action}]; Who: #{producers, local_firms, households, agents, provider} (participant ids).
-spec events(atom(), map(), map()) -> [{pos_integer(), term()}].
events(none, E, Who) -> lists:keysort(1, purses(E, Who));
events(Crisis, E, Who) ->
    Days = maps:get(days, E),
    Start = maps:get(crisis_start_month, E, 2) * Days,
    End = Start + maps:get(crisis_months, E, 6) * Days,
    lists:keysort(1, scenario(Crisis, Start, End, E, Who) ++ purses(E, Who)).

%% Offline purses as built (OfflinePurse, owner's approval 16 Dec 2026): with offline_purse => true, every household and
%% firm in the rings sets its purse aside from its own money from day 1 and keeps it topped up at each month's start,
%% from at most 1/purse_refill_div (default 2) of what it has (purse_refill_after_outage false: not after an outage); the purse can neither be spent online nor pay electricity. Targets: households
%% offline_cap (µCT); firms offline_cap_firm_own_days of their own daily wage bill, else offline_cap_firm. During a
%% Ledger outage the purse pays the offline payments, up to what it holds (ledger_outage, Cap = purse).
purses(E, Who) ->
    case maps:get(offline_purse, E, false) of
        false -> [];
        true ->
            Members = case maps:get(adopters, Who, []) of [] -> all; L -> sets:from_list(L) end,
            In = fun(W) -> Members =:= all orelse sets:is_element(W, Members) end,
            Hh = maps:get(offline_cap, E, 0),
            Own = maps:get(offline_cap_firm_own_days, E, undefined),
            FirmFlat = maps:get(offline_cap_firm, E, Hh),
            Targets = maps:from_list([{H, Hh} || H <- maps:get(households, Who), In(H), Hh > 0]
                                     ++ [{F, case Own of undefined -> FirmFlat; N -> N * B end}
                                         || F := B <- maps:get(firm_bills, Who, #{}), In(F)]),
            Days = maps:get(days, E),
            Rule = {maps:get(purse_refill_div, E, 2), maps:get(purse_refill_after_outage, E, true)},
            [{1, {govern, {purses, fund, maps:filter(fun(_, T) -> T > 0 end, Targets), Rule}}}
             | [{M * Days + 1, {govern, {purses, refill}}} || M <- lists:seq(1, 11)]]
    end.

scenario(c_b, Start, End, E, Who) ->
    Hit = share(maps:get(local_firms, Who), 30, c_b),
    %% crisis_credit_cut => false: governance keeps firms' credit limits instead of halving them
    [{Start, {fault, Hit, {set, demand_share, 500}}}]
    ++ [{Start, {govern, {cut_limits, 50}}} || maps:get(crisis_credit_cut, E, true)]
    ++ [{End, {fault, Hit, {clear, demand_share}}}];
scenario(c_c, Start, End, E, Who) ->
    Ps = case maps:get(crisis_regions, E, all) of
             all -> maps:get(producers, Who);
             Rs -> [P || P = {p, R} <- maps:get(producers, Who), lists:member(R, Rs)]
         end,
    [{Start, {fault, Ps, {set, generation, 60}}}, {End, {fault, Ps, {clear, generation}}}];
scenario(c_a, Start, End, _, _) ->
    [{Start, {govern, {external, #{import_price_pct => 150, export_index_pct => 70, credit_frozen => true}}}},
     {End, {govern, {external, normal}}}];
scenario(c_d, Start, End, E, Who) ->
    scenario(c_a, Start, End, E, Who) ++ scenario(c_b, Start, End, E, Who) ++ scenario(c_c, Start, End, E, Who)
    ++ [{Start, {fault, maps:get(households, Who), {set, consumption, 80}}},
        {End, {fault, maps:get(households, Who), {clear, consumption}}}];
scenario(history, Start, _, E, Who) ->
    Days = maps:get(days, E),
    Hh = maps:get(households, Who),
    lists:append(
      [[{Start + (K - 1) * Days, {govern, {external, maps:with([import_price_pct, export_index_pct, export_price_pct,
                                                                 credit_limit_pct], M)}}},
        {Start + (K - 1) * Days, {fault, Hh, {set, consumption, maps:get(consumption_pct, M)}}}]
       %% today's economy: firms' bank credit tightens with the same credit stress (the rings' credit is not bank credit)
       ++ [{Start + (K - 1) * Days, {govern, {domestic_credit, maps:get(credit_limit_pct, M)}}}
           || maps:get(domestic_credit_follows_stress, E, false)]
       || {K, M} <- lists:enumerate(tl(maps:get(history_shocks, E)))]);
%% The Averato Ledger itself down for outage_days: no payment in the rings can be recorded (meters queue their readings
%% and deliveries continue, C8). offline_cap (µCT per payer and outage): payments made offline and recorded when the
%% Ledger is back, up to that cap; with offline_cap_firm, that cap is for households and offline_cap_firm for every
%% other payer (firms, producers), since a payroll is far larger than a household's basket; with
%% offline_cap_firm_own_days N, each firm's cap is N days of its own wage bill instead (others keep offline_cap_firm).
%% With partial adoption, only the rings' members are affected: the others' banks work.
scenario(ledger_outage, Start, _, E, Who) ->
    Days = maps:get(outage_days, E, 3),
    Hh = maps:get(offline_cap, E, 0),
    Cap = case {maps:find(offline_cap_firm, E), maps:find(offline_cap_firm_own_days, E)} of
              {error, error} -> Hh;
              {Firm, error} -> {Hh, element(2, Firm)};
              {Firm, {ok, N}} -> {Hh, case Firm of {ok, F} -> F; error -> 0 end,
                                  #{F => N * B || F := B <- maps:get(firm_bills, Who, #{})}}
          end,
    Cap1 = case maps:get(offline_purse, E, false) of true -> purse; false -> Cap end,
    [{Start, {govern, {ledger_down, true, Cap1, maps:get(adopters, Who, all)}}},
     {Start + Days, {govern, {ledger_down, false, 0, all}}}];
scenario(bank_closure, Start, _, E, Who) ->
    Close = Start + maps:get(closure_days, E, 90),
    Days = maps:get(days, E),
    After = case maps:get(bank_aftermath_months, E, 0) of
                0 -> [{Close, {govern, {external, normal}}}];
                M -> [{Close, {govern, {external, #{gate_closed => false, import_price_pct => 150, export_index_pct => 70,
                                                    credit_frozen => true}}}},
                      {Close + M * Days, {govern, {external, normal}}}]
            end,
    [{Start, {govern, {external, #{gate_closed => true}}}} | After]
    ++ case maps:get(banks_are_ledger, E, false) of
           false -> [];
           %% with partial adoption, the rings' members keep their money and credit: only the others' banks close
           true -> [{Start, {govern, {bank_freeze, maps:get(bank_cash_pct, E, 20), maps:get(adopters, Who, [])}}},
                    {Start, {govern, {credit_paused, {except, maps:get(adopters, Who, [])}}}},
                    {Close, {govern, bank_unfreeze}}, {Close, {govern, {credit_paused, false}}}]
       end;
scenario(c_e, Start, _, E, Who) ->
    Bad = share(maps:get(agents, Who), 10, c_e),
    [{Start, {fault, maps:get(provider, Who), {set, down, true}}},
     {Start + 14, {fault, maps:get(provider, Who), {clear, down}}},
     {Start, {fault, Bad, {set, compromised, maps:get(flood_per_agent, E, 200)}}},
     {Start + 30, {fault, Bad, {clear, compromised}}}].

%% A stable selection of Pct % of the ids.
share(Ids, Pct, Salt) -> [I || I <- Ids, ars_seed:h({Salt, I}, 100) < Pct].

%% Run as an eSE clock event (mfa). eSE only logs a failing event, so a failure here is handed to the Ledger, which
%% then stops the run: a crisis that did not happen must not pass as one that did.
-spec apply(term()) -> ok.
apply(Action) ->
    try do(Action)
    catch C:E -> ars_swarm_ledger:fail({crisis_event, Action, C, E})
    end.

do({fault, Ids, Fault}) ->
    lists:foreach(fun(W) ->
                          Pid = ese:whereis(iolist_to_binary(io_lib:format("~w", [W]))),
                          ok = element(1, {ok, gen_server:call(Pid, {fault, Fault})})
                  end, Ids);
do({govern, Action}) -> ars_swarm_ledger:govern(Action).
