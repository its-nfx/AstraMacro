# Как работает Astra Macro

Карта исходников по ревизии `094f9c7`. Ищи имена функций через Ctrl+Shift+F. Номера строк меняются. Главный файл — [submacros/natro_macro.ahk](../submacros/natro_macro.ahk). В нём вместе живут окно, настройки и игровая логика.

## От запуска до поля

```mermaid
flowchart TD
    BAT[START.bat] --> A[AutoHotkey32.exe]
    A --> M[natro_macro.ahk]
    INI[settings/nm_config.ini] <--> M
    M --> UI[MainGui]
    UI -->|Start| S[start]
    F[Горячая клавиша F1 по умолчанию] --> S
    S --> B[background.ahk]
    S --> L[nm_Start]
    L --> P[Следующая задача priorityList]
    P -->|GoGather| G[nm_GoGather]
    P -->|Другие задачи| T[Проверить условия и выполнить]
    T --> P
    G --> R[nm_gotoField]
    R --> H[nm_gather]
    H --> W[nm_createWalk]
    W --> X[AutoHotkey64.exe]
    X --> K[Ввод в Roblox]
    K -->|Изображение окна| B
    B -->|Сообщения Windows| M
    G -->|После завершения сбора и возврата| P
```

Схема показывает обычный путь. Ветки ошибок, паузы и повторного подключения опущены.

1. [START.bat](../START.bat) передаёт главный скрипт комплектному интерпретатору x86. Директива `#Requires` требует AHK v2. `#Include` подключает код в тот же скрипт. `Run` запускает отдельную программу.
2. При инициализации загружаются настройки, маршруты, паттерны и изображения. Кнопка Start вызывает `nm_StartButton`, затем таймер вызывает `start`. Функция `start` готовит запуск, а `nm_Start` выполняет цикл. Это две разные функции.
3. `priorityListNumeric` задаёт порядок элементов `defaultPriorityList`. По умолчанию идут Night → Mondo → Planter → Bugrun → Collect → QuestRotate → Boost → GoGather. Цикл вызывает функцию по собранному имени. Для GoGather это `nm_GoGather()`. Поиск только прямых вызовов пропустит эту связь.
4. `nm_GoGather` выбирает поле и параметры, вызывает `nm_gotoField` и `nm_gather`. Условия выхода включают время, заполнение рюкзака и прерывания. Способ возврата зависит от настроек. За конвертацию отвечает `nm_convert`.
5. `nm_createWalk` формирует текст программы и передаёт его через StdIn новому процессу x64. Проверяй и исходный шаблон, и подставляемые переменные. Пример — [Lines.ahk](../patterns/Lines.ahk) использует reps, size и клавиши направлений.

## Где искать изменение

| Задача | Точки входа | Что можно случайно сломать |
|---|---|---|
| Окно | MainGui.Add, OnEvent, nm_StartButton | Обращения по внутреннему имени StartButton |
| Настройки | IniRead, IniWrite, settings/nm_config.ini | Секции, типы значений и значения по умолчанию |
| Маршрут до объекта | paths/, nm_importPaths, nm_createPath | Имена файлов и параметры маршрута |
| Движение на поле | patterns/, nm_gather, nm_createWalk, [Walk.ahk](../lib/Walk.ahk) | Старые паттерны и режимы движения |
| Распознавание | nm_image_assets/, lib/Gdip_ImageSearch.ahk | Шаблоны игры при замене графики окна |
| Обновление | nm_AutoUpdateHandler, [update.bat](../submacros/update.bat) | Источник релиза и перенос пользовательских файлов |

## Как выбирается время следующего сбора

В [главном скрипте](../submacros/natro_macro.ahk#L11534) перед nm_Collect уже есть TODO про чтение оставшегося времени. Сейчас Wealth Clock, Honey и Treat проверяют разницу с сохранённой отметкой раз в проход по приоритетам. Порог — час, для Blueberry, Strawberry и Coconut — четыре часа, для Glue и Royal Jelly — 22 часа. Условия доступности проверяются отдельно.

В nm_toAnyBooster и nm_toBooster порог обычного бустера — 45 минут. После двух промахов по E отметка сдвигается на 25 минут назад, поэтому этот порог пройдёт примерно через 20 минут. Для Coconut в режиме бустера аналогично остаётся два часа. Дополнительно действует FieldBoosterMins. Это не обещание точного времени прихода.

Вариант для AST-100.4 — проверить чтение таймера на кадрах Wealth Clock, сохранить срок следующей попытки и вернуться в основной цикл. Не ждать у объекта. При неуверенном чтении оставить резервный сценарий. [StatMonitor](../submacros/StatMonitor.ahk#L676) уже распознаёт число мёда, но этот процесс запускается не всегда. Чтение таймера не реализовано и не проверено.

## Отдельные процессы

У каждого процесса свои переменные. Сопоставляй отправителя PostMessage с получателем OnMessage по коду сообщения **и направлению**. Например, 0x5555 в главном процессе обрабатывает nm_backgroundEvent, в фоновом — nm_setState.

- [background.ahk](../submacros/background.ahk) проверяет экран. Пример — nm_backpackPercent. Для расследования раннего возврата проверь также BackpackPercentFiltered и FieldUntilPack в ядре.
- [Heartbeat.ahk](../submacros/Heartbeat.ahk) проверяет связь через 0x5556. При зависании ищи обе стороны обмена.
- [PlanterTimers.ahk](../submacros/PlanterTimers.ahk), [StatMonitor.ahk](../submacros/StatMonitor.ahk) и [Status.ahk](../submacros/Status.ahk) обслуживают отдельные функции. Набор процессов зависит от режима.

Папка settings/ игнорируется Git. В settings/imported/ создаются данные импорта паттернов. Исправляй оригинал в patterns/, затем проверяй повторный импорт в тестовой копии.
