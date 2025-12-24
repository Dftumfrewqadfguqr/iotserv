%%%------------------------------------------------------------------
%% @author Dftumfrewqafguqr <Dftumfrewqafguqr@yandex.ru>
%% @doc Супервизор верхнего уровня для приложения IoT.
%% Отвечает за запуск и перезапуск основного сервера iotserv.
%%%------------------------------------------------------------------

-module(iotserv_sup).
-behaviour(supervisor).

%% API
-export([start_link/0]).
-export([init/1]).

%% @doc Запускает процесс супервизора.
%% {local, ?MODULE} регистрирует процесс под именем iotserv_sup.
-spec start_link() -> {ok, pid()} | {error, term()}.
start_link() ->
    supervisor:start_link({local, ?MODULE}, ?MODULE, []).

%% @doc Инициализация супервизора.
%% Здесь мы описываем стратегию перезапуска и список детей.
init([]) ->
    %% Флаги супервизора:
    %% strategy => one_for_all: Если один упал, перезапускаем всех (тут он один, так что неважно).
    %% intensity => 1, period => 5: Если процесс упадет более 1 раза за 5 секунд,
    %% супервизор сдастся и упадет сам (защита от бесконечного цикла перезагрузок).
    SupFlags = #{strategy => one_for_all,
                 intensity => 1,
                 period => 5},

    %% Описание рабочего:
    ChildSpecs = [
        #{
            id => iotserv,                %% Внутренний ID для супервизора
            start => {iotserv, start_link, []}, %% Какую функцию вызвать для запуска
            restart => permanent,         %% Перезапускать всегда (даже если упал normal)
            shutdown => 2000,             %% Ждать 2 сек при выключении, прежде чем убить жестко
            type => worker,               %% Это рабочий процесс, а не другой супервизор
            modules => [iotserv]          %% Используемый модуль
        }
    ],

    {ok, {SupFlags, ChildSpecs}}.
