%% Replays of every crisis for the process view (docs/REPLAY_FORMAT.md §6; TechUpgrade #17): each crisis twice, today's
%% economy against the rings, with the fields that pair them (economy, study + crisis or episode, label, pair,
%% month_labels). One replay per call, for tools that run them one Erlang node at a time:
%%   ars_replays:one(["full_set:c_a:none"]) | ["bank_closure:90:euro"] | ["history:debt_el:rings"] | ["adoption:50"]
-module(ars_replays).
-export([one/1, specs/0]).

%% Every replay to publish, as the argument of one/1.
-spec specs() -> [string()].
specs() ->
    [lists:flatten(["full_set:", atom_to_list(C), ":", L]) || C <- [c_a, c_b, c_c, c_d, c_e], L <- ["none", "set"]]
    ++ [lists:flatten(["bank_closure:", integer_to_list(D), ":", M]) || D <- [30, 90, 180], M <- ["euro", "rings"]]
    ++ ["bank_closure:90+6:euro", "bank_closure:90+6:rings", "bank_closure:90+6:rings_all"]
    ++ [lists:flatten(["history:", binary_to_list(Id), ":", M]) || #{<<"id">> := Id} <- ars_history:episodes(), M <- ["euro", "rings"]]
    ++ ["adoption:50", "adoption:100"]
    ++ [lists:flatten(["varna:", C, ":", M]) || C <- varna_crises(), M <- ["euro", "rings"]].

%% Varna through the crises (docs/DEMO_SCENARIO.md, Part 2): Bulgaria's own episodes, Cyprus's bail-in for comparison,
%% and a 90-day bank closure; each with the euro economy alone and with the rings, on a representative sample scaled
%% to the city's households.
varna_crises() -> ["gfc_bg", "ktb_bg", "covid_bg", "energy_bg", "bailin_cy", "bank_closure_90"].

-define(VARNA_PEOPLE, 330000).          % the 2021 census, rounded (to be confirmed before the video)
-define(VARNA_HOUSEHOLDS, 140000).

-spec one([string()]) -> no_return().
one([Spec]) ->
    ok = logger:set_primary_config(level, error),
    {Name, Meta, E, Months} = spec(string:split(Spec, ":", all)),
    {_, Reports, Replay} = ars_swarm:run_replay(ars_exp_config:grid("K-4"), E#{replay => groups}, Months),
    Dir = os:getenv("ARSIM_REPLAY_DIR", "."),
    File = filename:join(Dir, Name ++ ".json"),
    ok = ars_swarm_replay:write(File, Meta#{name => list_to_binary(Name), configuration => <<"K-4">>,
                                            profile => maps:get(profile_name, E, <<"human">>)}, Reports, Replay),
    io:format("~s~n", [File]),
    halt().

%% The five crises with no protection and with the recommended set (study full_set, spec S-21).
spec(["full_set", C, L]) ->
    Set = #{sectors => true, internal_sectors => [food, health, housing_utilities, services, transport_fuel],
            firm_credit_days => 80, household_essential_credit_days => 30, essential_first => true},
    None = #{sectors => true, internal_sectors => [], firm_credit_days => 10, household_essential_credit_days => 0,
             essential_first => false},
    {Economy, Levers} = case L of "set" -> {rings, Set}; "none" -> {euro, None} end,
    E = maps:merge(maps:remove(months, ars_policy:baseline()), Levers#{crisis => list_to_atom(C), replay_economy => Economy,
                                                                     profile_name => <<"agent_heavy">>}),
    {"full_set_" ++ C ++ "_" ++ L,
     #{economy => Economy, study => full_set, crisis => list_to_binary(C), label => list_to_binary(L),
       pair => list_to_binary("full_set_" ++ C)}, E, 12};
%% Every bank closed (study bank_closure, spec S-23): D days, or 90 days and six months of collapsed trade ("90+6").
spec(["bank_closure", D, M]) ->
    {Days, After} = case D of "90+6" -> {90, 6}; _ -> {list_to_integer(D), 0} end,
    Economy = list_to_atom(M),
    E = maps:merge(maps:merge(ars_econ:profile(human),
                              #{population => 2000, region_mean => 1000, market => true, sectors => true, agent_settlement => prudent,
                                crisis => bank_closure, crisis_start_month => 2, closure_days => Days, bank_aftermath_months => After,
                                replay_economy => case Economy of euro -> euro; _ -> rings end}),
                   economy(Economy)),
    Label = case After of 0 -> D ++ " days"; _ -> "90 days + 6 months of collapsed trade" end,
    {"bank_closure_" ++ re:replace(D, "\\+", "_", [{return, list}]) ++ "_" ++ M,
     #{economy => Economy, study => bank_closure, crisis => list_to_binary(D), label => list_to_binary(Label),
       pair => list_to_binary("bank_closure_" ++ D)}, E, 12};
spec(["varna", C, M]) ->
    {_, Meta0, E, Months} = case C of
                                "bank_closure_90" -> spec(["bank_closure", "90", M]);
                                _ -> spec(["history", C, M])
                            end,
    Sample = maps:get(population, E),
    City = #{name => <<"Varna">>, people => ?VARNA_PEOPLE, households => ?VARNA_HOUSEHOLDS, sample_households => Sample,
             scale => ?VARNA_HOUSEHOLDS / Sample},
    Label = case M of "euro" -> <<"Varna, the euro economy alone">>; _ -> <<"Varna, with the Averato rings">> end,
    {"varna_" ++ C ++ "_" ++ M,
     maps:merge(Meta0, #{study => varna, label => Label, pair => list_to_binary("varna_" ++ C), city => City,
                         crisis => list_to_binary(C)}), E, Months};
%% A historical episode (the newest historical check), with its real months on the timeline.
spec(["history", Id, M]) ->
    Mode = list_to_atom(M),
    {E, Months, Labels} = ars_history:replay_config(list_to_binary(Id), Mode),
    {"history_" ++ Id ++ "_" ++ M,
     #{economy => Mode, episode => list_to_binary(Id), label => list_to_binary(M), pair => list_to_binary("history_" ++ Id),
       month_labels => Labels}, E#{replay_economy => Mode}, Months};
%% Partial adoption in 2027 under a 90-day bank closure: the two economies side by side in one replay.
spec(["adoption", P]) ->
    E = maps:merge(maps:merge(ars_econ:profile(human),
                              #{population => 2000, region_mean => 1000, market => true, agent_settlement => prudent,
                                crisis => bank_closure, crisis_start_month => 2, closure_days => 90,
                                adoption_pct => list_to_integer(P), non_adopter_credit_days => 10, banks_are_ledger => true,
                                labour_rule => {output_elasticity, 400}}),
                   economy(rings)),
    {"adoption_" ++ P ++ "_bank_closure_90",
     #{economy => rings, study => partial_adoption_2027, crisis => <<"bank_closure_90">>, label => list_to_binary(P ++ " % in the rings"),
       pair => <<"adoption_bank_closure_90">>}, E, 12}.

economy(euro) ->
    #{sectors => true, internal_sectors => [], firm_credit_days => 10, household_essential_credit_days => 0,
      essential_first => false, banks_are_ledger => true};
economy(rings) ->
    #{sectors => true, internal_sectors => [food, health, housing_utilities, services, transport_fuel], firm_credit_days => 80,
      household_essential_credit_days => 30, essential_first => true};
economy(rings_all) ->
    (economy(rings))#{internal_sectors => [food, health, housing_utilities, services, transport_fuel, manufactured]}.
