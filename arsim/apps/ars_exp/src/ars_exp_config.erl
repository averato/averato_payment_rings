%% Simulation configurations (Payment Rings v0.0.5 §5.3–5.4, §17). The three-ring base is fixed (OD-1); the
%% mechanisms inside each ring are configuration. The Gate allows no currency conversion (C-2). A configuration
%% without an Agent Ring is accepted only as the measurement control K-0 (control => true).
-module(ars_exp_config).
-export([defaults/0, validate/1, grid/1, grid_names/0]).

-type config() :: #{atom() => term()}.
-export_type([config/0]).

-define(CHOICES, #{
    consumer_money_model => [reserve, mutual_credit],
    agent_payment_model  => [prefunded, locked_issuance, none],
    investment_model     => [original, capacity_shares],
    loss_model           => ['F4', 'F5', 'F6'],
    procurement          => ['P1a', 'P1b'],
    supply_policy        => ['S1', 'S2', 'S3'],
    reserve_model        => [essential_crisis_buffer, commodity_reserve],
    gate_model           => [no_currency_conversion]
}).

-spec defaults() -> config().
defaults() ->
    #{consumer_money_model => mutual_credit,
      agent_payment_model  => prefunded,
      investment_model     => capacity_shares,
      loss_model           => 'F4',
      procurement          => 'P1b',
      supply_policy        => 'S3',
      reserve_model        => essential_crisis_buffer,
      gate_model           => no_currency_conversion,
      population           => 500000,
      horizon_months       => 12,
      seed                 => 1,
      control              => false}.

%% A complete, valid configuration (defaults filled in), or every problem found.
-spec validate(map()) -> {ok, config()} | {error, [{atom(), term()}]}.
validate(Given) when is_map(Given) ->
    C = maps:merge(defaults(), Given),
    Unknown = [{K, unknown_key} || K <- maps:keys(Given), not maps:is_key(K, defaults())],
    Choice = [{K, {not_one_of, Allowed}} || {K, Allowed} <- maps:to_list(?CHOICES), not lists:member(maps:get(K, C), Allowed)],
    Ints = [{K, positive_integer_required} || K <- [population, horizon_months],
                                              not (is_integer(maps:get(K, C)) andalso maps:get(K, C) > 0)],
    Seed = case maps:get(seed, C) of S when is_integer(S), S >= 0, S < 1 bsl 64 -> []; _ -> [{seed, uint64_required}] end,
    Ctl = case maps:get(control, C) of B when is_boolean(B) -> []; _ -> [{control, boolean_required}] end,
    Ring = case {maps:get(agent_payment_model, C), maps:get(control, C)} of
               {none, false} -> [{agent_payment_model, {agent_ring_required, "OD-1: none only for the control K-0"}}];
               _ -> []
           end,
    case Unknown ++ Choice ++ Ints ++ Seed ++ Ctl ++ Ring of
        [] -> {ok, C};
        Errors -> {error, lists:sort(Errors)}
    end.

%% The configuration grid of v0.0.5 §5.4.
-spec grid_names() -> [string()].
grid_names() -> ["K-0", "K-1", "K-2", "K-3", "K-4", "K-4b"].

-spec grid(string()) -> config().
grid("K-1")  -> g(#{consumer_money_model => reserve, investment_model => original});
grid("K-2")  -> g(#{consumer_money_model => reserve, investment_model => capacity_shares});
grid("K-3")  -> g(#{consumer_money_model => mutual_credit, investment_model => original});
grid("K-4")  -> g(#{consumer_money_model => mutual_credit, investment_model => capacity_shares});
grid("K-4b") -> g(#{consumer_money_model => mutual_credit, investment_model => capacity_shares,
                    agent_payment_model => locked_issuance});
grid("K-0")  -> g(#{consumer_money_model => mutual_credit, investment_model => capacity_shares,
                    agent_payment_model => none, control => true}).

g(Overrides) ->
    {ok, C} = validate(Overrides),
    C.
