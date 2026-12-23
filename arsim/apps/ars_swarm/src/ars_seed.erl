%% The draw of a run. The swarm's "random" choices (who works where, which households run agents and adopt the rings,
%% who a crisis reaches, which seller is asked) are stable hashes of the agents' identities, so a configuration always
%% gives the same economy. The seed (parameter `seed', default 0) salts those hashes: another seed is another draw of
%% the same economy, to see whether a result holds beyond one draw. Seed 0 gives the draws of every earlier run.
%% One run per Erlang node at a time (tools/policy_study.sh); ars_swarm:run/4 sets it at the start of each run.
-module(ars_seed).
-export([set/1, h/1, h/2]).

-spec set(non_neg_integer()) -> ok.
set(Seed) when is_integer(Seed), Seed >= 0 ->
    case persistent_term:get(arsim_seed, 0) of
        Seed -> ok;
        _ -> persistent_term:put(arsim_seed, Seed)
    end.

-spec h(term()) -> non_neg_integer().
h(X) -> erlang:phash2(salt(X)).

-spec h(term(), pos_integer()) -> non_neg_integer().
h(X, N) -> erlang:phash2(salt(X), N).

salt(X) ->
    case persistent_term:get(arsim_seed, 0) of
        0 -> X;
        S -> {S, X}
    end.
