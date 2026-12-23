%% Parameter sweeps over the simulated economy, run as PQCF tasks with provenance.
%%
%% E-16 (behavioural): money demand × credit depth. For each configuration, households hold a money buffer of B days
%% of their basket and firms have interest-free credit of C days of their wage bill; the run reports whether
%% payments keep flowing. Result of S2/S3 diagnostics (11 Dec 2026): in mutual credit every unit held idle is
%% somebody's debt; delivery debts clear monthly, so firms' credit must cover all idle balances (household buffers,
%% agent wallets, the provider's AT float, the loss fund) — otherwise firms cannot settle and are cut off.
%%
%%   Runs = ars_sweep:e16(["K-0", "K-4", "K-4b"], agent_heavy, [3, 6, 10], [5, 10, 15, 20], 8, local),
%%   ars_sweep:table(Runs),
%%   ars_export:write("results", "e16", Runs).
-module(ars_sweep).
-export([e16/6, grid/5, table/1, min_continuity/1]).

-spec e16([string()], human | agent_heavy, [pos_integer()], [pos_integer()], pos_integer(), local | {nodes, [node()]}) ->
          [map()].
e16(Configs, Profile, BufferDays, CreditDays, Months, Exec) ->
    grid(Configs, Profile, [#{household_buffer_days => B, firm_credit_days => C} || B <- BufferDays, C <- CreditDays],
         Months, Exec).

%% Any list of economy overrides × configurations.
-spec grid([string()], atom(), [map()], pos_integer(), local | {nodes, [node()]}) -> [map()].
grid(Configs, Profile, OverrideSets, Months, Exec) ->
    ok = pq_task:allow(ars_run_task),
    Tasks = [{pq_task, ars_run_task, #{name => N, config => ars_exp_config:grid(N), seed => 1,
                                       economy => #{profile => Profile, overrides => O, months => Months}}}
             || N <- Configs, O <- OverrideSets],
    [#{id => id(N, Profile, O), configuration => N, seed => 1, overrides => O, result => Res, provenance => Prov}
     || {{pq_task, _, #{name := N, economy := #{overrides := O}}}, {Res, Prov}}
            <- lists:zip(Tasks, pq_rexec:map_traced(Tasks, Exec, #{}))].

id(N, P, O) ->
    lists:flatten([N, "/", atom_to_list(P) | [io_lib:format("/~s=~p", [K, V]) || {K, V} <- lists:sort(maps:to_list(O))]]).

%% Lowest monthly continuity after the first (start-up) month.
-spec min_continuity(map()) -> non_neg_integer().
min_continuity(#{result := #{reports := [_ | Rs]}}) ->
    lists:min([C || #{payment_continuity_milli := C} <- Rs, is_integer(C)]).

%% Text table: one block per configuration, rows = household buffer, columns = credit days.
-spec table([map()]) -> ok.
table(Runs) ->
    Configs = lists:usort([C || #{configuration := C} <- Runs]),
    Bs = lists:usort([B || #{overrides := #{household_buffer_days := B}} <- Runs]),
    Cs = lists:usort([C || #{overrides := #{firm_credit_days := C}} <- Runs]),
    lists:foreach(
      fun(K) ->
              io:format("~s — lowest continuity ‰ (rows: household buffer days; columns: firm credit days)~n      ", [K]),
              [io:format("~6b", [C]) || C <- Cs], io:format("~n"),
              lists:foreach(fun(B) ->
                                    io:format("~6b", [B]),
                                    [io:format("~6b", [min_continuity(R)])
                                     || C <- Cs, R = #{configuration := K1, overrides := #{household_buffer_days := B1,
                                                                                           firm_credit_days := C1}} <- Runs,
                                        K1 =:= K, B1 =:= B, C1 =:= C],
                                    io:format("~n")
                            end, Bs)
      end, Configs).
