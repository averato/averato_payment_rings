%% One simulation run as a PQCF task (pq_task behaviour, PQCF decision record P1): {pq_task, ars_run_task, Args}.
%% The result is a pure function of the arguments, so it is the same on any node and however runs are spread.
%%
%% Without `economy': the S0 run — validates the configuration and returns a reproducible digest from its seeded
%% random stream (determinism and provenance end to end).
%% With `economy => #{profile, overrides, months}': the simulated economy (ars_econ, decision level D0) on the
%% accounting kernel; returns the monthly reports and the final state digest (ars_trace:digest/1). D0 rules are
%% deterministic, so the seed does not change the result yet; stochastic behaviour (D1) will draw from it.
%%
%% Random stream: the standard exsss generator seeded from the run's seed, until PQCF's public seeded-stream API
%% exists (implementation plan v0.1 §3.5) — then this module switches to it.
-module(ars_run_task).
-behaviour(pq_task).
-export([run/2, resources/1, describe/1]).

-type args() :: #{name := string(), config := ars_exp_config:config(), seed := non_neg_integer(),
                  economy => #{profile => human | agent_heavy, overrides => map(), months => pos_integer()}}.
-export_type([args/0]).

-spec run(args(), #{home := node()}) -> map().
run(#{config := Config0, seed := Seed, economy := Econ}, _Ctx) ->
    {ok, Config} = ars_exp_config:validate(Config0#{seed => Seed}),
    %% overrides may name the engine: econ (the exact small city, default) or scale (weighted cohorts, ars_scale)
    {Engine, Overrides} = maps:take(engine, maps:merge(#{engine => econ}, maps:get(overrides, Econ, #{}))),
    E = case Engine of
            econ -> maps:merge(ars_econ:profile(maps:get(profile, Econ, human)), Overrides);
            scale -> maps:merge(maps:merge(ars_scale:defaults(), ars_econ:profile(maps:get(profile, Econ, human))), Overrides)
        end,
    {S, Reports} = case Engine of
                       econ -> ars_econ:run(Config, E, maps:get(months, Econ, 12));
                       scale -> ars_scale:run(Config, E, maps:get(months, Econ, 12))
                   end,
    #{config_sha256 => hex(crypto:hash(sha256, term_to_binary({Config, E}, [deterministic]))),
      seed => Seed, phase => s3_d0, engine => Engine, profile => maps:get(profile, Econ, human), economy => E,
      reports => Reports, final_state => ars_trace:digest(S)};
run(#{config := Config0, seed := Seed}, _Ctx) ->
    {ok, Config} = ars_exp_config:validate(Config0#{seed => Seed}),
    S0 = rand:seed_s(exsss, {Seed band 16#FFFFFFFF, Seed bsr 32, 16#A5E7}),
    {Draws, _} = lists:mapfoldl(fun(_, S) -> rand:uniform_s(1 bsl 32, S) end, S0, lists:seq(1, 16)),
    #{config_sha256 => hex(crypto:hash(sha256, term_to_binary(Config, [deterministic]))),
      seed => Seed,
      digest => hex(crypto:hash(sha256, term_to_binary({Config, Draws}, [deterministic]))),
      phase => s0}.

-spec resources(args()) -> map().
resources(#{economy := #{overrides := #{engine := scale}}}) -> #{cpu => 1, gpu => 0, memory_mb => 4096};
resources(#{economy := _}) -> #{cpu => 1, gpu => 0, memory_mb => 512};
resources(_) -> #{cpu => 1, gpu => 0, memory_mb => 64}.

-spec describe(args()) -> map().
describe(#{name := Name, seed := Seed}) -> #{simulator => arsim, configuration => Name, seed => Seed}.

hex(Bin) -> << <<(hexd(N))>> || <<N:4>> <= Bin >>.
hexd(N) when N < 10 -> $0 + N;
hexd(N) -> $a + N - 10.
