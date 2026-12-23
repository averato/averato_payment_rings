%% Experiments: named configurations × seeds, run as PQCF tasks (pq_rexec), each result with its provenance record
%% (PQCF P1: task SHA-256, module and code checksum, node, PQCF version, times).
%%
%%   ars_exp:run(["K-1", "K-4"], [1, 2, 3], local, #{})
%%   ars_exp:run([{"custom", #{loss_model => 'F5'}}], [7], {nodes, [Node1, Node2]}, #{})
%%   ars_exp:run(["K-0", "K-4", "K-4b"], [1], local, #{economy => #{profile => agent_heavy, months => 12}})
%%
%% Opts: economy (optional) — run the simulated economy (ars_econ) with a profile, overrides and a horizon; every
%% other key goes to pq_rexec.
-module(ars_exp).
-export([run/4, tasks/2, tasks/3]).

-type spec() :: string() | {string(), map()}.

-spec tasks([spec()], [non_neg_integer()]) -> [pq_task:task()].
tasks(Specs, Seeds) -> tasks(Specs, Seeds, undefined).

-spec tasks([spec()], [non_neg_integer()], map() | undefined) -> [pq_task:task()].
tasks(Specs, Seeds, Economy) ->
    [{pq_task, ars_run_task, maps:merge(#{name => Name, config => config(Spec), seed => Seed},
                                        case Economy of undefined -> #{}; _ -> #{economy => Economy} end)}
     || Spec <- Specs, Name <- [name(Spec)], Seed <- Seeds].

-spec run([spec()], [non_neg_integer()], local | {nodes, [node()]}, map()) -> [map()].
run(Specs, Seeds, Exec, Opts) ->
    ok = pq_task:allow(ars_run_task),
    Tasks = tasks(Specs, Seeds, maps:get(economy, Opts, undefined)),
    [#{configuration => Name, seed => Seed, result => Result, provenance => Prov}
     || {{pq_task, ars_run_task, #{name := Name, seed := Seed}}, {Result, Prov}}
            <- lists:zip(Tasks, pq_rexec:map_traced(Tasks, Exec, maps:remove(economy, Opts)))].

name({Name, _}) -> Name;
name(Name) -> Name.

config({_, Overrides}) ->
    case ars_exp_config:validate(Overrides) of
        {ok, C} -> C;
        {error, E} -> erlang:error({invalid_configuration, E})
    end;
config(GridName) -> ars_exp_config:grid(GridName).
