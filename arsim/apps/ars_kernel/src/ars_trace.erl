%% Golden traces (implementation plan v0.1 §7): a sequence of transitions with, for each, its outcome, postings and a
%% digest of the resulting state. The Ledger and the contracts must replay a trace with identical outcomes, postings
%% and state digests (conformance testing); replay/2 does the same against this kernel.
%%
%%   {S, Trace} = ars_trace:run(S0, [{"TR-028", #{...}}, ...]),
%%   ok = ars_trace:write("trace.eterm", Trace),
%%   ok = ars_trace:replay(S0, element(2, {ok, ars_trace:read("trace.eterm")}))
-module(ars_trace).
-export([run/2, replay/2, digest/1, write/2, read/1]).

-type entry() :: #{n := pos_integer(), id := string(), proposal := map(), outcome := ok | {error, term()},
                   postings := [ars_ledger:posting()], digest := binary()}.
-export_type([entry/0]).

-spec run(ars_state:state(), [{string(), map()}]) -> {ars_state:state(), [entry()]}.
run(S0, Cmds) ->
    {S, Rev, _} = lists:foldl(fun({Id, P}, {S, Acc, N}) ->
                                      {S1, Outcome, Postings} = step(Id, P, S),
                                      E = #{n => N, id => Id, proposal => P, outcome => Outcome, postings => Postings,
                                            digest => digest(S1)},
                                      {S1, [E | Acc], N + 1}
                              end, {S0, [], 1}, Cmds),
    {S, lists:reverse(Rev)}.

%% ok, or the first entry whose outcome, postings or digest differs.
-spec replay(ars_state:state(), [entry()]) -> ok | {mismatch, pos_integer(), map()}.
replay(_, []) -> ok;
replay(S, [#{n := N, id := Id, proposal := P, outcome := O, postings := Ps, digest := D} | Rest]) ->
    {S1, O1, Ps1} = step(Id, P, S),
    case {O1 =:= O, Ps1 =:= Ps, digest(S1) =:= D} of
        {true, true, true} -> replay(S1, Rest);
        {Oo, Po, Do} -> {mismatch, N, #{outcome => Oo, postings => Po, digest => Do}}
    end.

step(Id, P, S) ->
    case ars_tr:apply(Id, P, S) of
        {ok, S1, Postings, _} -> {S1, ok, Postings};
        {error, Code, S} -> {S, {error, Code}, []}
    end.

%% SHA-256 of the economically meaningful state, in a deterministic encoding.
-spec digest(ars_state:state()) -> binary().
digest(S) ->
    Keys = [accounts, debts, credit, deliveries, series, subscriptions, reserve, escrows, guarantees, bridged, period],
    Canon = [{K, canon(maps:get(K, S, undefined))} || K <- Keys],
    binary:encode_hex(crypto:hash(sha256, term_to_binary(Canon, [deterministic])), lowercase).

canon(M) when is_map(M) -> lists:sort([{K, canon(V)} || {K, V} <- maps:to_list(M)]);
canon(L) when is_list(L) -> [canon(X) || X <- L];
canon(X) -> X.

-spec write(file:filename(), [entry()]) -> ok.
write(File, Trace) ->
    file:write_file(File, [io_lib:format("~0p.~n", [E]) || E <- Trace]).

-spec read(file:filename()) -> {ok, [entry()]} | {error, term()}.
read(File) -> file:consult(File).
