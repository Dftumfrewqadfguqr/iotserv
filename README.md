# IoT Server (iotserv)

OTP-приложение для управления базой данных IoT-устройств.
Реализовано с использованием `gen_server`, `ETS`, `DETS` и `jsx`.

**Изменения в версии 0.2.0:**
*   Реализована автогенерация ID (клиент не передает ID вручную).
*   Добавлена фильтрация служебных записей базы данных.

## Структура проекта

*   **src/** - Исходный код Erlang.
*   **priv/** - Конфигурационные файлы (config.json) и файлы БД.
*   **rebar.config** - Конфигурация сборки и зависимостей.

## Требования

*   Erlang/OTP 24+
*   Rebar3

## Сборка и Запуск

1.  Скомпилировать проект и скачать зависимости:
    ```bash
    rebar3 compile
    ```

2.  Запустить интерактивную оболочку (Shell):
    ```bash
    rebar3 shell
    ```

## Конфигурация

Путь к файлу DETS задается в `priv/config.json`:
```json
{
    "dets_path": "iotserv_db.dets"
}
```

# API Функции

* **iotserv:add**(Name, Address, Temp, Metrics) -> {ok, Id} - Добавить устройство.

* **iotserv:delete**(Id) -> ok | {error, Reason} - Удалить устройство.

* **iotserv:change**(Id, Param, Value) -> ok | {error, Reason} - Изменить параметр (temperature, metrics и др.).

* **iotserv:lookup**(Id) -> {ok, Device} | {error, not_found} - Найти устройство по ID.

* **iotserv:get_all**() -> [Device] - Вывести список всех устройств.

# Результаты тестирования (Shell)

Ниже приведен лог работы с сервером из консоли rebar3 shell.
```
1> iotserv:add("r1", "L1C1", 20, [{work_time, 12000}]).
ok
2> iotserv:add("r2", "L1C2", 22, [{work_time, 15000}]).
ok
3> iotserv:get_all().
[{device,1,"r1","L1C1",20,[{work_time,12000}]},
 {device,2,"r2","L1C2",22,[{work_time,15000}]}]
4> iotserv:change(1, temperature, 25).
ok
5> iotserv:change(1, metrics, [{work_time, 20000}]).
ok
6> iotserv:get_all().
[{device,1,"r1","L1C1",25,[{work_time,20000}]},
 {device,2,"r2","L1C2",22,[{work_time,15000}]}]
7> iotserv:delete(2).
ok
8> iotserv:lookup(1).
{ok,{device,1,"r1","L1C1",25,[{work_time,20000}]}}
9> exit(whereis(iotserv), kill).
=SUPERVISOR REPORT==== 24-Dec-2025::18:30:39.486957 ===
    supervisor: {local,iotserv_sup}
    errorContext: child_terminated
    reason: killed
    offender: [{pid,<0.174.0>},
               {id,iotserv},
               {mfargs,{iotserv,start_link,[]}},
               {restart_type,permanent},
               {significant,false},
               {shutdown,2000},
               {child_type,worker}]

true
10> whereis(iotserv).
<0.192.0>
11> iotserv:get_all().
[{device,1,"r1","L1C1",25,[{work_time,20000}]}]
```
