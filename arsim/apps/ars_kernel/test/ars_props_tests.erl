%% Property tests over random sequences of transitions (implementation plan v0.1, phase S1):
%%
%%   - no transition ever breaks an invariant (a transition reaching ars_inv with a violation is a kernel bug);
%%   - a refused transition leaves the state exactly as it was (atomicity);
%%   - FI-01 / FI-12: no fee — every posting goes to a party named in the proposal, an issuer counterpart, or (for
%%     delivery issuance only) the loss fund; a transfer credits the payee exactly what the payer pays;
%%   - FI-02 / FI-03 / FI-04: no debt grows except by new delivery issuance or a credit draw; a period tick and a
%%     reclassification change no amount;
%%   - E-101: a delivery is attributed by at most one successful transition.
%%
%% Sequences: ARSIM_PROPER_N (default 400) sequences of up to 80 transitions each.
-module(ars_props_tests).
-export([command/0, city/0, resolve/3, reserve_city/0, reserve_command/0, resolve_reserve/3, at1_city/0, at1_command/0]).
-include_lib("proper/include/proper.hrl").
-include_lib("eunit/include/eunit.hrl").

-define(K, 1000000).
-define(PEOPLE, [h1, h2, f1, dc, p1]).
-define(AGENTS, [a1, a2]).
-define(DELIVERIES, [d1, d2, d3, d4, d5, d6]).

