-module(replay_run).
-export([one/1]).
%% one([Name, Config, Profile, Crisis, Settlement, Households, Months, Mode, CrisisStart, CrisisMonths])
one([Name, Cfg, Prof, Cr, Settle, Hh, Months, Mode, Cs, Cm]) ->
    logger:set_primary_config(level, error),
    N = list_to_integer(Hh),
    E = maps:merge(ars_econ:profile(list_to_atom(Prof)),
                   #{population => N, region_mean => max(30, N div 2), hh_per_firm => case N < 500 of true -> 10; false -> 20 end,
                     crisis => list_to_atom(Cr), crisis_start_month => list_to_integer(Cs), crisis_months => list_to_integer(Cm),
                     agent_settlement => list_to_atom(Settle), replay => list_to_atom(Mode)}),
    {_, Rs, Rp} = ars_swarm:run_replay(ars_exp_config:grid(Cfg), E, list_to_integer(Months)),
    %% Where the replay goes: REPLAY_DIR (default ./viz/replays); the commit is the repository this runs in.
    Dir = case os:getenv("REPLAY_DIR") of false -> "viz/replays"; D -> D end,
    ok = filelib:ensure_dir(filename:join(Dir, "x")),
    Commit = string:trim(os:cmd("git rev-parse --short HEAD")),
    ok = ars_swarm_replay:write(filename:join(Dir, Name ++ ".json"),
                                #{name => list_to_binary(Name), configuration => list_to_binary(Cfg), profile => list_to_binary(Prof),
                                  commit => list_to_binary(Commit)}, Rs, Rp),
    halt().
