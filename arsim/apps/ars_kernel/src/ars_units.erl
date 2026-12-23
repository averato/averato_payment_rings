%% Units of the ledgers (Payment Rings v0.0.5 §2.2 of plan v0.1): integer subunits only. 1 CT = 1 AT = 1 kWh-
%% equivalent = 10^6 micro-units; energy in µkWh (= mWh). Erlang integers are unbounded, so sums never overflow.
%% Decimal text is parsed exactly; anything beyond six decimals is refused rather than rounded (no silent creation
%% or loss of value).
-module(ars_units).
-export([micro/1, to_text/1, scale/0]).

-define(SCALE, 1000000).

-spec scale() -> pos_integer().
scale() -> ?SCALE.

%% "12.5" | <<"12.5">> | 12 -> 12500000 (micro-units)
-spec micro(binary() | string() | integer()) -> {ok, integer()} | {error, term()}.
micro(N) when is_integer(N) -> {ok, N * ?SCALE};
micro(S) when is_list(S) -> micro(list_to_binary(S));
micro(B) when is_binary(B) ->
    case re:run(B, <<"^(-?)([0-9]+)(?:\\.([0-9]{1,6}))?$">>, [{capture, all_but_first, binary}]) of
        {match, [Sign, Int]} -> {ok, sign(Sign) * binary_to_integer(Int) * ?SCALE};
        {match, [Sign, Int, Frac]} ->
            F = binary_to_integer(Frac) * pow10(6 - byte_size(Frac)),
            {ok, sign(Sign) * (binary_to_integer(Int) * ?SCALE + F)};
        nomatch -> {error, {not_a_decimal_with_at_most_6_places, B}}
    end.

%% 12500000 -> <<"12.5">>
-spec to_text(integer()) -> binary().
to_text(M) when M < 0 -> <<"-", (to_text(-M))/binary>>;
to_text(M) ->
    I = integer_to_binary(M div ?SCALE),
    case M rem ?SCALE of
        0 -> I;
        R -> <<I/binary, ".", (trim(iolist_to_binary(io_lib:format("~6..0B", [R]))))/binary>>
    end.

sign(<<"-">>) -> -1;
sign(<<>>) -> 1.

pow10(0) -> 1;
pow10(N) -> 10 * pow10(N - 1).

trim(B) ->
    case binary:last(B) of $0 -> trim(binary:part(B, 0, byte_size(B) - 1)); _ -> B end.
