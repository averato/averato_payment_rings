%% A worked cycle on configuration K-4 (mutual credit, prefunded agents), with exact balances at each step.
-module(ars_tr_tests).
-include_lib("eunit/include/eunit.hrl").

-define(K, 1000000).                         % 1 CT/AT/kWh in micro-units

ok(Id, P, S) ->
    {ok, S1, _, _} = ars_tr:apply(Id, P, S),
    S1.
bal(Id, S) -> ars_state:balance(Id, S).

city() ->
    S0 = ars_state:new(#{a_loss => {1, 100}}),                              % F4: 1 % of delivery issuance to the loss fund
    lists:foldl(fun(P, S) -> ok("TR-K01", P, S) end, S0,
                [#{id => p1, type => producer}, #{id => h1, type => household}, #{id => h2, type => household},
                 #{id => f1, type => firm}, #{id => dc, type => provider}, #{id => a1, type => agent, principal => h1}]).

delivery_issuance_and_settlement_test() ->
    S1 = ok("TR-028", #{delivery_id => d1, producer => p1, consumer => h1, quantity => 10 * ?K}, city()),
    S2 = ok("TR-029", #{delivery_id => d1}, S1),
    ?assertEqual(9900000, bal({ct, p1}, S2)),                               % producer: 10 − 1 %
    ?assertEqual(100000, bal({ct, loss_fund}, S2)),
    ?assertEqual(10 * ?K, ars_state:debt_total(h1, S2)),
    ?assertEqual(10 * ?K, ars_state:supply(ct, S2)),
    %% the same delivery cannot be used twice (E-101)
    ?assertMatch({error, already_attributed, _}, ars_tr:apply("TR-029", #{delivery_id => d1}, S2)),
    ?assertMatch({error, already_attributed, _}, ars_tr:apply("TR-031", #{delivery_id => d1}, S2)),
    %% h1 earns 6 CT from the producer and settles 6 of its 10 CT debt: 6 CT destroyed
    S3 = ok("TR-007", #{from => p1, to => h1, amount => 6 * ?K}, S2),
    S4 = ok("TR-030", #{debtor => h1, amount => 6 * ?K}, S3),
    ?assertEqual(4 * ?K, ars_state:debt_total(h1, S4)),
    ?assertEqual(4 * ?K, ars_state:supply(ct, S4)),
    ?assertMatch({error, over_debt, _}, ars_tr:apply("TR-030", #{debtor => h1, amount => 5 * ?K}, S4)).

pay_electricity_directly_test() ->
    S1 = ok("TR-K01", #{id => x, type => household}, city()),
    S2 = ok("TR-028", #{delivery_id => d1, producer => p1, consumer => h1, quantity => 2 * ?K}, S1),
    %% h1 has no CT: paying directly fails and leaves everything unchanged
    ?assertEqual({error, {insufficient_balance, {ct, h1}}, S2}, ars_tr:apply("TR-031", #{delivery_id => d1}, S2)).

credit_classification_and_partial_write_off_test() ->
    S1 = ok("TR-033", #{member => f1, limit => 20 * ?K}, city()),
    S2 = ok("TR-034", #{member => f1, amount => 8 * ?K}, S1),
    ?assertEqual(8 * ?K, bal({ct, f1}, S2)),
    ?assertMatch({error, over_limit, _}, ars_tr:apply("TR-034", #{member => f1, amount => 13 * ?K}, S2)),
    ?assertMatch({error, limit_below_drawn, _}, ars_tr:apply("TR-033", #{member => f1, limit => 5 * ?K}, S2)),
    %% classification changes no amount (no penalty) and blocks new credit
    S3 = ok("TR-036", #{debt_id => {credit, f1}, to => delinquent}, S2),
    ?assertEqual(8 * ?K, ars_state:debt_total(f1, S3)),
    ?assertMatch({error, member_blocked, _}, ars_tr:apply("TR-034", #{member => f1, amount => ?K}, S3)),
    %% bad debt larger than the loss fund: partial write-off, remainder stays as bad debt, ring STRESS
    S4 = ok("TR-028", #{delivery_id => d9, producer => p1, consumer => h2, quantity => 50 * ?K}, S3),
    S5 = ok("TR-029", #{delivery_id => d9}, S4),                            % loss fund receives 0.5
    S6 = ok("TR-036", #{debt_id => {credit, f1}, to => bad}, S5),
    {ok, S7, _, Events} = ars_tr:apply("TR-037", #{debt_id => {credit, f1}}, S6),
    ?assertEqual(0, bal({ct, loss_fund}, S7)),
    ?assertEqual(8 * ?K - 500000, ars_state:debt_total(f1, S7)),
    ?assertMatch([{ring_state, ct, stress, {bad_debt_remaining, {credit, f1}, 7500000}}], Events).

agent_bridge_and_provider_loop_test() ->
    S1 = ok("TR-028", #{delivery_id => d1, producer => p1, consumer => h1, quantity => 5 * ?K}, city()),
    S2 = ok("TR-029", #{delivery_id => d1}, S1),
    S3 = ok("TR-007", #{from => p1, to => h1, amount => 4 * ?K}, S2),
    S4 = ok("TR-039", #{principal => h1, ceiling => 3 * ?K}, S3),
    %% h1 funds its agent: CT burned, AT minted, within the ceiling
    S5 = ok("TR-040", #{agent => a1, amount => 3 * ?K}, S4),
    ?assertEqual(?K, bal({ct, h1}, S5)),
    ?assertEqual(3 * ?K, bal({at, a1}, S5)),
    ?assertMatch({error, over_principal_ceiling, _}, ars_tr:apply("TR-040", #{agent => a1, amount => 1}, S5)),
    %% C8: a restricted principal moves no AVER to its agents, even within its ceiling (EnergyMint bridge_in)
    S5r = ok("TR-039", #{principal => h1, ceiling => 4 * ?K}, S5),
    ?assertMatch({error, principal_blocked, _},
                 ars_tr:apply("TR-040", #{agent => a1, amount => 1}, S5r#{blocked := sets:add_element(h1, maps:get(blocked, S5r))})),
    %% the agent buys compute; the provider pays its electricity in AT; the rest returns to its CT
    S6 = ok("TR-041", #{from => a1, to => dc, amount => 2 * ?K}, S5),
    S7 = ok("TR-028", #{delivery_id => d2, producer => p1, consumer => dc, quantity => ?K}, S6),
    S8 = ok("TR-032", #{delivery_id => d2}, S7),
    S9 = ok("TR-042", #{holder => dc, amount => ?K}, S8),
    ?assertEqual(?K, bal({at, p1}, S9)),
    ?assertEqual(?K, bal({ct, dc}, S9)),
    %% CT + AT outstanding still equal the debts that created them (invariant I3)
    ?assertEqual(ars_state:debt_total(S9), ars_state:supply(ct, S9) + ars_state:supply(at, S9)).

ring_separation_test() ->
    S = city(),
    ?assertEqual(undefined, ars_state:account({ct, a1}, S)),               % agents hold no CT
    ?assertEqual(undefined, ars_state:account({at, h1}, S)),               % households hold no AT
    ?assertMatch({error, {no_account, {at, h1}}, _}, ars_tr:apply("TR-041", #{from => a1, to => h1, amount => 1}, S)).

tick_changes_no_amounts_test() ->
    S1 = ok("TR-033", #{member => f1, limit => 5 * ?K}, city()),
    S2 = ok("TR-034", #{member => f1, amount => 5 * ?K}, S1),
    S3 = ok("TR-K02", #{}, S2),
    ?assertEqual(maps:get(accounts, S2), maps:get(accounts, S3)),
    ?assertEqual(maps:get(debts, S2), maps:get(debts, S3)).

%% C8 (params c8 => true): a household with overdue debt is never cut off; it stays supplied and its debt grows. Without
%% C8, or outside the rings (partial adoption), the same delivery is refused.
c8_household_never_cut_off_test() ->
    Blocked = fun(Params, Rings) ->
        S0 = ars_state:new(Params#{a_loss => {0, 1}}),
        S1 = lists:foldl(fun(P, S) -> ok("TR-K01", P, S) end, S0,
                         [#{id => p1, type => producer}, #{id => h1, type => household, rings => Rings}]),
        S2 = ok("TR-029", #{delivery_id => d1}, ok("TR-028", #{delivery_id => d1, producer => p1, consumer => h1, quantity => 2 * ?K}, S1)),
        S3 = ok("TR-036", #{debt_id => {delivery, d1}, to => delinquent}, S2),
        true = sets:is_element(h1, maps:get(blocked, S3)),
        ars_tr:apply("TR-029", #{delivery_id => d2}, ok("TR-028", #{delivery_id => d2, producer => p1, consumer => h1, quantity => ?K}, S3))
    end,
    {ok, S, _, _} = Blocked(#{c8 => true}, true),
    ?assertEqual(3 * ?K, ars_state:debt_total(h1, S)),                       % supplied: the debt grows
    ?assert(sets:is_element(h1, maps:get(blocked, S))),                      % still restricted
    ?assertMatch({error, consumer_blocked, _}, Blocked(#{}, true)),          % without C8: cut off
    ?assertMatch({error, consumer_blocked, _}, Blocked(#{c8 => true}, false)). % outside the rings: no C8
