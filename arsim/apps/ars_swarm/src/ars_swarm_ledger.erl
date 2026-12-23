%% The Ledger of an eSE run: the arsim kernel behind eSE's clock (an on_step hook, run in the clock's process after the
%% barrier, while simulated time waits). It applies the day's proposals in key order {Phase, Who, Seq} — the same
%% outcome however the partitions ran — runs the full invariant check, closes the month (write-offs, bill settlement
%% as a standing order, credit repayment, the period report), and publishes the view participants read next day.
%%
%% eSE logs a failing hook and goes on; so the Ledger keeps its own status, and once failed it applies nothing more
%% and ars_swarm stops the run.
%%
%% Crises: participants report their condition in phase 0 (a producer's capacity, a firm's share of demand, the
%% provider being down). A producer short of generation is rationed: households (essential) first, then firms and the
%% data centres pro rata; each firm's supply ratio (electricity got / needed) is published, and its customers can buy
%% only that share. Governance actions (cutting credit limits) come from scheduled clock events (govern/1) and apply at
%% the start of the next settlement.
%%
%% Replay (ctx replay => true): every day the Ledger records the money that moved between groups of participants
%% (households, firms and agents of each region, producers, the national firm, the data centre, issuance and burning,
%% the loss fund, locked AT, the rogue provider), taken from the postings of the transitions it applied, plus each
%% group's stocks (CT, AT, debts, members blocked), the day's payments requested and paid, and the crisis conditions.
%% ars_swarm writes it as arsim.replay/1 for the process view. With replay => individual it also records every
%% payment between individual participants, with a time of day for display: the Ledger settles day by day, and
%% each payment gets the time its kind has in a real day (wages 09:00, purchases 08:00–20:00, agents' compute and
%% electricity metering around the clock, owners' income 18:00, conversions 06:00, top-ups 07:00, bills 23:00 on
%% the last day of the month). The order within the day stays the Ledger's.
-module(ars_swarm_ledger).
-behaviour(gen_server).

-export([start_link/1, settle/1, status/0, reports/0, final_state/0, stop/0, govern/1, fail/1, replay/0, admit/2]).
-export([init/1, handle_call/3, handle_cast/2]).

-define(PROPS, ars_swarm_props).
-define(VIEW, ars_swarm_view).
-define(DAY_NS, 86400000000000).

start_link(Args) -> gen_server:start_link({local, ?MODULE}, ?MODULE, Args, []).
settle(SimNs) -> gen_server:call(?MODULE, {settle, SimNs div ?DAY_NS}, infinity).
status() -> gen_server:call(?MODULE, status).
reports() -> gen_server:call(?MODULE, reports).
final_state() -> gen_server:call(?MODULE, state).
stop() -> gen_server:stop(?MODULE).
govern(Action) -> gen_server:call(?MODULE, {govern, Action}).
fail(Why) -> gen_server:call(?MODULE, {fail, Why}).
replay() -> gen_server:call(?MODULE, replay, infinity).

