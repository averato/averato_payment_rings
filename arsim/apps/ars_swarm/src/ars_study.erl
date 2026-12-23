%% Studies that are not one-at-a-time lever rankings (ars_policy), one run per Erlang node, for tools/study.sh. Each run
%% prints one JSON line in the form of tools/policy_study.sh (lever "combined", value = the study's own parameters).
%%
%%   outage:Days:Hh:Firm   the Averato Ledger down for Days (F-28 redone): offline payments capped per kind of payer,
%%                         households at Hh days of their basket, firms and producers at Firm days of an average
%%                         firm's wage bill; "inf" for no cap, 0 for no offline payments; Firm "own<N>": each firm N
%%                         days of its own wage bill (producers and the national firm: no offline payments)
%%   poutage:Days:Hh:Firm  the same with the offline purses as built (offline_purse): set aside in advance from the
%%                         owner's own money, never spendable online or for electricity, refilled monthly
%%   crisis:Crisis:Purse:C8   the F-28 economy under Crisis (c_a, c_b, c_c, c_d, bank_closure, ledger_outage, none),
%%                         Purse "p14" (households 14 days of their basket, firms 14 days of their own wages, as
%%                         decided), "c14" (the earlier model: the same caps, nothing set aside) or "none", C8 on|off (a household is never cut off); optionally :Month (the crisis's
%%                         start month, default 2) and :Refill (half, the default | quarter | once: not after an outage)
%%   adopt:Mode:Crisis:Pct:Seed   partial adoption in 2027 (F-26/F-27 on another draw): Pct % of households and firms in the
%%                         rings, chosen at random or essential producers and their workers first (Mode random|essential)
-module(ars_study).
-export([run_line/1, outage/3, adopt/4, crisis/3]).

-define(INF, 1000000000000000000).

-spec run_line([string()]) -> no_return().
run_line([Spec]) ->
    ok = logger:set_primary_config(level, error),
    {Study, Levers, E} =
        case string:split(Spec, ":", all) of
            ["outage", D, Hh, Firm] -> {ledger_outage, #{outage_days => list_to_integer(D), offline_cap_hh_days => list_to_binary(Hh),
                                                         offline_cap_firm_days => list_to_binary(Firm)},
                                        outage(list_to_integer(D), Hh, Firm)};
            ["outage1", D, Cap | Ad] ->
                %% ledger_outage (13 Dec) redone: one offline cap for every payer, Cap days of a household's basket
                E1 = maps:without([offline_cap_firm, offline_cap_firm_own_days], outage(list_to_integer(D), Cap, "0")),
                {Lv, E2} = case Ad of
                               [] -> {#{}, E1};
                               [P] -> {#{adoption_pct => list_to_integer(P)}, E1#{adoption_pct => list_to_integer(P), banks_are_ledger => true}}
                           end,
                {ledger_outage_v2, Lv#{outage_days => list_to_integer(D), offline_cap_days => list_to_binary(Cap)}, E2};
            ["poutage", D, Hh, Firm] -> {ledger_outage_purse, #{outage_days => list_to_integer(D), offline_cap_hh_days => list_to_binary(Hh),
                                                                offline_cap_firm_days => list_to_binary(Firm), offline_purse => true},
                                         (outage(list_to_integer(D), Hh, Firm))#{offline_purse => true}};
            ["crisis", Cr, Purse, C8 | More] ->
                %% optional: the crisis's start month (default 2), and the purse refill: half | quarter | once
                {Month, Refill} = case More of [] -> {2, "half"}; [M] -> {list_to_integer(M), "half"}; [M, R] -> {list_to_integer(M), R} end,
                {crisis_purse_c8, #{crisis => list_to_atom(Cr), purse => list_to_binary(Purse), c8 => C8 =:= "on",
                                    start_month => Month, refill => list_to_binary(Refill)},
                 (crisis(list_to_atom(Cr), Purse, C8 =:= "on"))#{crisis_start_month => Month,
                     purse_refill_div => case Refill of "quarter" -> 4; _ -> 2 end, purse_refill_after_outage => Refill =/= "once"}};
            ["adopt", Mode, Cr, P, Sd] -> {adoption_seeds, #{adoption_mode => list_to_atom(Mode), adoption_pct => list_to_integer(P),
                                                             seed => list_to_integer(Sd)},
                                           adopt(list_to_atom(Mode), list_to_atom(Cr), list_to_integer(P), list_to_integer(Sd))}
        end,
    {_, Rs} = ars_swarm:run(ars_exp_config:grid("K-4"), E, 12),
    I = ars_policy:impact(Rs),
    io:format("~s~n", [json:encode(maps:merge(maps:without([crisis, levers], I),
        #{crisis => atom_to_binary(maps:get(crisis, E)), lever => <<"combined">>, study => Study,
          value => iolist_to_binary(io_lib:format("~0p", [Levers])),
          employment_by_month => [maps:get(employment, maps:get(market, R), null) || R <- Rs],
          consumption_level_by_month => [maps:get(real_goods_bought, maps:get(market, R), null) || R <- Rs],
          %% partial adoption: households cut off inside the rings and outside them, by month
          cut_off_adopters_by_month => [case maps:get(adoption, R, null) of null -> null; A -> maps:get(cut_off_adopters, A) end || R <- Rs],
          cut_off_others_by_month => [case maps:get(adoption, R, null) of null -> null; A -> maps:get(cut_off_others, A) end || R <- Rs],
          continuity_by_month => [maps:get(payment_continuity_milli, R) || R <- Rs]}))]),
    halt().

