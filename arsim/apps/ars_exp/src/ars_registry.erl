%% The specification's machine-readable registries (model v0.2.0 Appendix A, C): state variables, parameters,
%% transitions and experiments, read from the repository's specification/ folder.
%%
%%   ars_registry:load(transitions)          -> [#{<<"transition_id">> => <<"TR-001">>, ...}, ...]
%%   ars_registry:load(parameters, Dir)
%%
%% The folder is ARSIM_SPEC_DIR if set, else ../specification relative to the arsim directory.
-module(ars_registry).
-export([load/1, load/2, spec_dir/0, file/1]).

-type name() :: state_variables | parameters | transitions | experiments.
-export_type([name/0]).

-spec file(name()) -> string().
file(state_variables) -> "averato_state_variable_registry_v0.2.0.csv";
file(parameters) -> "averato_parameter_registry_v0.2.0.csv";
file(transitions) -> "averato_transition_catalogue_v0.2.0.csv";
file(experiments) -> "averato_experiment_registry_v0.2.0.csv".

-spec spec_dir() -> string().
spec_dir() ->
    case os:getenv("ARSIM_SPEC_DIR") of
        false -> filename:join([arsim_root(), "..", "specification"]);
        Dir -> Dir
    end.

-spec load(name()) -> [map()].
load(Name) -> load(Name, spec_dir()).

-spec load(name(), string()) -> [map()].
load(Name, Dir) ->
    {ok, Bin} = file:read_file(filename:join(Dir, file(Name))),
    ars_csv:maps(Bin).

%% arsim's root: the directory holding rebar.config, found upward from this module's beam (works from _build).
arsim_root() ->
    find_root(filename:dirname(code:which(?MODULE))).

find_root("/") -> erlang:error(arsim_root_not_found);
find_root(Dir) ->
    case filelib:is_file(filename:join(Dir, "rebar.config")) andalso filelib:is_dir(filename:join(Dir, "apps")) of
        true -> Dir;
        false -> find_root(filename:dirname(Dir))
    end.
