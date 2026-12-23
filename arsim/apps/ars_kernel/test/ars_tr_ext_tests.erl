%% Worked scenarios: reserve-backed Consumer Ring (RC-1, RC-2), locked-issuance agents (AT-1), escrow, golden traces.
-module(ars_tr_ext_tests).
-include_lib("eunit/include/eunit.hrl").

-define(K, 1000000).

ok(Id, P, S) ->
    case ars_tr:apply(Id, P, S) of
        {ok, S1, _, _} -> S1;
        Other -> erlang:error({unexpected, Id, P, element(2, Other)})
    end.
err(Id, P, S) -> {error, Code, S} = ars_tr:apply(Id, P, S), Code.
seq(Cmds, S) -> lists:foldl(fun({Id, P}, Acc) -> ok(Id, P, Acc) end, S, Cmds).
reg(Ps, S0) -> lists:foldl(fun(P, S) -> ok("TR-K01", P, S) end, S0, Ps).

reserve_city(Model) ->
    S = reg([#{id => p1, type => producer}, #{id => h1, type => household}, #{id => h2, type => household},
             #{id => a1, type => agent, principal => h1}], ars_state:new(#{money_model => Model})),
    %% a battery lot of 100 kWh net deliverable energy, attested, deposited, allocated to the Consumer Ring
    seq([{"TR-001", #{lot => bat1, class => battery, quantity => 100 * ?K, attestor => att1}},
         {"TR-002", #{lot => bat1}}, {"TR-003", #{lot => bat1}},
         {"TR-039", #{principal => h1, ceiling => 20 * ?K}}], S).

rc1_issuance_cap_and_impairment_test() ->
    S0 = reserve_city(reserve_rc1),
    S1 = ok("TR-005", #{recipient => h1, amount => 60 * ?K}, S0),
    ?assertEqual(over_reserve_cap, err("TR-005", #{recipient => h2, amount => 50 * ?K}, S1)),
    %% CT bridged into AT stays within the same cap
    S2 = ok("TR-040", #{agent => a1, amount => 10 * ?K}, S1),
    ?assertEqual(release_would_breach_cap, err("TR-004", #{lot => bat1}, S2)),
    %% mutual-credit mechanisms do not exist under this money model; RC-1 grants no redemption
    ?assertEqual(not_in_reserve_money_model, err("TR-034", #{member => h1, amount => 1}, S2)),
    ?assertEqual(no_redemption_right_in_rc1, err("TR-012", #{holder => h1, amount => ?K}, S2)),
    %% an environmental loss of 50 kWh: 60 outstanding > 50 allocated → IMPAIRED, issuance stops, payments go on
    {ok, S3, _, [{environmental_loss, bat1, _}]} = ars_tr:apply("TR-017", #{lot => bat1, quantity => 50 * ?K}, S2),
    ?assert(maps:get(impaired, S3)),
    ?assertEqual(ring_impaired, err("TR-005", #{recipient => h2, amount => 1}, S3)),
    S4 = ok("TR-007", #{from => h1, to => h2, amount => 5 * ?K}, S3),
    ?assertEqual(5 * ?K, ars_state:balance({ct, h2}, S4)).

rc2_redemption_at_par_test() ->
    S0 = ok("TR-005", #{recipient => h1, amount => 40 * ?K}, reserve_city(reserve_rc2)),
    {ok, S1, _, [{redeemed, h1, _}]} = ars_tr:apply("TR-012", #{holder => h1, amount => 15 * ?K}, S0),
    ?assertEqual(25 * ?K, ars_state:supply(ct, S1)),
    #{lots := #{bat1 := #{quantity := Q}}} = maps:get(reserve, S1),
    ?assertEqual(85 * ?K, Q),                                            % 15 kWh delivered from the lot
    ?assertEqual(insufficient_reserve, err("TR-012", #{holder => h1, amount => 90 * ?K}, S1)).

at1_locked_issuance_test() ->
    S0 = reg([#{id => p1, type => producer}, #{id => h1, type => household}, #{id => dc, type => provider},
              #{id => a1, type => agent, principal => h1}], ars_state:new(#{agent_model => locked_issuance})),
    S1 = seq([{"TR-039", #{principal => h1, ceiling => 10 * ?K}},
              {"TR-033", #{member => h1, limit => 10 * ?K}}, {"TR-034", #{member => h1, amount => 6 * ?K}}], S0),
    %% the provider serves the agent: 5 AT minted to a locked account, owed by the principal
    {ok, S2, _, [{resource_delivered, Debt}]} = ars_tr:apply("TR-K08", #{provider => dc, agent => a1, amount => 5 * ?K}, S1),
    ?assertEqual(0, ars_state:balance({at, dc}, S2)),                    % not spendable before settlement
    ?assertEqual(5 * ?K, ars_state:supply(at, S2)),
    ?assertEqual(over_principal_ceiling, err("TR-K08", #{provider => dc, agent => a1, amount => 6 * ?K}, S2)),
    %% the principal settles in CT; the locked AT is released to the provider and circulates
    S3 = ok("TR-K09", #{debt_id => Debt}, S2),
    ?assertEqual(5 * ?K, ars_state:balance({at, dc}, S3)),
    ?assertEqual(?K, ars_state:balance({ct, h1}, S3)),
    ?assertEqual(ars_state:debt_total(S3), ars_state:supply(ct, S3) + ars_state:supply(at, S3)).

escrow_test() ->
    S0 = reg([#{id => p1, type => producer}, #{id => h1, type => household}, #{id => h2, type => household}],
             ars_state:new()),
    S1 = seq([{"TR-033", #{member => h1, limit => 10 * ?K}}, {"TR-034", #{member => h1, amount => 8 * ?K}},
              {"TR-K05", #{escrow => e1, ring => ct, payer => h1, payee => h2}},
              {"TR-K06", #{escrow => e1, amount => 3 * ?K}}], S0),
    %% escrowed money is money, but not available (E-086)
    R = ars_metrics:period_report(S1),
    ?assertMatch(#{ct_total := 8000000, ct_available := 5000000, ct_classes := #{escrow := 3000000}}, R),
    S2 = ok("TR-K07", #{escrow => e1}, S1),
    ?assertEqual(3 * ?K, ars_state:balance({ct, h2}, S2)),
    ?assertEqual(undefined, ars_state:account({ct, {escrow, e1}}, S2)),
    S3 = seq([{"TR-K05", #{escrow => e2, ring => ct, payer => h1, payee => h2}},
              {"TR-K06", #{escrow => e2, amount => 2 * ?K}}, {"TR-K10", #{escrow => e2}}], S2),
    ?assertEqual(5 * ?K, ars_state:balance({ct, h1}, S3)).

golden_trace_test() ->
    S0 = reserve_city(reserve_rc2),
    Cmds = [{"TR-005", #{recipient => h1, amount => 30 * ?K}}, {"TR-007", #{from => h1, to => h2, amount => 4 * ?K}},
            {"TR-005", #{recipient => h2, amount => 99 * ?K}},                 % refused: over the cap — also recorded
            {"TR-012", #{holder => h2, amount => 2 * ?K}}, {"TR-K02", #{}}],
    {_, Trace} = ars_trace:run(S0, Cmds),
    ?assertMatch([#{outcome := ok}, #{outcome := ok}, #{outcome := {error, over_reserve_cap}}, #{outcome := ok}, _], Trace),
    File = filename:join(os:getenv("TMPDIR", "/tmp"), "arsim_golden_trace.eterm"),
    ok = ars_trace:write(File, Trace),
    {ok, Read} = ars_trace:read(File),
    ?assertEqual(ok, ars_trace:replay(S0, Read)),
    %% a changed proposal is caught at the entry where it diverges
    Tampered = [E#{proposal := #{holder => h2, amount => 3 * ?K}} || E = #{n := 4} <- Read],
    Bad = [case E of #{n := 4} -> hd(Tampered); _ -> E end || E <- Read],
    ?assertMatch({mismatch, 4, _}, ars_trace:replay(S0, Bad)),
    ok = file:delete(File).

%% Finding F-3: with a target size, the loss fund stops growing at its share of the CT supply.
loss_fund_cap_test() ->
    S0 = reg([#{id => p1, type => producer}, #{id => h1, type => household}],
             ars_state:new(#{a_loss => {1, 10}, loss_fund_cap => {2, 100}})),
    S = lists:foldl(fun(N, Acc) ->
                            seq([{"TR-028", #{delivery_id => N, producer => p1, consumer => h1, quantity => 10 * ?K}},
                                 {"TR-029", #{delivery_id => N}}], Acc)
                    end, S0, lists:seq(1, 20)),
    Supply = ars_state:supply(ct, S),
    ?assertEqual(200 * ?K, Supply),
    ?assertEqual(Supply * 2 div 100, ars_state:balance({ct, loss_fund}, S)),          % 4 CT, not 20 CT
    ?assertEqual(Supply, ars_state:debt_total(S)).

%% Finding F-7: under AT-1 with the period cap, settling does not reopen the principal's room within the period.
at1_period_cap_test() ->
    S0 = reg([#{id => p1, type => producer}, #{id => h1, type => household}, #{id => dc, type => provider},
              #{id => a1, type => agent, principal => h1}],
             ars_state:new(#{agent_model => locked_issuance, at1_period_cap => true})),
    S1 = seq([{"TR-039", #{principal => h1, ceiling => 10 * ?K}},
              {"TR-033", #{member => h1, limit => 30 * ?K}}, {"TR-034", #{member => h1, amount => 30 * ?K}}], S0),
    {ok, S2, _, [{resource_delivered, D1}]} = ars_tr:apply("TR-K08", #{provider => dc, agent => a1, amount => 8 * ?K}, S1),
    S3 = ok("TR-K09", #{debt_id => D1}, S2),                                           % settled: nothing outstanding
    ?assertEqual(over_period_cap, err("TR-K08", #{provider => dc, agent => a1, amount => 5 * ?K}, S3)),
    S4 = ok("TR-K08", #{provider => dc, agent => a1, amount => 2 * ?K}, S3),          % 8 + 2 = the ceiling
    %% a new period opens the room again
    S5 = ok("TR-K02", #{}, S4),
    _ = ok("TR-K08", #{provider => dc, agent => a1, amount => 5 * ?K}, S5).