%% The economy of F-26/F-27: the recommended set, human households, today's banks beside the rings (banks_are_ledger),
%% Pct % adopting, under Crisis (c_a, bank_closure, …), on draw Seed.
-spec adopt(atom(), atom(), pos_integer(), non_neg_integer()) -> map().
adopt(Mode, Crisis, Pct, Seed) ->
    (base())#{banks_are_ledger => true, closure_days => 90, adoption_mode => Mode, adoption_pct => Pct, crisis => Crisis,
              seed => Seed}.

base() ->
    maps:merge(ars_econ:profile(human),
               #{population => 2000, region_mean => 1000, market => true, sectors => true,
                 internal_sectors => [food, health, housing_utilities, services, transport_fuel],
                 firm_credit_days => 80, household_essential_credit_days => 30, essential_first => true,
                 agent_settlement => prudent, non_adopter_credit_days => 10,
                 labour_rule => {output_elasticity, 400}, crisis_start_month => 2, crisis_months => 6,
                 hh_per_firm => 20}).

%% The F-28 economy under Crisis, with or without the decided purses (14 + own 14 days) and C8. A ledger_outage here
%% lasts 14 days.
-spec crisis(atom(), string(), boolean()) -> map().
crisis(Crisis, Purse, C8) ->
    E0 = case Crisis of
             ledger_outage -> outage(14, "14", "own14");
             _ -> (outage(14, "14", "own14"))#{crisis => Crisis}
         end,
    E1 = maps:without([outage_days], E0#{c8 => C8}),
    E2 = case Crisis of ledger_outage -> E1#{outage_days => 14}; _ -> E1 end,
    case Purse of
        "p14" -> E2#{offline_purse => true};
        "c14" -> E2;                       % the earlier model: caps of 14 + own 14 days, nothing set aside in advance
        "none" when Crisis =:= ledger_outage -> E2#{offline_cap => 0, offline_cap_firm => 0, offline_cap_firm_own_days => 0};
        "none" -> E2
    end.

%% The economy of F-26..F-28 (the recommended set, human households, today's banks beside the rings) with the Ledger
%% down for Days and offline caps per kind of payer.
-spec outage(pos_integer(), string(), string()) -> map().
outage(Days, Hh, Firm) ->
    Base = maps:merge(ars_econ:profile(human),
                      #{population => 2000, region_mean => 1000, market => true, sectors => true,
                        internal_sectors => [food, health, housing_utilities, services, transport_fuel],
                        firm_credit_days => 80, household_essential_credit_days => 30, essential_first => true,
                        agent_settlement => prudent, non_adopter_credit_days => 10,
                        labour_rule => {output_elasticity, 400}, crisis_start_month => 2, crisis_months => 6,
                        hh_per_firm => 20}),
    Basket = maps:get(basket_day, Base) * 1000000,
    Payroll = maps:get(wage_day, Base) * 1000000 * maps:get(hh_per_firm, Base),
    Cap = fun("inf", _) -> ?INF; (N, Unit) -> list_to_integer(N) * Unit end,
    E = Base#{crisis => ledger_outage, outage_days => Days, offline_cap => Cap(Hh, Basket)},
    case Firm of
        "own" ++ N -> E#{offline_cap_firm => 0, offline_cap_firm_own_days => list_to_integer(N)};
        _ -> E#{offline_cap_firm => Cap(Firm, Payroll)}
    end.
