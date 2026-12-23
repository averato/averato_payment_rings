%% RFC 4180 CSV, as the specification's registries are written: comma-separated fields, double-quoted fields may
%% hold commas, line breaks and doubled quotes (""). Rows are lists of binaries.
-module(ars_csv).
-export([parse/1, maps/1]).

-spec parse(binary()) -> [[binary()]].
parse(Bin) ->
    rows(strip_bom(Bin), [], <<>>, []).

%% Rows as maps keyed by the header row's names (binaries). Missing trailing fields are empty binaries.
-spec maps(binary()) -> [#{binary() => binary()}].
maps(Bin) ->
    case parse(Bin) of
        [] -> [];
        [Header | Rows] ->
            [maps:from_list(lists:zip(Header, pad(Row, length(Header)))) || Row <- Rows, Row =/= [<<>>]]
    end.

strip_bom(<<16#EF, 16#BB, 16#BF, Rest/binary>>) -> Rest;
strip_bom(Bin) -> Bin.

pad(Row, N) when length(Row) >= N -> lists:sublist(Row, N);
pad(Row, N) -> Row ++ lists:duplicate(N - length(Row), <<>>).

%% rows(Input, CurrentRowFieldsReversed, CurrentField, RowsReversed)
rows(<<>>, [], <<>>, Acc) -> lists:reverse(Acc);
rows(<<>>, Row, Field, Acc) -> lists:reverse([lists:reverse([Field | Row]) | Acc]);
rows(<<"\"", Rest/binary>>, Row, <<>>, Acc) -> quoted(Rest, Row, <<>>, Acc);
rows(<<",", Rest/binary>>, Row, Field, Acc) -> rows(Rest, [Field | Row], <<>>, Acc);
rows(<<"\r\n", Rest/binary>>, Row, Field, Acc) -> rows(Rest, [], <<>>, [lists:reverse([Field | Row]) | Acc]);
rows(<<"\n", Rest/binary>>, Row, Field, Acc) -> rows(Rest, [], <<>>, [lists:reverse([Field | Row]) | Acc]);
rows(<<C, Rest/binary>>, Row, Field, Acc) -> rows(Rest, Row, <<Field/binary, C>>, Acc).

quoted(<<"\"\"", Rest/binary>>, Row, Field, Acc) -> quoted(Rest, Row, <<Field/binary, "\"">>, Acc);
quoted(<<"\"", Rest/binary>>, Row, Field, Acc) -> after_quote(Rest, Row, Field, Acc);
quoted(<<C, Rest/binary>>, Row, Field, Acc) -> quoted(Rest, Row, <<Field/binary, C>>, Acc);
quoted(<<>>, Row, Field, Acc) -> rows(<<>>, Row, Field, Acc).          % unterminated quote: keep what was read

%% after a closing quote: the field ends at a comma or line end; anything else is appended (lenient)
after_quote(<<",", Rest/binary>>, Row, Field, Acc) -> rows(Rest, [Field | Row], <<>>, Acc);
after_quote(<<"\r\n", Rest/binary>>, Row, Field, Acc) -> rows(Rest, [], <<>>, [lists:reverse([Field | Row]) | Acc]);
after_quote(<<"\n", Rest/binary>>, Row, Field, Acc) -> rows(Rest, [], <<>>, [lists:reverse([Field | Row]) | Acc]);
after_quote(<<>>, Row, Field, Acc) -> rows(<<>>, Row, Field, Acc);
after_quote(<<C, Rest/binary>>, Row, Field, Acc) -> rows(Rest, Row, <<Field/binary, C>>, Acc).
