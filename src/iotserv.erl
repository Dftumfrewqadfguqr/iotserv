%%%------------------------------------------------------------------
%% @author Dftumfrewqafguqr <Dftumfrewqafguqr@yandex.ru>
%% @doc Основной сервер приложения IoT.
%% Реализует поведение gen_server.
%% Отвечает за чтение конфигурации при старте,
%% обработку запросов от клиентов (API), вызов
%% функций базы данных (iotserv_db).
%%%------------------------------------------------------------------

-module(iotserv).
-behaviour(gen_server).

%% API
-export([start_link/0]).
-export([add/5, delete/1, change/3, lookup/1, get_all/0]).

%% gen_server Function
-export([init/1, handle_call/3, handle_cast/2, handle_info/2,
         terminate/2, code_change/3]).

-include("iotserv.hrl").

%% ------------------------------------------------------------------
%% Client API
%% ------------------------------------------------------------------

%% @doc Запускает сервер.
-spec start_link() -> {ok, pid()} | ignore | {error, term()}.
start_link() ->
    gen_server:start_link({local, ?MODULE}, ?MODULE, [], []).

%% @doc Добавляет новое устройство.
%% Параметры собираются в запись и отправляются серверу.
-spec add(integer(), string(), string(), number(), list()) -> ok.
add(Id, Name, Address, Temp, Metrics) ->
    Device = #device{
        id = Id,
        name = Name,
        address = Address,
        temperature = Temp,
        metrics = Metrics
    },
    gen_server:call(?MODULE, {add, Device}).

%% @doc Удаляет устройство по ID.
-spec delete(integer()) -> ok | {error, not_found}.
delete(Id) ->
    gen_server:call(?MODULE, {delete, Id}).

%% @doc Изменяет один параметр устройства.
%% Param может быть: name | address | temperature | metrics
-spec change(integer(), atom(), term()) -> ok | {error, term()}.
change(Id, Param, Value) ->
    gen_server:call(?MODULE, {change, Id, Param, Value}).

%% @doc Ищет устройство по ID.
%% Читает напрямую из БД для скорости, минуя очередь сообщений gen_server.
-spec lookup(integer()) -> {ok, #device{}} | {error, not_found}.
lookup(Id) ->
    iotserv_db:lookup_device(Id).

%% @doc Получить список всех устройств.
-spec get_all() -> [#device{}].
get_all() ->
    iotserv_db:get_all_devices().

%% ------------------------------------------------------------------
%% gen_server Callbacks
%% ------------------------------------------------------------------

%% @doc Инициализация сервера.
%% Здесь происходит чтение JSON и запуск базы данных.
init([]) ->
    %% Определяем путь к файлу конфигурации
    %% code:priv_dir(iotserv) находит путь к папке priv установленного приложения
    PrivDir = code:priv_dir(iotserv),
    ConfigFile = filename:join(PrivDir, "config.json"),

    %% Читаем файл
    case file:read_file(ConfigFile) of
        {ok, BinaryJson} ->
            %% Парсим JSON с помощью библиотеки jsx.
            ConfigMap = jsx:decode(BinaryJson, [return_maps]),

            %% Извлекаем путь к DETS файлу.
            %% Если ключа нет, упадет с ошибкой (это нормально для init, сервер не должен вставать без конфига).
            DetsPathBin = maps:get(<<"dets_path">>, ConfigMap),

            %% Преобразуем binary путь в строку (list), так как dets:open_file любит списки
            DetsPath = binary_to_list(DetsPathBin),

            %% Инициализируем базу данных
            case iotserv_db:init(DetsPath) of
                ok ->
                    {ok, #{}}; %% Состояние сервера нам особо не нужно, оставляем пустым
                {error, Reason} ->
                    {stop, Reason} %% Остановка, если БД не открылась
            end;
        {error, Reason} ->
            io:format("CRITICAL: Config file not found at ~p~n", [ConfigFile]),
            {stop, {config_error, Reason}}
    end.

%% @doc Обработка синхронных вызовов (gen_server:call)
handle_call({add, Device}, _From, State) ->
    Result = iotserv_db:add_device(Device),
    {reply, Result, State};

handle_call({delete, Id}, _From, State) ->
    Result = iotserv_db:delete_device(Id),
    {reply, Result, State};

handle_call({change, Id, Field, NewValue}, _From, State) ->
    Result = case iotserv_db:lookup_device(Id) of
        {ok, Device} ->
            UpdatedDevice = update_record_field(Device, Field, NewValue),
            iotserv_db:update_device(UpdatedDevice);
        Error ->
            Error
    end,
    {reply, Result, State};

handle_call(_Request, _From, State) ->
    {reply, ok, State}.

%% @doc Обработка асинхронных сообщений - не используется
handle_cast(_Msg, State) ->
    {noreply, State}.

%% @doc Обработка системных сообщений - не используется
handle_info(_Info, State) ->
    {noreply, State}.

%% @doc Завершение работы
terminate(_Reason, _State) ->
    ok.

%% @doc Горячее обновление кода
code_change(_OldVsn, State, _Extra) ->
    {ok, State}.

%% ------------------------------------------------------------------
%% Internal Functions
%% ------------------------------------------------------------------

%% @doc Вспомогательная функция для обновления поля записи по атому.
%% В Erlang нельзя динамически обращаться к полям записи
%% по имени (Device#Field), поэтому используем pattern matching.
update_record_field(Device, name, Val) -> Device#device{name = Val};
update_record_field(Device, address, Val) -> Device#device{address = Val};
update_record_field(Device, temperature, Val) -> Device#device{temperature = Val};
update_record_field(Device, metrics, Val) -> Device#device{metrics = Val};
update_record_field(Device, _, _) -> Device. %% Если поле неизвестно
