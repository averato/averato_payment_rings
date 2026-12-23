%% Worked scenarios: capacity series (IT), the Gate, loss models F5 and F6, and the period report.
-module(ars_tr_it_tests).
-include_lib("eunit/include/eunit.hrl").

-define(K, 1000000).                         % 1 kWh in µkWh, 1 CT in micro-units
-define(MWH, 1000000000).                    % 1 MWh in µkWh

ok(Id, P, S) ->
    case ars_tr:apply(Id, P, S) of
        {ok, S1, _, _} -> S1;
        Other -> erlang:error({unexpected, Id, P, element(2, Other)})
    end.
err(Id, P, S) -> {error, Code, S} = ars_tr:apply(Id, P, S), Code.
reg(Ps, S0) -> lists:foldl(fun(P, S) -> ok("TR-K01", P, S) end, S0, Ps).

series() ->
    S0 = reg([#{id => p1, type => producer}, #{id => h1, type => household},
              #{id => i1, type => investor, eligible => true}, #{id => i2, type => investor, eligible => true},
              #{id => i3, type => investor}], ars_state:new()),
    %% a solar park: P90 lifetime distributable output 100 MWh, 1 IT = 1 MWh, capital €20,000
    ok("TR-S01", #{series => s1, owner => p1, unit => ?MWH, p90 => 100 * ?MWH, capital_eur => 2000000,
                   capital_ct => 0}, S0).

subscription_and_issuance_test() ->
    S0 = series(),
    ?assertEqual(investor_not_eligible, err("TR-046", #{series => s1, investor => i3, eur_cents => 1000}, S0)),
    S1 = ok("TR-046", #{series => s1, investor => i1, eur_cents => 1200000}, S0),
    S2 = ok("TR-046", #{series => s1, investor => i2, eur_cents => 600000}, S1),
    ?assertEqual(over_subscribed, err("TR-046", #{series => s1, investor => i2, eur_cents => 300000}, S2)),
    %% euros appear only in the external ledger; no token was created by subscribing
    ?assertEqual(0, ars_state:supply({it, s1}, S2)),
    ?assertEqual(2, length(maps:get(external, S2))),
    {ok, S3, _, [{issued, s1, 90, _}]} = ars_tr:apply("TR-047", #{series => s1}, S2),
    ?assertEqual(60, ars_state:balance({{it, s1}, i1}, S3)),             % €12,000 / (€20,000 / 100 units)
    ?assertEqual(30, ars_state:balance({{it, s1}, i2}, S3)),
    ?assertEqual(series_already_issued, err("TR-047", #{series => s1}, S3)),
    ?assertEqual(series_already_issued, err("TR-046", #{series => s1, investor => i1, eur_cents => 1}, S3)).

issued() ->
    S = lists:foldl(fun({I, E}, Acc) -> ok("TR-046", #{series => s1, investor => I, eur_cents => E}, Acc) end,
                    series(), [{i1, 1200000}, {i2, 600000}]),
    ok("TR-047", #{series => s1}, S).

fulfilment_in_kind_test() ->
    S0 = issued(),
    S1 = ok("TR-028", #{delivery_id => d1, producer => p1, consumer => i1, quantity => 2500 * ?K}, S0),
    {ok, S2, _, [{fulfilled, s1, i1, 2}]} = ars_tr:apply("TR-048", #{series => s1, delivery_id => d1}, S1),
    ?assertEqual(58, ars_state:balance({{it, s1}, i1}, S2)),             % 2.5 MWh: 2 units fulfilled, 0.5 MWh carried
    S3 = ok("TR-028", #{delivery_id => d2, producer => p1, consumer => i1, quantity => 500 * ?K}, S2),
    S4 = ok("TR-048", #{series => s1, delivery_id => d2}, S3),
    ?assertEqual(57, ars_state:balance({{it, s1}, i1}, S4)),             % the carry completes the third unit
    %% the same delivery cannot also create CT (E-101)
    ?assertEqual(already_attributed, err("TR-029", #{delivery_id => d2}, S4)),
    %% no more than the holder's remaining claim
    S5 = ok("TR-028", #{delivery_id => d3, producer => p1, consumer => i1, quantity => 60 * ?MWH}, S4),
    ?assertEqual(over_fulfilment, err("TR-048", #{series => s1, delivery_id => d3}, S5)).

formula_price_transfer_test() ->
    S0 = issued(),
    S1 = ok("TR-028", #{delivery_id => d1, producer => p1, consumer => i1, quantity => 3 * ?MWH}, S0),
    S2 = ok("TR-048", #{series => s1, delivery_id => d1}, S1),
    %% 97 of 100 MWh remain: price = 10 × €200 × 97/100 = €1,940 — never a free price
    {ok, S3, _, [{transfer_price_eur_cents, 194000}]} =
        ars_tr:apply("TR-052", #{series => s1, from => i1, to => i2, units => 10}, S2),
    ?assertEqual(47, ars_state:balance({{it, s1}, i1}, S3)),
    ?assertEqual(40, ars_state:balance({{it, s1}, i2}, S3)),
    ?assertMatch([#{class := it_transfer_settlement, eur_cents := 194000} | _], maps:get(external, S3)),
    ?assertEqual(transfer_not_allowed, err("TR-052", #{series => s1, from => i1, to => i3, units => 1}, S3)),
    %% a write-down of a tenth: 4 of 47 and 4 of 40 units
    {ok, S4, _, [{written_down, s1, 8}]} = ars_tr:apply("TR-051", #{series => s1, num => 1, den => 10}, S3),
    ?assertEqual(79, ars_state:supply({it, s1}, S4)).

gate_test() ->
    S = series(),
    ?assertEqual(currency_conversion_prohibited, err("TR-053", #{class => currency_conversion, eur_cents => 100}, S)),
    ?assertEqual(unknown_gate_class, err("TR-053", #{class => something_else}, S)),
    S1 = ok("TR-053", #{class => energy_export, kwh => 500, eur_cents => 7500}, S),
    ?assertMatch([#{class := energy_export}], maps:get(external, S1)),
    ?assertEqual(maps:get(accounts, S), maps:get(accounts, S1)).       % no token moved

f5_loss_to_the_creditor_producer_test() ->
    S0 = reg([#{id => p1, type => producer}, #{id => h1, type => household}], ars_state:new(#{loss_model => 'F5'})),
    S1 = ok("TR-028", #{delivery_id => d1, producer => p1, consumer => h1, quantity => 10 * ?K}, S0),
    S2 = ok("TR-029", #{delivery_id => d1}, S1),
    S3 = ok("TR-036", #{debt_id => {delivery, d1}, to => bad}, S2),
    ?assertEqual(use_tr_038_under_f5, err("TR-037", #{debt_id => {delivery, d1}}, S3)),
    S4 = ok("TR-038", #{debt_id => {delivery, d1}}, S3),
    ?assertEqual(0, ars_state:balance({ct, p1}, S4)),                   % the producer bears the loss it financed
    ?assertEqual(0, ars_state:debt_total(S4)),
    ?assertEqual(0, ars_state:supply(ct, S4)).

f6_guarantee_pool_test() ->
    S0 = reg([#{id => h1, type => household}, #{id => h2, type => household}, #{id => f1, type => firm}],
             ars_state:new(#{loss_model => 'F6'})),
    S1 = lists:foldl(fun({Id, P}, S) -> ok(Id, P, S) end, S0,
                     [{"TR-033", #{member => h1, limit => 10 * ?K}}, {"TR-034", #{member => h1, amount => 6 * ?K}},
                      {"TR-033", #{member => h2, limit => 10 * ?K}}, {"TR-034", #{member => h2, amount => 2 * ?K}},
                      {"TR-K03", #{member => h1, amount => 3 * ?K}}, {"TR-K03", #{member => h2, amount => ?K}},
                      {"TR-033", #{member => f1, limit => 10 * ?K}}, {"TR-034", #{member => f1, amount => 2 * ?K}},
                      {"TR-036", #{debt_id => {credit, f1}, to => bad}}]),
    %% a 2 CT loss drawn from a 4 CT pool: guarantors keep 2 CT, pro rata 3:1
    S2 = ok("TR-037", #{debt_id => {credit, f1}}, S1),
    ?assertEqual(2 * ?K, ars_state:balance({ct, guarantee_pool}, S2)),
    ?assertEqual(over_share, err("TR-K04", #{member => h2, amount => ?K}, S2)),   % h2's share is now 0.5
    S3 = ok("TR-K04", #{member => h1, amount => 1500000}, S2),                    % h1's share is 1.5
    ?assertEqual(500000, ars_state:balance({ct, guarantee_pool}, S3)).

period_report_and_dormancy_test() ->
    S0 = reg([#{id => p1, type => producer}, #{id => h1, type => household}, #{id => h2, type => household}],
             ars_state:new(#{a_loss => {1, 10}})),
    S1 = ok("TR-028", #{delivery_id => d1, producer => p1, consumer => h1, quantity => 10 * ?K}, S0),
    S2 = ok("TR-029", #{delivery_id => d1}, S1),                         % p1 9, loss fund 1
    S3 = ok("TR-007", #{from => p1, to => h2, amount => 4 * ?K}, S2),
    {ok, S4, _, [{period_closed, 0, R}]} = ars_tr:apply("TR-K02", #{}, S3),
    ?assertMatch(#{ct_total := 10000000, ct_available := 9000000, k_milli := 900, tx_value := 4000000,
                   velocity_milli := 444, ct_classes := #{active := 9000000, locked := 1000000, dormant := 0}}, R),
    ?assertEqual(0, maps:get(tx_value, S4)),
    %% three quiet periods later, the balances are dormant — still money, still available
    S5 = lists:foldl(fun(_, S) -> ok("TR-K02", #{}, S) end, S4, [1, 2, 3]),
    {ok, _, _, [{period_closed, 4, R2}]} = ars_tr:apply("TR-K02", #{}, S5),
    ?assertMatch(#{ct_classes := #{dormant := 9000000, active := 0}, ct_available := 9000000, velocity_milli := 0}, R2).
