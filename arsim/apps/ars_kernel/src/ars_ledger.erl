%% Postings (Payment Rings v0.0.5 §7.4): a transition's monetary effect is a list of {AccountId, Delta}. A posting
%% batch is valid only if, for each ring, the deltas sum to zero (the issuer counterpart takes mint and burn), every
%% account exists and is of the posting's ring, and no account other than an issuer goes negative. Applied all or
%% nothing.
-module(ars_ledger).
-export([post/2, ring_sums/1]).

-type posting() :: {ars_state:account_id(), integer()}.
-export_type([posting/0]).

-spec post([posting()], ars_state:state()) -> {ok, ars_state:state()} | {error, term()}.
post(Postings, S = #{accounts := As}) ->
    case {[R || {R, Sum} <- maps:to_list(ring_sums(Postings)), Sum =/= 0],
          [Id || {Id, _} <- Postings, not maps:is_key(Id, As)]} of
        {[], []} -> apply_all(Postings, As, S);
        {[], [Missing | _]} -> {error, {no_account, Missing}};
        {Unbalanced, _} -> {error, {unbalanced, Unbalanced}}
    end.

-spec ring_sums([posting()]) -> #{ars_state:ring() => integer()}.
ring_sums(Postings) ->
    lists:foldl(fun({{Ring, _}, D}, M) -> maps:update_with(Ring, fun(X) -> X + D end, D, M) end, #{}, Postings).

apply_all([], As, S) -> {ok, S#{accounts := As}};
apply_all([{Id, D} | Rest], As, S) ->
    case maps:find(Id, As) of
        error -> {error, {no_account, Id}};
        {ok, A = #{kind := Kind, balance := B}} ->
            B1 = B + D,
            case Kind =/= issuer andalso B1 < 0 of
                true -> {error, {insufficient_balance, Id}};
                false -> apply_all(Rest, As#{Id := A#{balance := B1}}, S)
            end
    end.
