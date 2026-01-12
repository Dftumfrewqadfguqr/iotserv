%%%------------------------------------------------------------------
%% @author Dftumfrewqafguqr <Dftumfrewqafguqr@yandex.ru>
%% @doc Модуль для управления базой данных устройств IoT.
%% Реализует хранение данных в ETS и DETS,
%% а также загрузку данных при старте.
%%%------------------------------------------------------------------

-module(iotserv_db).

%% API
-export([init/1, add_device/1, delete_device/1,
lookup_device/1, update_device/1, get_all_devices/0,
close/0, get_next_id/0]).

-include("iotserv.hrl").

%% ------------------------------------------------------------------
%% Типы данных
%% ------------------------------------------------------------------


%% @type db_result(T) - Обобщенный результат операции с базой данных.
%% T - тип успешно возвращаемого значения.
-type db_result(T) :: {ok, T} | {error, atom()}.

%% ------------------------------------------------------------------
%% API Functions
%% ------------------------------------------------------------------


%% @doc Инициализирует базу данных.
%% Создает ETS и DETS таблицы, если они не существуют,
%% и загружает данные из DETS в ETS. В качестве ключа используется
%% #device.id, который генерирует
%%
%% @param DetsFileName Имя файла для DETS таблицы.
%% @returns ok | {error, Reason}
-spec init(string()) -> ok | {error, term()}.
init(DetsFileName) ->
    %% Создаем ETS таблицу, если она еще не создана, иначе очищаем.
    case ets:info(iotserv_ets) of
        undefined ->
            ets:new(iotserv_ets, [set, named_table, {keypos, #device.id}]);
        _ ->
            ets:delete_all_objects(iotserv_ets),
            ok
    end,

    %% Открываем DETS таблицу. Создаст файл, если не существует.
    case dets:open_file(iotserv_dets, [{file, DetsFileName}, {keypos, #device.id}]) of
        {ok, _Handle} ->
            ets:delete(iotserv_ets),
            ets:new(iotserv_ets, [set, named_table, {keypos, #device.id}]),
            dets:traverse(iotserv_dets, fun(Item) ->
                ets:insert(iotserv_ets, Item),
                continue
            end),

            case ets:lookup(iotserv_ets, '$id_counter') of
                [] ->
                    InitialCounter = {'$id_counter', 0},
                    ets:insert(iotserv_ets, InitialCounter),
                    dets:insert(iotserv_dets, InitialCounter);
                _ ->
                    ok
            end,

            ok;
        {error, Reason} ->
            {error, {dets_open_failed, Reason}}
    end.

%% @doc Генерирует следующий уникальный ID.
%% Увеличивает счетчик атомарно и сохраняет его на диск.
-spec get_next_id() -> integer().
get_next_id() ->
    NewId = ets:update_counter(iotserv_ets, '$id_counter', 1),
    dets:insert(iotserv_dets, {'$id_counter', NewId}),
    NewId.

%% @doc Добавляет новое устройство.
%% Записывает устройство в ETS и DETS.
%% Если устройство с таким ID уже существует, оно будет перезаписано.
%%
%% @param Device Запись устройства (#device{}).
%% @returns ok | {error, Reason}
-spec add_device(#device{}) -> ok | {error, term()}.
add_device(Device) ->
    ets:insert(iotserv_ets, Device),
    case dets:insert(iotserv_dets, Device) of
        ok -> ok;
        {error, Reason} -> {error, {dets_insert_failed, Reason}}
    end.

%% @doc Удаляет устройство по его ID.
%% Удаляет запись как из ETS, так и из DETS.
%%
%% @param Id ID удаляемого устройства.
%% @returns ok | {error, not_found | Reason}
-spec delete_device(device_id()) -> ok | {error, term()}.
delete_device(Id) ->
    %% ets:delete всегда возвращает true
    ets:delete(iotserv_ets, Id),

    %% dets:delete возвращает ok или {error, Reason}
    case dets:delete(iotserv_dets, Id) of
        ok ->
            ok;
        {error, Reason} ->
            {error, {dets_delete_failed, Reason}}
    end.

%% @doc Ищет устройство по ID.
%% Читает данные из ETS.
%%
%% @param Id ID искомого устройства.
%% @returns {ok, #device{}} | {error, not_found}
-spec lookup_device(device_id()) -> db_result(#device{}).
lookup_device(Id) ->
    case ets:lookup(iotserv_ets, Id) of
        [Device] -> {ok, Device}; %% Найден один элемент
        [] -> {error, not_found}   %% Не найдено
    end.

%% @doc Обновляет существующее устройство.
%% Работает так же, как add_device, перезаписывая запись с тем же ID.
%%
%% @param Device Запись устройства (#device{}) с обновленными данными.
%% @returns ok | {error, Reason}
-spec update_device(#device{}) -> ok | {error, term()}.
update_device(Device) ->
    add_device(Device).

%% @doc Возвращает список всех устройств из ETS.
-spec get_all_devices() -> [#device{}].
get_all_devices() ->
    AllObjects = ets:tab2list(iotserv_ets),
    lists:filter(fun(Obj) -> is_record(Obj, device) end, AllObjects).

%% @doc Закрытие файлов и очистка памяти.
%% (по идее автоматически происходит.
close() ->
    dets:close(iotserv_dets),
    ets:delete(iotserv_ets).
