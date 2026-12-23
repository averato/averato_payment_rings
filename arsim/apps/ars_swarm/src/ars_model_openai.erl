%%% The model behind arsim's AI households: an OpenAI-compatible server (vLLM, llama.cpp, Ollama), plugged into eSE's
%%% model gate as {module, ars_model_openai} (eSE's budget, queue, deadline, no-model path and record stay eSE's).
%%%
%%% Settings: the app env ars_swarm/openai, a map: base_url (e.g. "http://127.0.0.1:18002/v1"), model, and optionally
%%% api_key_env (the name of an environment variable holding the key, so the key is never in a config), temperature
%%% (default 0), max_tokens (default 256), timeout_ms (default 60000). A request may carry a system text (system).
%%% A failed call (no answer, an HTTP error, an answer without a message) crashes eSE's worker, and the request takes
%%% the no-model path with reason model_failed.
-module(ars_model_openai).
-export([model_call/1]).

model_call(#{prompt := P} = Req) ->
    O = application:get_env(ars_swarm, openai, #{}),
    #{base_url := Base, model := Model} = O,
    {ok, _} = application:ensure_all_started(inets),
    Messages = [#{role => <<"system">>, content => bin(Sys)} || Sys <- [maps:get(system, Req, undefined)], Sys =/= undefined]
               ++ [#{role => <<"user">>, content => bin(P)}],
    Body = iolist_to_binary(json:encode(#{model => bin(Model), messages => Messages,
                                          temperature => maps:get(temperature, O, 0),
                                          max_tokens => maps:get(max_tokens, O, 256)})),
    Auth = case maps:get(api_key_env, O, undefined) of
        undefined -> [];
        Var -> case os:getenv(Var) of
                   false -> [];
                   Key -> [{"authorization", "Bearer " ++ Key}]
               end
    end,
    Url = string:trim(unicode:characters_to_list(Base), trailing, "/") ++ "/chat/completions",
    {ok, {{_, 200, _}, _, Resp}} =
        httpc:request(post, {Url, Auth, "application/json", Body},
                      [{timeout, maps:get(timeout_ms, O, 60_000)}], [{body_format, binary}]),
    #{<<"choices">> := [#{<<"message">> := #{<<"content">> := Answer}} | _]} = R = json:decode(Resp),
    {Answer, maps:get(<<"model">>, R, bin(Model))}.

bin(B) when is_binary(B) -> B;
bin(L) -> unicode:characters_to_binary(L).
