-module(ars_units_tests).
-include_lib("proper/include/proper.hrl").
-include_lib("eunit/include/eunit.hrl").

micro_test_() ->
    [?_assertEqual({ok, 12500000}, ars_units:micro(<<"12.5">>)),
     ?_assertEqual({ok, 1}, ars_units:micro("0.000001")),
     ?_assertEqual({ok, -3000000}, ars_units:micro(<<"-3">>)),
     ?_assertEqual({ok, 7000000}, ars_units:micro(7)),
     ?_assertMatch({error, _}, ars_units:micro(<<"0.0000001">>)),     % no silent rounding
     ?_assertMatch({error, _}, ars_units:micro(<<"1e3">>)),
     ?_assertEqual(<<"12.5">>, ars_units:to_text(12500000)),
     ?_assertEqual(<<"-0.000001">>, ars_units:to_text(-1))].

%% Exact round trip for every integer amount: text and back gives the same micro-units.
prop_round_trip() ->
    ?FORALL(M, integer(), ars_units:micro(ars_units:to_text(M)) =:= {ok, M}).

round_trip_test() ->
    ?assert(proper:quickcheck(prop_round_trip(), [{numtests, 5000}, quiet])).
