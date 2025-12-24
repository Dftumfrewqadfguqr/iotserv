%%%------------------------------------------------------------------
%% @author Dftumfrewqafguqr <Dftumfrewqafguqr@yandex.ru>
%% @doc Модуль обратного вызова приложения (Application Callback).
%% Реализует интерфейс запуска и остановки всего приложения.
%%%------------------------------------------------------------------

-module(iotserv_app).
-behaviour(application).

-export([start/2, stop/1]).

%% @doc Вызывается системой при старте приложения (application:start(iotserv)).
%% StartType - тип запуска (обычно normal).
%% StartArgs - аргументы из файла .app (обычно []).
-spec start(application:start_type(), term()) -> {ok, pid()} | {error, term()}.
start(_StartType, _StartArgs) ->
    iotserv_sup:start_link().

%% @doc Вызывается системой при остановке приложения.
%% State - пока пустое
-spec stop(term()) -> ok.
stop(_State) ->
    ok.