city() ->
    S0 = ars_state:new(#{a_loss => {1, 50}}),
    S1 = lists:foldl(fun(P, S) -> {ok, S2, _, _} = ars_tr:apply("TR-K01", P, S), S2 end, S0,
                     [#{id => p1, type => producer}, #{id => h1, type => household}, #{id => h2, type => household},
                      #{id => f1, type => firm}, #{id => dc, type => provider},
                      #{id => a1, type => agent, principal => h1}, #{id => a2, type => agent, principal => f1},
                      #{id => i1, type => investor, eligible => true}, #{id => i2, type => investor, eligible => true}]),
    lists:foldl(fun({Id, P}, S) -> {ok, S2, _, _} = ars_tr:apply(Id, P, S), S2 end, S1,
                [{"TR-039", #{principal => h1, ceiling => 6 * ?K}}, {"TR-039", #{principal => f1, ceiling => 9 * ?K}}]
                ++ [{"TR-033", #{member => M, limit => 15 * ?K}} || M <- [h1, h2, f1, dc]]
                ++ [{"TR-S01", #{series => s1, owner => p1, unit => ?K, p90 => 200 * ?K, capital_eur => 100000,
                                 capital_ct => 0}}]).

%% Mostly a share of what the payer holds or owes, resolved against the state when the command runs (so that
%% transitions actually succeed and every path is exercised); sometimes an arbitrary amount (so refusals are too).
amount() -> frequency([{4, {frac, range(1, 100)}}, {1, range(1, 20 * ?K)}]).
quantity() -> ?LET(N, range(1, 8), N * ?K).

command() ->
    Ds = oneof(?DELIVERIES), Members = oneof([h1, h2, f1, dc]), AtHolders = oneof(?AGENTS ++ [dc, p1]),
    frequency([
        {4, {"TR-028", ?LET({D, C, Q}, {Ds, Members, quantity()},
                            #{delivery_id => D, producer => p1, consumer => C, quantity => Q})}},
        {3, {"TR-028", ?LET({D, Q}, {Ds, range(1000, ?K)},                     % deliveries to the provider, payable in AT
                            #{delivery_id => D, producer => p1, consumer => dc, quantity => Q})}},
        {2, ?LET({D, Q}, {Ds, range(1000, ?K)},                                % a provider's delivery paid at once in AT
                 {seq, [{"TR-028", #{delivery_id => D, producer => p1, consumer => dc, quantity => Q}},
                        {"TR-032", #{delivery_id => D}}]})},
        {4, {"TR-029", ?LET(D, Ds, #{delivery_id => D})}},
        {2, {"TR-031", ?LET(D, Ds, #{delivery_id => D})}},
        {2, {"TR-032", ?LET(D, Ds, #{delivery_id => D})}},
        {3, {"TR-030", ?LET({C, X}, {Members, amount()}, #{debtor => C, amount => X})}},
        {4, {"TR-007", ?LET({F, T, X}, {oneof(?PEOPLE), oneof(?PEOPLE), amount()}, #{from => F, to => T, amount => X})}},
        {3, {"TR-041", ?LET({F, T, X}, {AtHolders, AtHolders, amount()}, #{from => F, to => T, amount => X})}},
        {2, {"TR-033", ?LET({M, L}, {Members, range(0, 30)}, #{member => M, limit => L * ?K})}},
        {3, {"TR-034", ?LET({M, X}, {Members, amount()}, #{member => M, amount => X})}},
        {2, {"TR-035", ?LET({M, X}, {Members, amount()}, #{member => M, amount => X})}},
        {2, {"TR-036", ?LET({M, To}, {Members, oneof([delinquent, bad])}, #{debt_id => {credit, M}, to => To})}},
        {1, {"TR-036", ?LET({D, To}, {Ds, oneof([delinquent, bad])}, #{debt_id => {delivery, D}, to => To})}},
        {2, {"TR-037", ?LET(M, Members, #{debt_id => {credit, M}})}},
        {3, {"TR-040", ?LET({A, X}, {oneof(?AGENTS), amount()}, #{agent => A, amount => X})}},
        {2, {"TR-042", ?LET({H, X}, {AtHolders, amount()}, #{holder => H, amount => X})}},
        {1, {"TR-K02", #{}}},
        %% Investment Ring and Gate
        {2, {"TR-046", ?LET({I, E}, {oneof([i1, i2]), range(1, 60000)}, #{series => s1, investor => I, eur_cents => E})}},
        {1, {"TR-047", #{series => s1}}},
        {2, ?LET({D, I, Q}, {Ds, oneof([i1, i2]), range(1, 3 * ?K)},
                 {seq, [{"TR-028", #{delivery_id => D, producer => p1, consumer => I, quantity => Q}},
                        {"TR-048", #{series => s1, delivery_id => D}}]})},
        {1, {"TR-052", ?LET({F, T, U}, {oneof([i1, i2]), oneof([i1, i2]), range(1, 20)},
                            #{series => s1, from => F, to => T, units => U})}},
        {1, {"TR-051", ?LET(N, range(1, 3), #{series => s1, num => N, den => 10})}},
        {1, {"TR-053", ?LET(C, oneof([currency_conversion, energy_export, equipment_import, nonsense]),
                            #{class => C, eur_cents => 100})}}
    ]).

%% Parties a transition may post to (FI-01 / FI-12).
allowed(Id, P, S) ->
    Base = [{ct, issuer}, {at, issuer}],
    Named = [V || V <- maps:values(P), is_atom(V)],
    Extra = case Id of
                "TR-029" -> [{ct, loss_fund} | delivery_parties(P, S)];
                "TR-031" -> delivery_parties(P, S);
                "TR-032" -> delivery_parties(P, S);
                "TR-037" -> [{ct, loss_fund}];
                "TR-040" -> principal_of(maps:get(agent, P), S);
                "TR-042" -> principal_of(maps:get(holder, P), S);
                "TR-047" -> [{{it, s1}, I} || I <- [i1, i2]];
                "TR-K06" -> escrow_parties(P, S);
                "TR-K07" -> escrow_parties(P, S);
                "TR-K10" -> escrow_parties(P, S);
                "TR-K08" -> [{at, {locked, maps:get(provider, P), maps:get(seq, S)}}];
                "TR-K09" -> agent_debt_parties(P, S);
                "TR-048" -> [{{it, s1}, C} || {_, C} <- delivery_parties(P, S)];
                "TR-051" -> [{{it, s1}, I} || I <- [i1, i2]];
                _ -> []
            end,
    Base ++ [{{it, s1}, issuer}] ++ Extra ++ [{R, N} || N <- Named, R <- [ct, at, {it, s1}]].

escrow_parties(#{escrow := E}, S) ->
    case maps:find(E, maps:get(escrows, S, #{})) of
        {ok, #{ring := R, payer := Pa, payee := Pe}} -> [{R, {escrow, E}}, {R, Pa}, {R, Pe}];
        error -> []
    end.

agent_debt_parties(#{debt_id := K}, #{debts := Ds}) ->
    case maps:find(K, Ds) of
        {ok, #{debtor := Pr, lock := L, provider := Pv}} -> [{ct, Pr}, L, {at, Pv}];
        _ -> []
    end.

delivery_parties(#{delivery_id := D}, #{deliveries := Ds}) ->
    case maps:find(D, Ds) of
        {ok, #{producer := Pr, consumer := C}} -> [{R, X} || X <- [Pr, C], R <- [ct, at]];
        error -> []
    end.

principal_of(A, S) ->
    case ars_state:participant(A, S) of #{principal := Pr} -> [{ct, Pr}]; _ -> [] end.

step({seq, Cmds}, Acc) -> lists:foldl(fun step/2, Acc, Cmds);
step({Id, P0}, {S, Attributed, Problems}) ->
    P = resolve(Id, P0, S),
    case ars_tr:apply(Id, P, S) of
        {error, {invariant_violated, V}, _} -> {S, Attributed, [{invariant, Id, P, V} | Problems]};
        {error, _, S2} when S2 =/= S -> {S, Attributed, [{not_atomic, Id, P} | Problems]};
        {error, _, _} -> {S, Attributed, Problems};
        {ok, S2, Postings, _} ->
            Allowed = allowed(Id, P, S),
            Fee = [{fee, Id, Acc} || {Acc, _} <- Postings, not lists:member(Acc, Allowed)],
            Transfer = case Id of
                           "TR-052" -> [{transfer_not_exact, Id} || lists:sort([D || {_, D} <- Postings]) =/=
                                                                   lists:sort([-maps:get(units, P), maps:get(units, P)])];
                           T when T =:= "TR-007"; T =:= "TR-041" ->
                               [{transfer_not_exact, Id} || lists:sort([D || {_, D} <- Postings]) =/=
                                                            lists:sort([-maps:get(amount, P), maps:get(amount, P)])];
                           _ -> []
                       end,
            Growth = [{debt_grew, Id, K} || {K, #{amount := A}} <- maps:to_list(maps:get(debts, S2)),
                                            not lists:member(Id, ["TR-029", "TR-034", "TR-K08"]),          % the only debt-creating transitions
                                            A > debt(K, S)],
            Still = [{amount_changed, Id} || lists:member(Id, ["TR-K02", "TR-036"]),
                                             maps:get(accounts, S2) =/= maps:get(accounts, S)
                                             orelse amounts(S2) =/= amounts(S)],
            Att = case lists:member(Id, ["TR-029", "TR-031", "TR-032"]) of
                      true -> [maps:get(delivery_id, P) | Attributed];
                      false when Id =:= "TR-048" -> [maps:get(delivery_id, P) | Attributed];
                      false -> Attributed
                  end,
            Double = [{double_attribution, D} || D <- lists:usort(Att), length([x || X <- Att, X =:= D]) > 1],
            Conversion = [{currency_conversion_accepted} || Id =:= "TR-053", maps:get(class, P) =:= currency_conversion],
            {S2, Att, Fee ++ Transfer ++ Growth ++ Still ++ Double ++ Conversion ++ Problems}
    end.

%% {frac, N}: N % of the relevant holding, at least 1 micro-unit.
resolve(Id, P = #{amount := {frac, N}}, S) ->
    Base = case Id of
               "TR-007" -> ars_state:balance({ct, maps:get(from, P)}, S);
               "TR-041" -> ars_state:balance({at, maps:get(from, P)}, S);
               "TR-030" -> min(ars_state:balance({ct, maps:get(debtor, P)}, S), delivery_debt(maps:get(debtor, P), S));
               "TR-034" -> 10 * ?K;
               "TR-035" -> min(ars_state:balance({ct, maps:get(member, P)}, S), debt({credit, maps:get(member, P)}, S));
               "TR-040" -> case ars_state:participant(maps:get(agent, P), S) of
                               #{principal := Pr} -> ars_state:balance({ct, Pr}, S);
                               _ -> 0
                           end;
               "TR-042" -> ars_state:balance({at, maps:get(holder, P)}, S);
               _ -> 0
           end,
    P#{amount := max(1, Base * N div 100)};
resolve(_, P, _) -> P.

delivery_debt(C, #{debts := Ds}) ->
    lists:sum([A || #{debtor := D, kind := delivery, amount := A} <- maps:values(Ds), D =:= C]).

debt(K, #{debts := Ds}) -> case maps:find(K, Ds) of {ok, #{amount := A}} -> A; error -> 0 end.
amounts(#{debts := Ds}) -> maps:map(fun(_, #{amount := A}) -> A end, Ds).

prop_kernel() ->
    ?FORALL(Cmds, resize(80, list(command())),
            begin
                {Final, _, Problems0} = lists:foldl(fun step/2, {city(), [], []}, Cmds),
                % the kernel checks only touched deliveries per transition; the full check must agree at the end
                Problems = case ars_inv:check(Final) of ok -> Problems0; {error, V} -> [{full_check, V} | Problems0] end,
                ?WHENFAIL(io:format("problems: ~p~n", [lists:reverse(Problems)]), Problems =:= [])
            end).

%% -- Reserve-backed Consumer Ring (RC-1 / RC-2), with escrow -------------------------------------------------------
reserve_city() ->
    S0 = ars_state:new(#{money_model => reserve_rc2}),
    S1 = lists:foldl(fun(P, S) -> {ok, S2, _, _} = ars_tr:apply("TR-K01", P, S), S2 end, S0,
                     [#{id => p1, type => producer}, #{id => h1, type => household}, #{id => h2, type => household},
                      #{id => f1, type => firm}, #{id => a1, type => agent, principal => h1}]),
    lists:foldl(fun({Id, P}, S) -> {ok, S2, _, _} = ars_tr:apply(Id, P, S), S2 end, S1,
                [{"TR-039", #{principal => h1, ceiling => 30 * ?K}}]).

reserve_command() ->
    Lots = oneof([l1, l2, l3, l4]), Hold = oneof([h1, h2, f1, p1]), Es = oneof([e1, e2, e3]),
    frequency([
        {3, {"TR-001", ?LET({L, Q}, {Lots, range(1, 80)}, #{lot => L, class => battery, quantity => Q * ?K, attestor => att})}},
        {3, {"TR-002", ?LET(L, Lots, #{lot => L})}},
        {3, {"TR-003", ?LET(L, Lots, #{lot => L})}},
        {1, {"TR-004", ?LET(L, Lots, #{lot => L})}},
        {4, {"TR-005", ?LET({R, X}, {Hold, range(1, 40)}, #{recipient => R, amount => X * ?K})}},
        {4, {"TR-007", ?LET({F, T, X}, {Hold, Hold, amount()}, #{from => F, to => T, amount => X})}},
        {2, {"TR-009", ?LET({H, X}, {Hold, amount()}, #{holder => H, amount => X})}},
        {2, {"TR-012", ?LET({H, X}, {Hold, amount()}, #{holder => H, amount => X})}},
        {1, {"TR-017", ?LET({L, Q}, {Lots, range(1, 30)}, #{lot => L, quantity => Q * ?K})}},
        {2, {"TR-040", ?LET(X, amount(), #{agent => a1, amount => X})}},
        {1, {"TR-042", ?LET(X, amount(), #{holder => a1, amount => X})}},
        {1, {"TR-034", #{member => h1, amount => ?K}}},                      % must always be refused here
        {2, {"TR-K05", ?LET({E, A, B}, {Es, Hold, Hold}, #{escrow => E, ring => ct, payer => A, payee => B})}},
        {2, {"TR-K06", ?LET({E, X}, {Es, range(1, 5)}, #{escrow => E, amount => X * ?K})}},
        {1, {"TR-K07", ?LET(E, Es, #{escrow => E})}},
        {1, {"TR-K10", ?LET(E, Es, #{escrow => E})}},
        {1, {"TR-K02", #{}}}
    ]).

resolve_reserve(Id, P = #{amount := {frac, N}}, S) ->
    Base = case Id of
               "TR-007" -> ars_state:balance({ct, maps:get(from, P)}, S);
               "TR-009" -> ars_state:balance({ct, maps:get(holder, P)}, S);
               "TR-012" -> ars_state:balance({ct, maps:get(holder, P)}, S);
               "TR-040" -> ars_state:balance({ct, h1}, S);
               "TR-042" -> ars_state:balance({at, a1}, S);
               _ -> 0
           end,
    P#{amount := max(1, Base * N div 100)};
resolve_reserve(_, P, _) -> P.

%% -- Locked-issuance agents (AT-1) --------------------------------------------------------------------------------------------
at1_city() ->
    S0 = ars_state:new(#{agent_model => locked_issuance}),
    S1 = lists:foldl(fun(P, S) -> {ok, S2, _, _} = ars_tr:apply("TR-K01", P, S), S2 end, S0,
                     [#{id => p1, type => producer}, #{id => h1, type => household}, #{id => dc, type => provider},
                      #{id => a1, type => agent, principal => h1}]),
    lists:foldl(fun({Id, P}, S) -> {ok, S2, _, _} = ars_tr:apply(Id, P, S), S2 end, S1,
                [{"TR-039", #{principal => h1, ceiling => 20 * ?K}}, {"TR-033", #{member => h1, limit => 30 * ?K}}]).

at1_command() ->
    frequency([
        {3, {"TR-K08", ?LET(X, range(1, 8), #{provider => dc, agent => a1, amount => X * ?K})}},
        {2, {"TR-K09", ?LET(N, range(0, 40), #{debt_id => {agent_resource, N}})}},
        {2, {"TR-034", ?LET(X, range(1, 8), #{member => h1, amount => X * ?K})}},
        {1, {"TR-035", ?LET(X, range(1, 8), #{member => h1, amount => X * ?K})}},
        {2, {"TR-041", ?LET(X, range(1, 5), #{from => dc, to => p1, amount => X * ?K})}},
        {1, {"TR-042", ?LET(X, range(1, 5), #{holder => dc, amount => X * ?K})}},
        {1, {"TR-040", #{agent => a1, amount => ?K}}},                       % prefunding is not this agent model
        {1, {"TR-K02", #{}}}
    ]).

prop_with(City, Gen, Resolve, Forbidden) ->
    ?FORALL(Cmds, resize(80, list(Gen)),
            begin
                Step = fun(Cmd, Acc) -> step_r(Cmd, Acc, Resolve, Forbidden) end,
                {Final, _, Problems0} = lists:foldl(Step, {City(), [], []}, Cmds),
                % the kernel checks only touched deliveries per transition; the full check must agree at the end
                Problems = case ars_inv:check(Final) of ok -> Problems0; {error, V} -> [{full_check, V} | Problems0] end,
                ?WHENFAIL(io:format("problems: ~p~n", [lists:reverse(Problems)]), Problems =:= [])
            end).

step_r({seq, Cmds}, Acc, R, F) -> lists:foldl(fun(C, A) -> step_r(C, A, R, F) end, Acc, Cmds);
step_r({Id, P0}, Acc = {S, _, _}, R, Forbidden) ->
    P = R(Id, P0, S),
    {S2, Att, Problems} = step({Id, P}, Acc),
    %% a transition that this configuration does not have must never succeed
    Extra = [{forbidden_transition_succeeded, Id} || lists:member(Id, Forbidden), S2 =/= S],
    {S2, Att, Extra ++ Problems}.

reserve_properties_test_() ->
    {timeout, 600, fun() -> ?assert(proper:quickcheck(prop_with(fun reserve_city/0, reserve_command(), fun resolve_reserve/3, ["TR-034", "TR-029", "TR-033"]),
                                                      [{numtests, numtests()}, {to_file, user}])) end}.

at1_properties_test_() ->
    {timeout, 600, fun() -> ?assert(proper:quickcheck(prop_with(fun at1_city/0, at1_command(), fun(_, P, _) -> P end, ["TR-040"]),
                                                      [{numtests, numtests()}, {to_file, user}])) end}.

numtests() ->
    case os:getenv("ARSIM_PROPER_N") of false -> 400; N -> list_to_integer(N) end.

kernel_properties_test_() ->
    {timeout, 600, fun() -> ?assert(proper:quickcheck(prop_kernel(), [{numtests, numtests()}, {to_file, user}])) end}.