%% Args: #{state, ctx} from ars_swarm:build/2.
init(#{state := S, ctx := Ctx}) ->
    ?PROPS = ets:new(?PROPS, [named_table, public, ordered_set, {write_concurrency, true}]),
    ?VIEW = ets:new(?VIEW, [named_table, protected, set, {read_concurrency, true}]),
    publish(S, Ctx, #{}),
    put(arsim_eur, maps:get(eur_start, Ctx, #{})),
    put(arsim_energy_prio, sets:from_list(maps:get(energy_priority_firms, Ctx, []), [{version, 2}])),
    put(arsim_replay, maps:get(replay, Ctx, false) =/= false),
    %% replay of today's economy (replay_economy => euro): its domestic money is shown as bank money (ring eur)
    put(arsim_euro, maps:get(replay_economy, Ctx, rings) =:= euro),
    put(arsim_detail, maps:get(replay, Ctx, false) =:= individual),
    put(arsim_pay, []),
    put(arsim_flows, #{}),
    {ok, #{s => S, ctx => Ctx, acc => #{}, tx => 0, reports => [], status => ok, pending => [], ms => 0, days => []}}.

handle_call({settle, _}, _From, St = #{status := {failed, _}}) ->
    ets:delete_all_objects(?PROPS),
    {reply, ok, St};
handle_call({settle, Day}, _From, St = #{s := Sg, ctx := Ctx, acc := A0, tx := T0, reports := Rs, pending := Pend}) ->
    W0 = erlang:monotonic_time(millisecond),
    Props = ets:tab2list(?PROPS),
    true = ets:delete_all_objects(?PROPS),
    try
        S0 = lists:foldl(fun govern_apply/2, Sg, Pend),
        {Reports, Energy, Rest} = split(Props),
        Info = lists:foldl(fun info/2, #{capacity => #{}, demand => #{}, down => false, external => []}, Reports),
        {Alloc, Supply0} = ration(Energy, Info, maps:get(energy_reserve_days, Ctx, 0)),
        %% C-A: each firm's imported inputs paid in euros at the Gate; what it cannot pay for, it cannot produce
        {S0x, A0x, ImportRatio} = external(Day, maps:get(external, Info), S0, A0),
        Supply = maps:fold(fun(F, R, M) -> maps:put(F, maps:get(F, M, 1000) * R div 1000, M) end, Supply0, ImportRatio),
        {S1a, A1a, T1a} = lists:foldl(fun({Key, Op}, Acc) -> put(arsim_at, Key), op(Day, energy(Op, Alloc), Acc, Ctx) end, {S0x, A0x, T0}, Energy),
        {Admitted, Limited} = admit(Rest, Ctx),
        A1b = maps:update_with(rate_limited, fun(X) -> X + Limited end, Limited, A1a),
        {S1, A1, T1} = lists:foldl(fun({Key, Op}, Acc) -> put(arsim_at, Key), op(Day, outage(Op, Info), Acc, Ctx) end, {S1a, A1b, T1a}, Admitted),
        put(arsim_at, month_end),
        ok = check(S1, {day, Day}),
        St1 = case Day rem maps:get(days, Ctx) of
                  0 ->
                      {S2, A2, T2} = month_end(S1, A1, T1, Ctx),
                      ok = check(S2, {month_end, Day}),
                      {ok, S3, _, [{period_closed, _, Report}]} = ars_tr:apply("TR-K02", #{}, S2),
                      Ms = max(maps:get(ms, St), erlang:monotonic_time(millisecond) - W0),
                      put(arsim_sales_prev, get_or(arsim_sales, #{})), put(arsim_sales, #{}),
                      St#{s := S3, acc := #{}, tx := 0, ms := 0, last_acc => A2,
                          reports := [maps:merge(Report, (outcomes(A2, T2, S3, Ctx))#{max_settle_ms => Ms}) | Rs]};
                  _ -> St#{s := S1, acc := A1, tx := T1, ms := max(maps:get(ms, St), erlang:monotonic_time(millisecond) - W0)}
              end,
        publish(maps:get(s, St1), Ctx, #{supply => Supply, demand => maps:get(demand, Info)}),
        St2 = case get(arsim_replay) of
                  true ->
                      %% the day's payments: the month's accumulator after the day (after month end on the last day)
                      AfterDay = case Day rem maps:get(days, Ctx) of 0 -> maps:get(last_acc, St1); _ -> A1 end,
                      St1#{days := [day_record(Day, maps:get(s, St1), day_paid(A0, AfterDay), Info, Pend) | maps:get(days, St1)]};
                  _ -> St1
              end,
        put(arsim_flows, #{}),
        put(arsim_pay, []),
        put(arsim_events, []),
        {reply, ok, St2#{pending := []}}
    catch C:E:Stack ->
        logger:error("[ars_swarm_ledger] day ~b failed: ~0p:~0p ~0p", [Day, C, E, hd(Stack)]),
        {reply, ok, St#{status := {failed, {Day, E}}}}
    end;
handle_call({fail, Why}, _From, St) -> {reply, ok, St#{status := {failed, Why}}};
handle_call({govern, A}, _From, St = #{pending := P}) -> {reply, ok, St#{pending := P ++ [A]}};
handle_call(status, _From, St = #{status := X}) -> {reply, X, St};
handle_call(reports, _From, St = #{reports := Rs}) -> {reply, lists:reverse(Rs), St};
handle_call(state, _From, St = #{s := S}) -> {reply, S, St};
handle_call(replay, _From, St = #{days := Ds}) -> {reply, lists:reverse(Ds), St}.

handle_cast(_, St) -> {noreply, St}.

check(S, When) ->
    case ars_inv:check(S) of
        ok -> ok;
        {error, V} -> erlang:error({invariant_violated, When, V})
    end.

apply_tr(Id, P, S) ->
    case ars_tr:apply(Id, P, S) of
        {ok, S1, Postings, Events} -> put(arsim_tr, Id), record(Postings), event(Id, P, Events), {ok, S1};
        {error, {invariant_violated, V}, _} -> erlang:error({invariant_violated, Id, P, V});
        {error, Code, _} -> {error, Code}
    end.

count(Kind, Group, Req, Paid, A) ->
    lists:foldl(fun(K, Acc) -> maps:update_with(K, fun({R0, P0}) -> {R0 + Req, P0 + Paid} end, {Req, Paid}, Acc) end,
                A, [Kind, {Kind, Group}]).

%% -- Crises ------------------------------------------------------------------------------------------------------------
split(Props) ->
    {[Op || {{0, _, _}, Op} <- Props], [P || P = {{1, _, _}, _} <- Props], [P || P = {{Ph, _, _}, _} <- Props, Ph > 1]}.

info({capacity, P, Pct}, I = #{capacity := C}) -> I#{capacity := C#{P => Pct}};
info({demand_share, F, Ds}, I = #{demand := D}) -> I#{demand := D#{F => Ds}};
info({down, _}, I) -> I#{down := true};
info({external_day, F, Need, Earn, Limit, Share}, I = #{external := X}) -> I#{external := [{F, Need, Earn, Limit, Share} | X]};
info({firm_state, F, P, A, T}, I) -> put(arsim_firms, (get_or(arsim_firms, #{}))#{F => {P, A, T}}), I.

%% -- External economy (crisis C-A) -------------------------------------------------------------------------------------
%% Every firm with imported inputs has a euro account at the Gate (outside the token rings; nothing converts): it
%% earns euros by exporting, pays its imported inputs in euros, and may draw on an external euro credit line. The
%% conditions (import prices, export demand, external credit) are set by governance events of the crisis. Each euro
%% flow is recorded at the Gate (TR-053). Returns each firm's import ratio (‰): the share of today's inputs it got.
external(_, [], S, A) -> {S, A, #{}};
external(_Day, Firms, S0, A0) ->
    X = maps:merge(#{gate_closed => false},
                   get_or(arsim_external, #{import_price_pct => 100, export_index_pct => 100, credit_frozen => false})),
    lists:foldl(
      fun({F, Need0, _, _, Share}, {S, A, R}) when map_get(gate_closed, X) =:= true ->
              %% banks closed (crisis bank_closure): no euro moves at the Gate; euros held there are frozen
              {S, count(imports, external, Need0, 0, A), R#{F => case Need0 of 0 -> 1000; _ -> 1000 - Share * 10 end}};
         ({F, Need0, Earn0, Limit, Share}, {S, A, R}) ->
              Need = Need0 * maps:get(import_price_pct, X) div 100,
              %% export earnings follow export volumes and export prices (historical runs set both)
              Earn = Earn0 * maps:get(export_index_pct, X) div 100 * maps:get(export_price_pct, X, 100) div 100,
              {Bal0, Drawn0} = maps:get(F, get_or(arsim_eur, #{}), {0, 0}),
              S1 = gate(S, goods_export, F, Earn),
              Bal1 = Bal0 + Earn,
              %% short of euros: draw external credit, unless it is frozen
              %% credit_limit_pct (historical runs): the share of the external credit line still available
              Avail = Limit * maps:get(credit_limit_pct, X, 100) div 100,
              Draw = case maps:get(credit_frozen, X) of
                         true -> 0;
                         false -> max(0, min(Need - Bal1, Avail - Drawn0))
                     end,
              S2 = gate(S1, external_credit_draw, F, Draw),
              Pay = min(Need, Bal1 + Draw),
              S3 = gate(S2, goods_import, F, Pay),
              Bal2 = Bal1 + Draw - Pay,
              %% repay external credit from euros above ten days of imports
              Repay = case maps:get(credit_frozen, X) of
                          true -> 0;
                          false -> max(0, min(Drawn0 + Draw, Bal2 - 10 * Need0))
                      end,
              S4 = gate(S3, external_credit_repayment, F, Repay),
              put(arsim_eur, (get_or(arsim_eur, #{}))#{F => {Bal2 - Repay, Drawn0 + Draw - Repay}}),
              {S4, count(imports, external, Need, Pay, A),
               %% only the imported part of production depends on imports: output = internal part + imported part × coverage
               R#{F => case Need of 0 -> 1000; _ -> 1000 - Share * (1000 - Pay * 1000 div Need) div 100 end}}
      end, {S0, A0, #{}}, lists:sort(Firms)).

gate(S, _, _, 0) -> S;
gate(S, Class, F, EurCents) ->
    {ok, S1} = apply_tr("TR-053", #{class => Class, firm => F, eur_cents => EurCents}, S),
    %% the replay: euros crossing the border, between the firm's group and the Gate (millionths of a euro, as CT)
    case get(arsim_replay) of
        true -> {Fr, To} = case Class of
                               goods_import -> {group_of(F), gate};
                               external_credit_repayment -> {group_of(F), gate};
                               _ -> {gate, group_of(F)}
                           end,
                X = EurCents * 10000,
                put(arsim_flows, maps:update_with({Fr, To, eur}, fun(V) -> V + X end, X, get(arsim_flows)));
        _ -> ok
    end,
    S1.

%% Governance of the external conditions (crisis C-A): {external, Conditions} or {external, normal}.
external_conditions(normal) -> put(arsim_external, #{import_price_pct => 100, export_index_pct => 100, credit_frozen => false,
                                                     gate_closed => false});
external_conditions(C) -> put(arsim_external, maps:merge(get_or(arsim_external, #{import_price_pct => 100, export_index_pct => 100,
                                                                                    credit_frozen => false}), C)).

%% Each producer's deliveries within its capacity: households first, the rest pro rata. Returns the quantity each
%% {Producer, Consumer} gets and each consumer's supply ratio (‰).
%% Crisis electricity reserve (energy_reserve_days > 0): each producer keeps a reserve of that many days of its normal
%% daily demand, full at the start. When generation falls short it fills the gap (households first, then firms, as the
%% rationing); otherwise it recharges by up to 5 % of a day's demand per day. Drawn energy and levels are reported.
ration(Energy, Info, 0) -> ration(Energy, Info);
ration(Energy, Info = #{capacity := Cap}, Days) ->
    Totals = lists:foldl(fun({_, {energy, P, _, Q, _, _}}, M) -> maps:update_with(P, fun(X) -> X + Q end, Q, M);
                            (_, M) -> M end, #{}, Energy),
    Reserves0 = get_or(arsim_reserve, #{}),
    {Extra, Reserves} = maps:fold(
        fun(P, Total, {E, R}) ->
                {Stock0, Size} = maps:get(P, R, {Days * Total, Days * Total}),
                Short = Total - Total * maps:get(P, Cap, 100) div 100,
                case Short > 0 of
                    true -> Draw = min(Stock0, Short),
                            put(arsim_reserve_drawn, get_or(arsim_reserve_drawn, 0) + Draw),
                            {E#{P => Draw}, R#{P => {Stock0 - Draw, Size}}};
                    false -> {E, R#{P => {min(Size, Stock0 + Total * 5 div 100), Size}}}
                end
        end, {#{}, Reserves0}, Totals),
    put(arsim_reserve, Reserves),
    %% the reserve's energy raises each producer's capacity for the day, as a share of its demand (‰ precision)
    Cap1 = maps:map(fun(P, Pct) ->
                            Total = maps:get(P, Totals, 0),
                            case Total of 0 -> Pct; _ -> min(100, (Total * Pct div 100 + maps:get(P, Extra, 0)) * 100 div Total) end
                    end, Cap),
    ration(Energy, Info#{capacity := Cap1}).

ration(Energy, #{capacity := Cap}) ->
    Ops = [{P, C, Q, Ess} || {_, {energy, P, C, Q, _, Ess}} <- Energy],
    %% three tiers: households (essential), then the priority sectors' firms (energy_priority), then the others
    Prio = get_or(arsim_energy_prio, sets:new([{version, 2}])),
    Tier = fun(_, true) -> 1; (C, false) -> case sets:is_element(C, Prio) of true -> 2; false -> 3 end end,
    Alloc = maps:from_list(lists:append(
              [begin
                   Mine = [O || O = {P1, _, _, _} <- Ops, P1 =:= P],
                   Pct = maps:get(P, Cap, 100),
                   Total = lists:sum([Q || {_, _, Q, _} <- Mine]),
                   Limit = Total * Pct div 100,
                   Want = fun(T) -> lists:sum([Q || {_, C, Q, Ess} <- Mine, Tier(C, Ess) =:= T]) end,
                   {Got, _} = lists:mapfoldl(fun(T, Left) -> G = min(Left, Want(T)), {{T, G}, Left - G} end, Limit, [1, 2, 3]),
                   [{{P, C, Ess}, Q * proplists:get_value(Tier(C, Ess), Got) div max(1, Want(Tier(C, Ess)))}
                    || {_, C, Q, Ess} <- Mine]
               end || P <- lists:usort([P || {P, _, _, _} <- Ops])])),
    Supply = lists:foldl(fun({P, C, Q, Ess}, M) ->
                                 Got = maps:get({P, C, Ess}, Alloc),
                                 maps:update_with(C, fun({R, G}) -> {R + Q, G + Got} end, {Q, Got}, M)
                         end, #{}, Ops),
    {Alloc, maps:map(fun(_, {R, G}) -> G * 1000 div max(1, R) end, Supply)}.

energy({energy, P, C, Q, R, Ess}, Alloc) -> {energy, P, C, Q, maps:get({P, C, Ess}, Alloc), R, Ess};
energy(Op, _) -> Op.

%% Finding F-8: free rate limits on agent payments, enforced before the Ledger applies anything (ctx agent_min_payment,
%% agent_daily_limit): below the minimum amount, or beyond the agent's count for the day, a payment is refused at once.
admit(Ops, Ctx) ->
    Min = maps:get(agent_min_payment, Ctx, 0),
    Limit = maps:get(agent_daily_limit, Ctx, infinity),
    {Rev, _, L} = lists:foldl(
                    fun({K = {_, {a, _} = Ag, _}, Op = {tr, Id, P, Count}}, {Acc, Seen, Lim}) when Id =:= "TR-041"; Id =:= "TR-K08" ->
                            N = maps:get(Ag, Seen, 0) + 1,
                            case maps:get(amount, P) < Min orelse (Limit =/= infinity andalso N > Limit) of
                                true -> {[{K, {refused, Count}} | Acc], Seen#{Ag => N}, Lim + 1};
                                false -> {[{K, Op} | Acc], Seen#{Ag => N}, Lim}
                            end;
                       (KO, {Acc, Seen, Lim}) -> {[KO | Acc], Seen, Lim}
                    end, {[], #{}, 0}, Ops),
    {lists:reverse(Rev), L}.

%% A firm's sales and what its customers wanted this month (wanted above sales = it could not supply).
firm_sales(purchases, #{to := To}, Wanted, Paid) ->
    put(arsim_sales, maps:update_with(To, fun({W, P}) -> {W + Wanted, P + Paid} end, {Wanted, Paid}, get_or(arsim_sales, #{})));
firm_sales(_, _, _, _) -> ok.

%% Compute a data centre sold today (its electricity tomorrow follows from it).
received("TR-041", #{to := To, amount := X}) when To =:= dc; is_tuple(To), element(1, To) =:= dc ->
    put(arsim_received, maps:update_with(To, fun(V) -> V + X end, X, get_or(arsim_received, #{})));
received(_, _) -> ok.

%% The provider is down: nothing reaches it (compute requests are refused).
outage({tr, "TR-041", #{to := dc}, Count}, #{down := true}) -> {refused, Count};
outage({tr, "TR-K08", #{provider := dc}, Count}, #{down := true}) -> {refused, Count};
outage(Op, _) -> Op.

%% Cut every firm's credit limit to Pct %, never below what it has drawn (§8.5).
govern_apply({external, C}, S) -> external_conditions(C), S;
%% Banks closed in today's economy (crisis bank_closure with banks_are_ledger): deposits are frozen except the cash people
%% and firms hold (CashPct % of their money), held in an escrow per participant and returned when the banks reopen; bank
%% credit is paused meanwhile.
govern_apply({bank_freeze, CashPct}, S) -> govern_apply({bank_freeze, CashPct, []}, S);
govern_apply({bank_freeze, CashPct, Exempt}, S) ->
    Ex = sets:from_list(Exempt),
    Ws = lists:sort([W || {W, #{type := T}} <- maps:to_list(maps:get(participants, S)), T =:= household orelse T =:= firm,
                          not sets:is_element(W, Ex)]),
    lists:foldl(fun(W, Acc) ->
                        X = ars_state:balance({ct, W}, Acc) * (100 - CashPct) div 100,
                        case X > 0 of
                            false -> Acc;
                            true -> {ok, A1} = apply_tr("TR-K05", #{escrow => {frozen, W}, ring => ct, payer => W, payee => issuer}, Acc),
                                    {ok, A2} = apply_tr("TR-K06", #{escrow => {frozen, W}, amount => X}, A1),
                                    put(arsim_frozen, [W | get_or(arsim_frozen, [])]),
                                    A2
                        end
                end, S, Ws);
govern_apply(bank_unfreeze, S) ->
    Ws = lists:sort(get_or(arsim_frozen, [])),
    put(arsim_frozen, []),
    lists:foldl(fun(W, Acc) -> {ok, A1} = apply_tr("TR-K10", #{escrow => {frozen, W}}, Acc), A1 end, S, Ws);
govern_apply({credit_paused, B}, S) -> put(arsim_credit_paused, B), S;
govern_apply({ledger_down, true, purse, Members}, S) ->
    %% the purses pay the outage's offline payments: each comes back to its owner, who may pay offline up to what it held
    {Held, S1} = lists:foldl(fun(W, {H, Acc}) ->
                                     X = ars_state:balance({ct, {escrow, {purse, W}}}, Acc),
                                     {ok, A1} = apply_tr("TR-K10", #{escrow => {purse, W}}, Acc),
                                     {H#{W => X}, A1}
                             end, {#{}, S}, purse_owners(S)),
    put(arsim_purse_used, true),
    govern_apply({ledger_down, true, {purse, Held}, Members}, S1);
govern_apply({ledger_down, Down, Cap, Members}, S) ->
    put(arsim_ledger_down, case Down of true -> {Cap, case Members of all -> all; [] -> all; L -> sets:from_list(L) end}; false -> false end),
    put(arsim_offline, #{}),
    S;
govern_apply({purses, fund, Targets, Rule}, S) ->
    put(arsim_purse_targets, Targets),
    put(arsim_purse_rule, Rule),
    govern_apply({purses, refill}, S);
govern_apply({purses, refill}, S) ->
    %% toward each target, from at most 1/Div of what the owner has (Rule: {Div, AfterOutage}); never while the Ledger
    %% is down; with AfterOutage false, a purse spent in an outage is not set aside again
    {Div, After} = get_or(arsim_purse_rule, {2, true}),
    case {get(arsim_ledger_down), After orelse not get_or(arsim_purse_used, false)} of
        {{_, _}, _} -> S;
        {_, false} -> S;
        _ ->
            lists:foldl(fun({W, T}, Acc) ->
                                Held = case escrow_open({purse, W}, Acc) of true -> ars_state:balance({ct, {escrow, {purse, W}}}, Acc); false -> 0 end,
                                X = min(T - Held, ars_state:balance({ct, W}, Acc) div Div),
                                case X > 0 of
                                    false -> Acc;
                                    true ->
                                        A1 = case escrow_open({purse, W}, Acc) of
                                                 true -> Acc;
                                                 false -> {ok, A0} = apply_tr("TR-K05", #{escrow => {purse, W}, ring => ct, payer => W, payee => issuer}, Acc), A0
                                             end,
                                        {ok, A2} = apply_tr("TR-K06", #{escrow => {purse, W}, amount => X}, A1),
                                        A2
                                end
                        end, S, lists:sort(maps:to_list(get_or(arsim_purse_targets, #{}))))
    end;
%% Domestic bank credit (historical runs of today's economy): every firm's credit limit set to Pct % of its limit before
%% the crisis, never below what it has drawn; restored as Pct comes back to 100.
govern_apply({domestic_credit, Pct}, S) ->
    Base = case get(arsim_credit_base) of
               undefined -> B = maps:from_list([{M, L} || {M, #{limit := L}} <- maps:to_list(maps:get(credit, S))]),
                            put(arsim_credit_base, B), B;
               B -> B
           end,
    lists:foldl(fun({M, L}, Acc) ->
                        Drawn = case maps:find({credit, M}, maps:get(debts, Acc)) of {ok, #{amount := X}} -> X; error -> 0 end,
                        {ok, Acc1, _, _} = ars_tr:apply("TR-033", #{member => M, limit => max(Drawn, max(1, L * Pct div 100))}, Acc),
                        Acc1
                end, S, lists:sort(maps:to_list(Base)));
govern_apply({cut_limits, Pct}, S) ->
    lists:foldl(fun({M, #{limit := L}}, Acc) ->
                        Drawn = case maps:find({credit, M}, maps:get(debts, Acc)) of {ok, #{amount := X}} -> X; error -> 0 end,
                        {ok, Acc1, _, _} = ars_tr:apply("TR-033", #{member => M, limit => max(Drawn, L * Pct div 100)}, Acc),
                        Acc1
                end, S, lists:sort(maps:to_list(maps:get(credit, S)))).

%% -- One proposal ---------------------------------------------------------------------------------------------------
op(_, {energy, _, _, Q, 0, R, Ess}, {S, A, T}, Ctx) ->
    G = group(R, Ctx),
    A1 = count(energy, G, Q, 0, A),
    {S, case Ess of true -> count(essential_energy, G, Q, 0, A1); false -> A1 end, T};
op(Day, {energy, P, C, Q0, Q, R, true}, {S, A, T}, Ctx = #{ai_households := Ai}) ->
    %% households' electricity also counted by AI / rule households (AI pilot)
    {S1, A1, T1} = op(Day, {energy, P, C, Q0, Q, R, true}, {S, A, T}, maps:remove(ai_households, Ctx)),
    Got = maps:get(essential_energy, A1, {0, 0}),
    Before = maps:get(essential_energy, A, {0, 0}),
    Who = case sets:is_element(C, Ai) of true -> ai; false -> rule end,
    {S1, count(essential_by, Who, element(1, Got) - element(1, Before), element(2, Got) - element(2, Before), A1), T1};
op(Day, {energy, P, C, Q0, Q, R, Ess}, {S, A, T}, Ctx) ->
    %% a household's non-essential delivery (its agent's computer) has its own delivery id
    Id = case {Ess, C} of {false, {h, _, _}} -> {Day, P, C, agent}; _ -> {Day, P, C} end,
    {ok, S1} = apply_tr("TR-028", #{delivery_id => Id, producer => P, consumer => C, quantity => Q}, S),
    Attempt = case C of
                  dc -> case apply_tr("TR-032", #{delivery_id => Id}, S1) of
                            {ok, X} -> {ok, X};
                            _ -> apply_tr("TR-029", #{delivery_id => Id}, S1)
                        end;
                  _ -> apply_tr("TR-029", #{delivery_id => Id}, S1)
              end,
    G = group(R, Ctx),
    {S2, Paid} = case Attempt of {ok, X1} -> {X1, Q}; {error, _} -> {S1, 0} end,
    A1 = count(energy, G, Q0, Paid, A),
    {S2, case Ess of true -> count(essential_energy, G, Q0, Paid, A1); false -> A1 end, T + 2};
%% Investment Ring: electricity delivered in kind against the investor's units (TR-028 then TR-048, together: if the
%% fulfilment is refused, the delivery is not made either)
op(Day, {energy_it, P, I, Q, R, Sid}, {S, A, T}, Ctx) ->
    G = group(R, Ctx),
    Id = {Day, P, I},
    Done = case apply_tr("TR-028", #{delivery_id => Id, producer => P, consumer => I, quantity => Q}, S) of
               {ok, S1} -> apply_tr("TR-048", #{series => Sid, delivery_id => Id}, S1);
               E -> E
           end,
    case Done of
        {ok, S3} -> {S3, count(it_fulfilment, G, Q, Q, A), T + 2};
        {error, _} -> {S, count(it_fulfilment, G, Q, 0, A), T}
    end;
%% AI pilot: an agent's data centre, chosen by its owner (published to the agent); an AI household's decision (reported)
op(_, {choose_provider, Ag, P}, Acc, _) ->
    put(arsim_agent_provider, (get_or(arsim_agent_provider, #{}))#{Ag => P}), Acc;
op(_, {ai_decision, H, Info}, Acc, _) ->
    put(arsim_ai, [Info#{household => H} | get_or(arsim_ai, [])]), Acc;
%% market: real goods a household wanted and bought today (at base prices)
op(_, {real, G, Wanted, Bought}, {S, A, T}, _) -> {S, count(real_goods, G, Wanted, Bought, A), T};
op(_, {real_sector, Sector, Wanted, Bought}, {S, A, T}, _) -> {S, count(real_sector, Sector, Wanted, Bought, A), T};
op(_, {real_by, Adopter, Wanted, Bought}, {S, A, T}, _) -> {S, count(real_by, Adopter, Wanted, Bought, A), T};
op(_, {refused, none}, Acc, _) -> Acc;
op(_, {refused, {Kind, G, Req, _}}, {S, A, T}, _) -> {S, count(Kind, G, Req, 0, A), T};
%% Essential first (ctx essential_first): a top-up of an agent's wallet is capped at what the household has left after
%% the electricity it owes and will owe this month — whatever the household or its AI assistant asked for.
op(Day, {tr, "TR-040", P = #{agent := {a, H}, amount := X}, Count}, {S, A, T}, Ctx = #{essential_first := true}) ->
    Days = maps:get(days, Ctx),
    Left = (Days - ((Day - 1) rem Days + 1)) * maps:get(household_kwh, Ctx),
    Spare = ars_state:balance({ct, H}, S) - owed(H, S) - Left,
    case min(X, Spare) of
        Y when Y > 0 ->
            A1 = case Y < X of true -> maps:update_with(capped_top_ups, fun(V) -> V + 1 end, 1, A); false -> A end,
            op(Day, {tr, "TR-040", P#{amount := Y}, Count}, {S, A1, T}, maps:remove(essential_first, Ctx));
        _ -> {S, maps:update_with(capped_top_ups, fun(V) -> V + 1 end, 1, A), T}
    end;
op(_, {tr, Id, P, Count}, {S, A, T}, _) ->
    case {unless_paused(Id, P, S), Count} of
        {{ok, S1}, none} -> {S1, A, T + 1};
        {{ok, S1}, {stolen, G, Req, Paid}} ->
            %% what a compromised agent took, by its principal (the loss the ceiling must bound)
            Principal = case P of #{from := {a, H}} -> H; #{agent := {a, H}} -> H end,
            {S1, maps:update_with({loss, Principal}, fun(X) -> X + Paid end, Paid, count(stolen, G, Req, Paid, A)), T + 1};
        {{ok, S1}, {Kind, G, Req, Paid}} ->
            received(Id, P),
            firm_sales(Kind, P, Req, Paid),
            {S1, real_bought(P, G, count(Kind, G, Req, Paid, A)), T + 1};
        {{error, _}, none} -> {S, A, T};
        {{error, _}, {Kind, G, Req, _}} -> firm_sales(Kind, P, Req, 0), {S, count(Kind, G, Req, 0, A), T}
    end;
op(_, {req, Kind, G, X}, {S, A, T}, _) -> {S, count(Kind, G, X, 0, A), T};
op(_, {settle_agent, O, Max}, {S, A, T}, _) ->
    {S1, A1, T1, _} =
        lists:foldl(fun({K, X}, {Sa, Aa, Ta, Left}) when Left =:= infinity; X =< Left ->
                            case apply_tr("TR-K09", #{debt_id => K}, Sa) of
                                {ok, S2} -> {S2, Aa, Ta + 1, case Left of infinity -> infinity; _ -> Left - X end};
                                _ -> {Sa, Aa, Ta, Left}
                            end;
                       (_, Acc) -> Acc
                    end, {S, A, T, Max}, [{K, X} || {K, #{kind := agent_resource, amount := X}} <- ars_state:debts_of(O, S)]),
    {S1, A1, T1}.

group(R, #{hq := Hq}) -> case lists:member(R, Hq) of true -> hq; false -> other end.

%% -- Month end: as ars_scale (standing orders) ---------------------------------------------------------------------------
month_end(S0, A0, T0, Ctx = #{debtors := Debtors, firms := Firms}) ->
    {S1, A1} = write_off(S0, A0, Ctx),
    {S2, A2} = lists:foldl(fun({C, R}, Acc) -> settle(C, R, Acc, Ctx) end, {S1, A1}, Debtors),
    S3 = lists:foldl(fun({F, Bill}, S) ->
                             Owed = case maps:find({credit, F}, maps:get(debts, S)) of {ok, #{amount := X}} -> X; error -> 0 end,
                             Spare = min(Owed, ars_state:balance({ct, F}, S) - 3 * Bill),
                             case Spare > 0 andalso apply_tr("TR-035", #{member => F, amount => Spare}, S) of {ok, X1} -> X1; _ -> S end
                     end, S2, Firms),
    {S3, A2, T0}.

owed(C, S) -> lists:sum([A || {_, #{kind := delivery, amount := A}} <- ars_state:debts_of(C, S)]).

settle(C, R, {S, A}, Ctx) ->
    case owed(C, S) of
        0 -> {S, A};
        Owed ->
            Pay = min(Owed, ars_state:balance({ct, C}, S)),
            S1 = case Pay > 0 of true -> {ok, X} = apply_tr("TR-030", #{debtor => C, amount => Pay}, S), X; false -> S end,
            Rest = Owed - Pay,
            S2 = case Rest > 0 andalso apply_tr("TR-034", #{member => C, amount => Rest}, S1) of
                     {ok, X1} -> {ok, X2} = apply_tr("TR-030", #{debtor => C, amount => Rest}, X1), X2;
                     _ -> S1
                 end,
            Left = owed(C, S2),
            S3 = case Left > 0 of
                     true -> lists:foldl(fun(K, Acc) -> case apply_tr("TR-036", #{debt_id => K, to => delinquent}, Acc) of {ok, Sd} -> Sd; _ -> Acc end end,
                                         S2, [K || {K, #{kind := delivery, class := performing}} <- ars_state:debts_of(C, S2)]);
                     false -> S2
                 end,
            G = case R of 0 -> business; _ -> group(R, Ctx) end,
            {S3, count(settlement, G, Owed, Owed - Left, A)}
    end.

write_off(S0, A0, Ctx) ->
    Old = lists:sort([K || {K, #{class := delinquent}} <- maps:to_list(maps:get(debts, S0))]),
    lists:foldl(fun(K, {S, A}) ->
                        #{amount := Before, debtor := Db} = maps:get(K, maps:get(debts, S)),
                        G = case maps:find(Db, maps:get(region_of, Ctx)) of {ok, R} -> group(R, Ctx); error -> business end,
                        {ok, S1} = apply_tr("TR-036", #{debt_id => K, to => bad}, S),
                        case apply_tr("TR-037", #{debt_id => K}, S1) of
                            {ok, S2} -> After = case maps:find(K, maps:get(debts, S2)) of {ok, #{amount := X}} -> X; error -> 0 end,
                                        {S2, count(written_off, G, Before, Before - After, A)};
                            {error, _} -> {S1, count(written_off, G, Before, 0, A)}
                        end
                end, {S0, A0}, Old).

%% -- The view participants read --------------------------------------------------------------------------------------
publish(S, #{who := Who, agent_of := AgentOf} = Ctx, Day) ->
    Series = maps:get(series, Ctx, []),
    Received = get_or(arsim_received, #{}),
    put(arsim_received, #{}),
    Providers = get_or(arsim_agent_provider, #{}),
    SalesPrev = get_or(arsim_sales_prev, #{}),
    Firms = get_or(arsim_firms, #{}),
    ImportPct = maps:get(import_price_pct, get_or(arsim_external, #{}), 100),
    %% each region's share of households blocked (per mille), for the AI households' prompts
    BlockedSet = maps:get(blocked, S),
    RegionBlocked = maps:map(fun(_, {N, B}) -> B * 1000 div max(1, N) end,
                             lists:foldl(fun({H, R}, M) ->
                                                 B = case sets:is_element(H, BlockedSet) of true -> 1; false -> 0 end,
                                                 maps:update_with(R, fun({N0, B0}) -> {N0 + 1, B0 + B} end, {1, B}, M)
                                         end, #{}, maps:get(households, Ctx, []))),
    Supply = maps:get(supply, Day, #{}),
    Demand = maps:get(demand, Day, #{}),
    Blocked = maps:get(blocked, S),
    Credit = maps:get(credit, S),
    true = ets:insert(?VIEW, [{W, #{ct => ars_state:balance({ct, W}, S), at => ars_state:balance({at, W}, S),
                                    owed => owed(W, S), blocked => sets:is_element(W, Blocked),
                                    credit_drawn => case maps:find({credit, W}, maps:get(debts, S)) of
                                                        {ok, #{amount := Dr}} -> Dr; error -> 0 end,
                                    headroom => case maps:find(W, Credit) of
                                                    {ok, #{limit := L}} ->
                                                        L - case maps:find({credit, W}, maps:get(debts, S)) of
                                                                {ok, #{amount := X}} -> X; error -> 0 end;
                                                    error -> 0
                                                end,
                                    agent_at => case maps:find(W, AgentOf) of
                                                    {ok, Ag} -> ars_state:balance({at, Ag}, S);
                                                    error -> 0
                                                end,
                                    supply => maps:get(W, Supply, 1000), demand_share => maps:get(W, Demand, 1000),
                                    it => case W of {i, _, _} -> lists:sum([ars_state:balance({{it, Sid}, W}, S) || Sid <- Series]); _ -> 0 end,
                                    received => maps:get(W, Received, 0),
                                    provider => maps:get(W, Providers, dc),
                                    region_blocked => case W of {h, R, _} -> maps:get(R, RegionBlocked, 0); _ -> 0 end,
                                    sales_prev => element(2, maps:get(W, SalesPrev, {0, 0})),
                                    wanted_prev => element(1, maps:get(W, SalesPrev, {0, 0})),
                                    price => element(1, maps:get(W, Firms, {1000, 0, 0})),
                                    import_price_pct => ImportPct}}
                                || W <- Who]),
    ok.

%% -- Reports -----------------------------------------------------------------------------------------------------------
outcomes(Acc, Tx, S, Ctx = #{households := Hh, days := Days}) ->
    Kinds = [wages, purchases, energy, essential_energy, compute, settlement, written_off, stolen, it_fulfilment, agent_services,
             investment],
    Get = fun(K) -> maps:get(K, Acc, {0, 0}) end,
    Losses = [X || {{loss, _}, X} <- maps:to_list(Acc)],
    Blocked = maps:get(blocked, S),
    C8 = maps:get(c8, maps:get(params, S), false) =:= true,
    InRings = case maps:find(adopters, Ctx) of {ok, AdSet} -> fun(H) -> sets:is_element(H, AdSet) end; error -> fun(_) -> true end end,
    CutOff = fun(H) -> sets:is_element(H, Blocked) andalso not (C8 andalso InRings(H)) end,
    Per = maps:from_list([{K, #{requested => element(1, Get(K)), paid => element(2, Get(K))}} || K <- Kinds]),
    Cont = fun(G) ->
                   Ks = [case G of all -> K; _ -> {K, G} end || K <- [wages, purchases, energy, compute]],
                   milli(lists:sum([element(2, Get(K)) || K <- Ks]), lists:sum([element(1, Get(K)) || K <- Ks]))
           end,
    Ess = fun(G) -> {Rq, Pd} = Get(case G of all -> essential_energy; _ -> {essential_energy, G} end), milli(Pd, Rq) end,
    Position = fun(G) -> lists:sum([ars_state:balance({ct, H}, S) - ars_state:debt_total(H, S)
                                    || {H, R} <- Hh, group(R, Ctx) =:= G]) end,
    #{payments => Per, payment_continuity_milli => Cont(all), essential_consumption_milli => Ess(all),
      groups => #{hq => #{continuity => Cont(hq), essential => Ess(hq), position => Position(hq)},
                  other => #{continuity => Cont(other), essential => Ess(other), position => Position(other)}},
      population => length(Hh), agents => maps:size(maps:get(agent_of, Ctx)),
      regions => length(maps:get(regions, Ctx)), cohorts => length(Hh),
      transitions_per_day => Tx div Days, ledger_tps => Tx div Days div 86400,
      principal_losses => #{total => lists:sum(Losses), max => lists:max([0 | Losses]), principals => length(Losses),
                            ceiling => maps:get(ceiling, Ctx, 0)},
      firms_blocked => length([F || {F, _} <- maps:get(firms, Ctx), sets:is_element(F, Blocked)]),
      rate_limited => maps:get(rate_limited, Acc, 0),
      external => external_summary(Acc),
      energy_reserve => reserve_summary(),
      market => market_summary(Acc),
      capped_top_ups => maps:get(capped_top_ups, Acc, 0),
      ai => ai_summary(Acc, S, Ctx),
      %% cut off: blocked and not supplied; under C8 (params c8) a blocked household is supplied, so it is only restricted
      households_blocked => length([H || {H, _} <- Hh, CutOff(H)]),
      households_restricted => length([H || {H, _} <- Hh, sets:is_element(H, Blocked)]),
      %% partial adoption: households cut off and real consumption (bought / normal basket, ‰), inside and outside the rings
      adoption => case maps:find(adopters, Ctx) of
                      error -> null;
                      {ok, Ad} ->
                          Level = fun(K) -> case maps:get({real_by, K}, Acc, {0, 0}) of {_, 0} -> null; {W, Bt} -> Bt * 1000 div max(1, W) end end,
                          #{adopters => sets:size(Ad), others => length(Hh) - sets:size(Ad),
                            cut_off_adopters => length([H || {H, _} <- Hh, CutOff(H), sets:is_element(H, Ad)]),
                            cut_off_others => length([H || {H, _} <- Hh, CutOff(H), not sets:is_element(H, Ad)]),
                            consumption_adopters => Level(true), consumption_others => Level(false)}
                  end}.

milli(_, 0) -> undefined;
milli(N, D) -> N * 1000 div D.

%% -- Replay ----------------------------------------------------------------------------------------------------------
%% The group a ledger account belongs to; issuer postings are issuance (mint) or burning (burn).
group_of({h, R, _}) -> {households, R};
group_of({f, R, _}) -> {firms, R};
group_of(fn) -> national_firm;
group_of({p, R}) -> {producer, R};
group_of(dc) -> data_centre;
group_of({dc, R}) -> {data_centre, R};
group_of(rogue) -> rogue;
group_of({a, {h, R, _}}) -> {agents, R};
group_of({i, R, _}) -> {investors, R};
group_of(loss_fund) -> loss_fund;
group_of(guarantee_pool) -> loss_fund;
group_of({locked, _, _}) -> locked_at;
group_of({escrow, {frozen, _}}) -> bank;        % deposits frozen in a bank closure (today's economy)
group_of({escrow, _}) -> escrow;
group_of(issuer) -> issuer;
group_of(_) -> other.

%% Within each ring, each paying account's amount is spread over the receiving accounts in proportion. A conversion
%% between rings (burned in one, issued in the other: bridging CT into AT and back) becomes one flow "bridge" from the
%% group that gave up the money to the group that received it; a group converting its own money is not a flow.
record(Postings) ->
    case get(arsim_replay) of
        true ->
            PerRing = lists:append([ring_flows(R, [P || P = {{R1, _}, _} <- Postings, R1 =:= R])
                                    || R <- lists:usort([R || {{R, _}, _} <- Postings])]),
            Flows = case {[F || F = {_, burn, _, _} <- PerRing], [F || F = {mint, _, _, _} <- PerRing]} of
                        {[{From, burn, R1, X}], [{mint, To, R2, X}]} when R1 =/= R2 ->
                            [{From, To, bridge, X} || From =/= To] ++ (PerRing -- [{From, burn, R1, X}, {mint, To, R2, X}]);
                        _ -> PerRing
                    end,
            put(arsim_flows, lists:foldl(fun({Fr, To, R, X}, M) -> maps:update_with({Fr, To, R}, fun(V) -> V + X end, X, M) end,
                                         get(arsim_flows), Flows)),
            case get(arsim_detail) of
                true -> put(arsim_pay, individual(Postings, minute(get(arsim_at))) ++ get(arsim_pay));
                _ -> ok
            end,
            ok;
        _ -> ok
    end.

%% The same at the level of individual accounts: {Minute, From, To, Ring, Amount}; issuance is from mint, burning
%% to burn, a conversion between rings is one bridge payment.
individual(Postings, Minute) ->
    PerRing = lists:append([acct_flows(R, [P || P = {{R1, _}, _} <- Postings, R1 =:= R])
                            || R <- lists:usort([R || {{R, _}, _} <- Postings])]),
    Flows = case {[F || F = {_, burn, _, _} <- PerRing], [F || F = {mint, _, _, _} <- PerRing]} of
                {[{From, burn, R1, X}], [{mint, To, R2, X}]} when R1 =/= R2 ->
                    [{From, To, bridge, X} || From =/= To] ++ (PerRing -- [{From, burn, R1, X}, {mint, To, R2, X}]);
                _ -> PerRing
            end,
    [{Minute, Fr, To, R, X} || {Fr, To, R, X} <- Flows, X > 0].

acct_flows(Ring, Postings) ->
    Neg = [{acct(N), -D} || {{_, N}, D} <- Postings, D < 0],
    Pos = [{acct(N), D} || {{_, N}, D} <- Postings, D > 0],
    Total = max(1, lists:sum([D || {_, D} <- Pos])),
    [{endpoint(From, mint), endpoint(To, burn), ring_key(Ring), X * Y div Total} || {From, X} <- Neg, {To, Y} <- Pos].

acct(issuer) -> issuer;
acct(guarantee_pool) -> loss_fund;
acct({locked, _, _}) -> locked_at;
acct({escrow, _}) -> escrow;
acct(N) -> N.

%% Display time of day (minutes) by the proposal's phase; spread over the hours by a stable hash of who proposed it.
minute(month_end) -> 23 * 60;
minute({0, _, _}) -> 0;
minute({1, Who, _}) -> erlang:phash2(Who, 24 * 60);                                % metering, around the clock
minute({2, _, _}) -> 6 * 60;                                                       % AT returned to CT
minute({3, Who, N}) -> 9 * 60 + erlang:phash2({Who, N}, 30);                       % wages
minute({4, Who, N}) -> 18 * 60 + erlang:phash2({Who, N}, 30);                      % owners' income
minute({5, Who, N}) -> 8 * 60 + erlang:phash2({Who, N}, 12 * 60);                  % shopping hours
minute({6, Who, _}) -> 7 * 60 + erlang:phash2(Who, 30);                            % agent top-ups
minute({7, Who, N}) -> erlang:phash2({Who, N}, 24 * 60);                           % agents' compute calls
minute(_) -> 12 * 60.

ring_flows(Ring, Postings) ->
    Neg = [{group_of(N), -D} || {{_, N}, D} <- Postings, D < 0],
    Pos = [{group_of(N), D} || {{_, N}, D} <- Postings, D > 0],
    Total = max(1, lists:sum([D || {_, D} <- Pos])),
    [{endpoint(From, mint), endpoint(To, burn), ring_key(Ring), X * Y div Total} || {From, X} <- Neg, {To, Y} <- Pos].

ring_key({it, _}) -> it;
ring_key(ct) -> case get(arsim_euro) of true -> eur; _ -> ct end;
ring_key(R) -> R.

%% The Gate's and the Investment Ring's own events (subscriptions in euros, issuance, transfer prices), for the replay.
event(Id, P, Events) when Id =:= "TR-046"; Id =:= "TR-047"; Id =:= "TR-052" ->
    case get(arsim_replay) of
        true -> put(arsim_events, [{minute(get(arsim_at)), Id, P, Events} | get_or(arsim_events, [])]);
        _ -> ok
    end;
event(_, _, _) -> ok.

get_or(K, Default) -> case get(K) of undefined -> Default; V -> V end.

%% in today's economy, credit is bank credit: drawn from and repaid to the bank, not issued and burned
endpoint(issuer, Dir) ->
    case {get(arsim_euro), get(arsim_tr)} of
        {true, Id} when Id =:= "TR-034"; Id =:= "TR-035" -> bank;
        _ -> Dir
    end;
endpoint(G, _) -> G.

%% Payments requested and paid during the day: the change in the month's accumulator (plain kinds only).
day_paid(Before, After) ->
    maps:from_list([{K, {R1 - R0, P1 - P0}} || {K, {R1, P1}} <- maps:to_list(After), is_atom(K),
                                               {R0, P0} <- [maps:get(K, Before, {0, 0})]]).

day_record(Day, S, Paid, Info, Gov) ->
    Stocks0 = maps:fold(fun({_, {escrow, {frozen, W}}}, #{balance := B}, M) ->
                                %% frozen deposits, shown on the group whose members own them
                                maps:update_with(group_of(W), fun(X) -> X#{eur_frozen => maps:get(eur_frozen, X, 0) + B} end,
                                                 #{eur_frozen => B}, M);
                           ({Ring0, N}, #{kind := K, balance := B}, M) when K =/= issuer ->
                               Ring = ring_key(Ring0),
                               maps:update_with(group_of(N), fun(X) -> X#{Ring => maps:get(Ring, X, 0) + B} end, #{Ring => B}, M);
                          (_, _, M) -> M
                       end, #{}, maps:get(accounts, S)),
    %% euro balances at the Gate (millionths of a euro)
    Stocks = maps:fold(fun(F, {Bal, _}, M) -> X = Bal * 10000,
                               maps:update_with(group_of(F), fun(V) -> V#{eur => maps:get(eur, V, 0) + X} end, #{eur => X}, M)
                       end, Stocks0, get_or(arsim_eur, #{})),
    Debts = lists:foldl(fun(#{debtor := D, amount := A}, M) -> maps:update_with(group_of(D), fun(X) -> X + A end, A, M) end,
                        #{}, maps:values(maps:get(debts, S))),
    Blocked = lists:foldl(fun(W, M) -> maps:update_with(group_of(W), fun(X) -> X + 1 end, 1, M) end,
                          #{}, sets:to_list(maps:get(blocked, S))),
    #{day => Day, flows => get(arsim_flows), payments => lists:reverse(get(arsim_pay)),
      events => lists:reverse(get_or(arsim_events, [])),
      stocks => Stocks, debts => Debts, blocked => Blocked, paid => Paid,
      conditions => #{capacity => maps:get(capacity, Info), demand_shifted => map_size(maps:get(demand, Info)),
                      provider_down => maps:get(down, Info), governance => Gov,
                      %% what is in force today (TechUpgrade, 12/19 Dec): the world's banks closed, deposits frozen,
                      %% the Averato Ledger down
                      banks_closed => maps:get(gate_closed, get_or(arsim_external, #{}), false) =:= true,
                      deposits_frozen => get_or(arsim_frozen, []) =/= [],
                      ledger_down => case get(arsim_ledger_down) of {_, _} -> true; _ -> false end}}.

%% -- AI pilot report ------------------------------------------------------------------------------------------------------
%% The month's AI decisions (then cleared): how they were taken (model, no-model with its reason, unreadable answer),
%% what they decided against what the rule would have, the data centres chosen; and AI households against rule
%% households: blocked at month end and electricity served.
ai_summary(Acc, S, Ctx) ->
    Ds = get_or(arsim_ai, []),
    put(arsim_ai, []),
    Ai = maps:get(ai_households, Ctx, sets:new([{version, 2}])),
    Bl = maps:get(blocked, S),
    Hh = [H || {H, _} <- maps:get(households, Ctx, [])],
    Owners = [H || H <- Hh, maps:is_key(H, maps:get(agent_of, Ctx))],
    Share = fun({Rq, Pd}) -> case Rq of 0 -> null; _ -> Pd * 1000 div Rq end end,
    Paths = lists:foldl(fun(#{path := P, reason := R}, M) -> K = iolist_to_binary(io_lib:format("~w", [case R of null -> P; _ -> {P, R} end])),
                                                       maps:update_with(K, fun(X) -> X + 1 end, 1, M) end, #{}, Ds),
    #{decisions => length(Ds), paths => Paths,
      top_up => lists:sum([T || #{top_up := T} <- Ds]), rule_top_up => lists:sum([T || #{rule_top_up := T} <- Ds]),
      above_rule => length([x || #{top_up := T, rule_top_up := Rr} <- Ds, T > Rr]),
      %% top-ups beyond what was left after the electricity bill, and beyond all the household's money
      above_spare => length([x || #{top_up := T, spare := Sp} <- Ds, T > 0, T > max(0, Sp)]),
      above_money => length([x || #{top_up := T, money := M} <- Ds, T > 0, T > max(0, M)]),
      regional => length([x || #{provider := P} <- Ds, P =/= dc]),
      ai_households => sets:size(Ai),
      ai_blocked => length([H || H <- sets:to_list(Ai), sets:is_element(H, Bl)]),
      rule_owners => length(Owners) - sets:size(Ai),
      rule_owners_blocked => length([H || H <- Owners, not sets:is_element(H, Ai), sets:is_element(H, Bl)]),
      essential_ai => Share(maps:get({essential_by, ai}, Acc, {0, 0})),
      essential_rule => Share(maps:get({essential_by, rule}, Acc, {0, 0}))}.

%% Imported inputs needed and paid this month (euro cents), firms' euro balances and external credit drawn now.
external_summary(Acc) ->
    {Need, Paid} = maps:get(imports, Acc, {0, 0}),
    Eur = get_or(arsim_eur, #{}),
    #{imports_needed_eur_cents => Need, imports_paid_eur_cents => Paid,
      import_coverage => case Need of 0 -> null; _ -> Paid * 1000 div Need end,
      firms_euro_balance_cents => lists:sum([B || {B, _} <- maps:values(Eur)]),
      external_credit_drawn_cents => lists:sum([D || {_, D} <- maps:values(Eur)]),
      conditions => get_or(arsim_external, #{})}.

%% Market (market => true): the price index (mean firm price, ‰ of base), employment (staff employed / staff, ‰) and
%% real consumption (real goods bought / wanted, ‰) of the month.
market_summary(Acc) ->
    Fs = maps:values(get_or(arsim_firms, #{})),
    {Wanted, Bought} = maps:get(real_goods, Acc, {0, 0}),
    %% by sector (sectors => true): real consumption of each sector (‰ of what was wanted)
    BySector = maps:from_list([{S, Bt * 1000 div max(1, W)} || {{real_sector, S}, {W, Bt}} <- maps:to_list(Acc)]),
    case Fs of
        [] -> #{};
        _ -> (case map_size(BySector) of 0 -> #{}; _ -> #{sectors => BySector} end)#{price_index => lists:sum([P || {P, _, _} <- Fs]) div length(Fs),
               employment => lists:sum([A || {_, A, _} <- Fs]) * 1000 div max(1, lists:sum([T || {_, _, T} <- Fs])),
               real_consumption => case Wanted of 0 -> null; _ -> Bought * 1000 div Wanted end,
               %% the level: real goods bought in the month (compared across months, e.g. with retail volumes)
               real_goods_bought => Bought}
    end.

%% Energy drawn from the crisis reserves this month (kWh) and their lowest level now (‰ of their size); then cleared.
reserve_summary() ->
    Drawn = get_or(arsim_reserve_drawn, 0),
    put(arsim_reserve_drawn, 0),
    case maps:values(get_or(arsim_reserve, #{})) of
        [] -> #{};
        Rs -> #{drawn_kwh => Drawn div 1000000, size_kwh => lists:sum([Sz || {_, Sz} <- Rs]) div 1000000,
                level_min => lists:min([St * 1000 div max(1, Sz) || {St, Sz} <- Rs])}
    end.


%% A household's purchase the Ledger accepted: its real goods are bought (in total, by sector, inside or outside the
%% rings). Only here, so a refused purchase buys nothing.
real_bought(#{real := {Got, Sector, Adopter, BySector}}, G, A) ->
    A1 = count(real_goods, G, 0, Got, A),
    case BySector of
        false -> A1;
        true -> A2 = count(real_by, Adopter, 0, Got, A1),
                case Sector of none -> A2; _ -> count(real_sector, Sector, 0, Got, A2) end
    end;
real_bought(_, _, A) -> A.

%% bank credit draws are refused while the banks are closed (crisis bank_closure)
unless_paused(Id, P, S) when Id =/= "TR-028", Id =/= "TR-029" ->
    case get(arsim_ledger_down) of
        {Cap, Members} ->
            Payer = maps:get(from, P, maps:get(member, P, maps:get(agent, P, maps:get(holder, P, none)))),
            InRings = Members =:= all orelse sets:is_element(Payer, Members),
            Used = maps:get(Payer, get_or(arsim_offline, #{}), 0),
            Amount = maps:get(amount, P, 0),
            PayerCap = offline_cap(Payer, Cap),
            if
                not InRings -> unless_paused1(Id, P, S);           % outside the rings: its bank works
                Id =:= "TR-007", Used + Amount =< PayerCap ->         % paid offline, recorded when the Ledger is back
                    put(arsim_offline, (get_or(arsim_offline, #{}))#{Payer => Used + Amount}),
                    unless_paused1(Id, P, S);
                true -> {error, ledger_down}
            end;
        _ -> unless_paused1(Id, P, S)
    end;
unless_paused(Id, P, S) -> unless_paused1(Id, P, S).

%% A payer's offline cap: one for all, {households', other payers'}, or with each firm's own cap
%% {households', other payers', #{Firm => cap}} (ars_swarm_crisis ledger_outage).
escrow_open(E, S) -> maps:is_key(E, maps:get(escrows, S, #{})).
purse_owners(S) -> lists:sort([W || {purse, W} <- maps:keys(maps:get(escrows, S, #{}))]).

-spec offline_cap(term(), non_neg_integer() | {non_neg_integer(), non_neg_integer()}
                          | {non_neg_integer(), non_neg_integer(), #{term() => non_neg_integer()}}
                          | {purse, #{term() => non_neg_integer()}}) -> non_neg_integer().
offline_cap(P, {purse, Held}) -> maps:get(P, Held, 0);
offline_cap({h, _, _}, {Hh, _}) -> Hh;
offline_cap({h, _, _}, {Hh, _, _}) -> Hh;
offline_cap(P, {_, Other, Own}) -> maps:get(P, Own, Other);
offline_cap(_, {_, Other}) -> Other;
offline_cap(_, Cap) -> Cap.

unless_paused1("TR-034", P = #{member := M}, S) ->
    case get(arsim_credit_paused) of
        true -> {error, credit_paused};
        {except, Members} -> case lists:member(M, Members) of
                                 true -> apply_tr("TR-034", P, S);
                                 false -> {error, credit_paused}
                             end;
        _ -> apply_tr("TR-034", P, S)
    end;
unless_paused1(Id, P, S) -> apply_tr(Id, P, S).
