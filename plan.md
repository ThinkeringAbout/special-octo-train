# План работ по SPEC.md

Основа: `SPEC.md` v0.1. Порядок работ: backend-контракт → frontend → UX/инструменты → финальная проверка. Так клиент сразу строится под финальные join ack, события и коды ошибок.

## Статус выполнения

Легенда: `[ ]` — не начато, `[~]` — в работе или заблокировано (причина рядом), `[x]` — выполнено и проверено.

**Текущий этап:** Этап 5 — финальная ручная проверка  
**Прогресс:** 36 из 37 задач выполнено, 1 в работе, 0 не начато

### Этап 0

- [x] 0.1 Зафиксировать REST/WS-протокол и коды ошибок по разделу 7 `SPEC.md`
- [x] 0.2 Распределить ответственность между `RoomState`, `RoomServer`, `RoomChannel`, `RoomController`
- [x] 0.3 Зафиксировать baseline: падающий `room_channel_test.exs` и успешный `yarn build`

### Этап 1. Backend: домен и REST

- [x] 1.1 `RoomState`: структура, публичная сериализация, скрытие `player_token`
- [x] 1.2 Валидация `display_name`/`preset`, дефолтный Fibonacci, переходы состояний
- [x] 1.3 `RoomController.create/2`: `201`, `400`, `422`, `500`, уникальность `room_id`
- [x] 1.4 Тесты `RoomState` и `RoomController`

### Этап 2. Backend: игроки, реконнект, жизненный цикл, канал

- [x] 2.1 `RoomServer.join_player/2`: имя, лимит 8, токены, реконнект
- [x] 2.2 `RoomServer.submit_vote/3`: строгая валидация голоса, смена и отмена
- [x] 2.3 `RoomServer`: `reveal_cards`/`reset_voting` с проверкой переходов
- [x] 2.4 Grace-период 60 секунд и защита от устаревших таймеров
- [x] 2.5 Очистка пустой комнаты через 30 минут и `Supervisor.stop_room/1`
- [x] 2.6 События таймеров и безопасный `terminate`
- [x] 2.7 `RoomChannel.join`: ack с токенами, коды ошибок, назначения socket
- [x] 2.8 `RoomChannel.submit_vote`: `bad_payload`, ack и broadcast без голоса
- [x] 2.9 `RoomChannel`: reveal/reset с `{:reply, :ok, socket}`
- [x] 2.10 `RoomChannel.terminate`, стабильные коды ошибок, отсутствие секретов в логах
- [x] 2.11 Тесты `RoomServer`
- [x] 2.12 Тесты `RoomChannel`, зелёный `mix precommit`

### Этап 3. Frontend: подключение, идентичность, состояние комнаты

- [x] 3.1 Вынести backend URL в `VITE_BACKEND_URL`, REST и WS
- [x] 3.2 Типы и сторы: серверный `player_id`, токены по комнате, `me`/`myCurrentVote`
- [x] 3.3 `useSocketStore`: join по токену, reconnect, все события, ошибки и таймауты
- [x] 3.4 Страницы: создание комнаты на `/`, join/rejoin, реакция на смену `roomId`, ошибки
- [x] 3.5 Проверка сценариев комнаты: приватность, reveal/reset, refresh, лимит 8 — backend-тесты + UI smoke (создание, join, голос, refresh, reveal/reset)

### Этап 4. Should-требования, запуск и чистка

- [x] 4.1 Пресеты: trim, уникальность, лимиты, стабильные `id`
- [x] 4.2 UI: прогресс голосования, копирование ссылки, offline-индикация
- [x] 4.3 Корневой `yarn dev` для одновременного запуска backend и frontend — проверено: frontend 200, backend 201, CORS preflight 204
- [x] 4.4 Чистка репозитория: один Yarn 4, удаление лишних файлов и зависимостей, scripts, документация — `lint`, `typecheck`, `build` проходят

### Этап 5. Финальная проверка

- [x] 5.1 `cd backend && mix precommit`
- [x] 5.2 `cd frontend && yarn build` и `yarn dev` из корня
- [~] 5.3 Ручной сценарий из раздела проверки (10 пунктов) — проверены создание комнаты, 2 игрока, голос, refresh, reveal/reset, несуществующая комната; осталось проверить UI при недоступном backend, рестарте backend и смене `roomId`

### Этап 6. Визуальный редизайн и шрифты

- [x] 6.1 Тёплая палитра и базовые токены светлой/тёмной темы
- [x] 6.2 Локальные шрифты Golos Text + Unbounded и типографика
- [x] 6.3 Header, фон и общая оболочка приложения
- [x] 6.4 Главная страница: hero, форма и превью пресета
- [x] 6.5 Комната: стол, игроки, карты, прогресс и состояния
- [x] 6.6 Модалки, light/dark проверка, lint/typecheck/build

## Дополнительные требования к плану

1. **Запуск всего проекта одной командой**
   - В корне репозитория добавить `package.json` с Yarn 4 и скриптом `yarn dev`.
   - `yarn dev` запускает одновременно:
     - backend: `mix phx.server` (порт из `PORT`, по умолчанию 4000);
     - frontend: `yarn dev` в `frontend/` (порт 5173).
   - Использовать `concurrently` в root-зависимостях; при Ctrl+C/завершении одного процесса останавливать оба.
   - Ошибки запуска backend/frontend должны быть видны в общем терминале.
   - Первичная установка зависимостей: `yarn install` в корне (frontend-зависимости устанавливаются отдельно согласно выбранной схеме workspace/скрипта).
   - Зафиксировать команду в `README.md` и `AGENTS.md`; ручной запуск двух терминалов больше не является обязательным.
   - Критерий: из чистого терминала в корне `yarn dev` поднимает оба сервера, open `http://localhost:5173` работает, Ctrl+C останавливает оба процесса.

2. **Создание комнаты на фронтенде**
   - Основной сценарий — форма на `/`:
     - поле названия комнаты (trim, 1–64);
     - выбор встроенного или кастомного пресета;
     - кнопка «Создать комнату».
   - Кнопка отправляет `POST /api/rooms` с `display_name` и снимком `preset`, показывает загрузку и блокируется на время запроса.
   - Успех → переход на `/room/:id`; ошибка API → понятное сообщение рядом с формой, без перехода.
   - Создание комнаты через `curl`/консоль не входит в пользовательский сценарий и не требуется для проверки MVP.

## Этап 0. Подготовка и фиксация контракта

- Зафиксировать протокол из раздела 7 `SPEC.md`: REST-ответы, коды join/handle_in, payload’ы событий.
- Распределить ответственность:
  - `RoomState` — чистые переходы, валидация, сериализация;
  - `RoomServer` — состояние, таймеры, бизнес-операции;
  - `RoomChannel` — только транспорт, join/reply/broadcast;
  - `RoomController` — REST-валидация и ответы.
- Зафиксировать baseline: `cd backend && mix test` падает на устаревшем `room_channel_test.exs`; `cd frontend && yarn build` должен собираться до изменений.

## Этап 1. Backend: доменная модель, валидация, REST

Файлы: `backend/lib/backend/rooms/room_state.ex`, `backend/lib/backend_web/controllers/room_controller.ex`.

1. Переписать `RoomState`:
   - поля `id`, `display_name`, `preset`, `state`, `players`, `created_at`;
   - убрать мёртвые `name` и `creator`;
   - игрок хранит `id`, `name`, `vote`, `has_voted`, `online`, `joined_at`, `player_token`;
   - `player_token` никогда не сериализуется в публичные payload’ы и не логируется.
2. Вынести чистые функции:
   - `display_name`: trim, 1–64;
   - `preset`: массив 2–20 уникальных строк, каждая 1–8 символов после trim;
   - дефолтный Fibonacci: `["0","1","2","3","5","8","13","21","34","55","89"]`;
   - `public_state/1` — в `voting` все `vote: nil`; `revealed_state/1` — с голосами;
   - переходы только `:voting -> :revealed` и `:revealed -> :voting`.
3. `RoomController.create/2`:
   - принимать `display_name` и необязательный `preset`;
   - возвращать `201` с `room_id`, `display_name`, `preset`, `invite_url`;
   - `422` с `{error: {code, message, details}}`;
   - `400` на некорректный/отсутствующий JSON;
   - `500` `{error: {code: "internal_error", message: ...}}` при сбое запуска;
   - проверять уникальность `room_id` при генерации.
4. Тесты `RoomState` и `RoomController`: границы имени/пресета, дефолтный пресет, формы `400/422/500`, `201`.

**Результат:** backend создаёт комнату с предсказуемым REST-контрактом и не пропускает невалидные данные.

## Этап 2. Backend: игроки, реконнект, жизненный цикл, канал

Файлы: `room_server.ex`, `supervisor.ex`, `room_channel.ex`, `room_socket.ex`, `endpoint.ex`.

### RoomServer

- `join_player/2`:
  - новый игрок: trim имени 1–32, лимит 8, генерация `player_id` и криптослучайного `player_token`;
  - реконнект по `player_id` + `player_token`: сохранение имени и голоса, `online: true`, без дубля;
  - ошибки: `invalid_name`, `room_full`, `invalid_token`, `player_not_found`;
  - лимит 8 включает offline-игроков в grace-периоде; реконнект лимит не расходует.
- `submit_vote/3`:
  - принимать только значение из `preset` комнаты (строгое сравнение строк) или `nil`;
  - обновлять `vote` и `has_voted`;
  - ошибки: `bad_payload`, `invalid_vote`, `invalid_state`, `player_not_found`.
- `reveal_cards/1` разрешён только из `:voting`, `reset_voting/1` — только из `:revealed`.
- Grace-период:
  - при disconnect игрок остаётся в комнате с `online: false`;
  - через 60 секунд удаление и событие `player_left`;
  - реконнект отменяет таймер;
  - устаревшие таймеры игнорируются по поколению/connection ref, чтобы старый канал не выставил `online: false` новому подключению.
- Очистка комнаты:
  - 30-минутный таймер запускается при создании пустой комнаты и после ухода последнего игрока;
  - join отменяет таймер;
  - перед остановкой повторная проверка, что комната всё ещё пуста;
  - остановка через `Supervisor.stop_room/1`; child spec `restart: :temporary`, чтобы таймерная остановка не перезапускала комнату.
- События таймеров (`player_presence`, `player_left`) отправлять через `Endpoint.broadcast`/PubSub, чтобы они работали без живого канала.
- `terminate` безопасен, если комната уже остановлена.

### RoomChannel

- `join`:
  - проверять комнату через Registry;
  - вызывать `join_player`;
  - ack: `%{player_id, player_token, your_vote}`;
  - ошибки: `invalid_name`, `room_not_found`, `room_full`, `invalid_token`, `player_not_found`;
  - сохранять в socket `room_id`, `player_id`, `connection_ref`.
- `submit_vote`:
  - полный набор clause’ов, включая отсутствие `value` → `bad_payload`;
  - ack `%{your_vote: ...}`;
  - broadcast `player_voted` только с `player_id` и `has_voted`, без значения голоса.
- `reveal_cards` / `reset_voting`:
  - проверять joined-игрока и состояние;
  - broadcast `cards_revealed` / `voting_reset`;
  - возвращать `{:reply, :ok, socket}`.
- `terminate`:
  - вызывать `handle_disconnect`, не удаляя игрока сразу;
  - не падать, если комнаты уже нет.
- Вернуть стабильные коды ошибок вместо `inspect(reason)`.
- Логи без `player_token` и значений голосов до reveal.

### Тесты backend

- `RoomServer`: лимит 8, валидация голоса, смена/отмена голоса, reveal/reset, недопустимые переходы, маскировка голосов, реконнект, grace-таймер, очистка комнаты, удаление последнего игрока.
- `RoomChannel`: новый join, реконнект, ошибки, ack всех событий, отсутствие утечки чужих голосов во всех broadcast до reveal.
- Таймеры проверять управляемым сообщением/настраиваемым интервалом, без `Process.sleep`.
- Заменить сломанный `room_channel_test.exs` реальными тестами.
- Критерий: `cd backend && mix precommit` зелёный.

## Этап 3. Frontend: подключение, идентичность, состояние комнаты

1. Конфигурация backend URL:
   - `src/lib/backend.ts` или аналог;
   - `VITE_BACKEND_URL` → REST URL и `ws(s)://.../socket`;
   - убрать `http://localhost:4000` из `indexPage.vue` и `useSocketStore.ts`.
2. Типы и сторы:
   - `RoomState.preset` — только `string[]`;
   - убрать локальный `player_${Date.now()}` как идентификатор игрока;
   - `useUserStore` хранит только имя;
   - `player_id` и `player_token` хранить по комнате: `poker_room_<roomId>` в `localStorage`;
   - `useRoomStore`: `me` и `myCurrentVote` по серверному `player_id`.
3. `useSocketStore`:
   - join с `player_name` + сохранёнными `player_id`/`player_token`;
   - на join ack сохранять токены и `your_vote`;
   - при `invalid_token`/`player_not_found` очищать токены и при необходимости повторять join как новый игрок;
   - обрабатывать `room_state`, `player_joined`, `player_presence`, `player_voted`, `cards_revealed`, `voting_reset`, `player_left`;
   - учитывать, что в `voting` чужие `vote` равны `null`;
   - добавить таймаут push’ей и обработку ошибок канала;
   - убрать глобальный редирект на `/` из `onError`;
   - при reconnect переиспользовать токены, не создавать нового игрока.
4. Страницы:
   - `indexPage.vue`: форма создания комнаты на фронте — название, выбор пресета, отправка `POST /api/rooms`, загрузка, блокировка кнопки, inline-ошибка, переход на `/room/:id`;
   - `roomPage.vue`: join по имени/токену, ошибка join не теряется при редиректе (notice-store/query), `watch` на `route.params.id` с перезапуском join;
   - при уходе с комнаты корректно выходить из канала;
   - голос: блокировка во время запроса, откат локального выбора при ошибке, синхронизация по ack;
   - reveal/reset: блокировка кнопки, показ ошибок.

**Критерий:** два игрока видят только `has_voted`; reveal показывает значения; reset очищает голоса; refresh сохраняет игрока и голос; комнату можно создать с главной страницы без консоли.

## Этап 4. Should-требования, запуск одной командой и чистка

1. Пресеты:
   - `usePresets.ts`: trim, удаление пустых, уникальность, лимиты, валидация длины;
   - исправить парсинг кастомного пресета в `presetCreateModal.vue`;
   - стабильные `id` вместо `useId()` в computed/key;
   - в комнату отправлять снимок массива строк.
2. UI:
   - прогресс «проголосовало N из M»;
   - копирование абсолютного invite URL;
   - индикация offline-игроков;
   - сообщения об ошибках для всех действий.
3. Запуск всего проекта одной командой:
   - корневой `package.json`, Yarn 4, `concurrently`;
   - скрипт `yarn dev` для backend + frontend;
   - корректная остановка дочерних процессов и вывод ошибок в общий терминал;
   - обновить `README.md` и `AGENTS.md`.
4. Репозиторий:
   - оставить один Yarn 4;
   - удалить `package-lock.json`, `socket.io-client`, лишние Yarn-артефакты;
   - добавить scripts `lint`, `typecheck`;
   - обновить документацию по env и командам.

## Этап 5. Финальная проверка

Команды:

```bash
cd backend && mix precommit
cd frontend && yarn build
yarn dev   # из корня, проверка запуска всего проекта
```

Ручной сценарий:

1. `yarn dev` из корня поднимает backend и frontend; Ctrl+C останавливает оба.
2. На `/` создаётся комната через форму: название + пресет → переход на `/room/:id`.
3. Вход по имени; два игрока: голоса скрыты, `has_voted` виден.
4. Reveal показывает значения, reset очищает.
5. Refresh второго игрока — тот же игрок, голос сохранён.
6. Третий игрок сверх лимита 8 получает ошибку.
7. Несуществующая комната и недоступный backend дают понятную ошибку.
8. Рестарт backend — комната не найдена.
9. Смена `roomId` без пересоздания компонента запускает новый join.
10. `PORT`, `CORS_ORIGINS`, `VITE_BACKEND_URL` меняются без правки исходников.

## Зависимости и риски

- Не начинать frontend-этап до фиксации join ack, payload’ов событий и кодов ошибок.
- Главный риск — таймеры и реконнект: устаревшие сообщения должны игнорироваться по поколению; иначе возможны ложные `online: false` и удаление активного игрока.
- Остановка комнаты таймером согласуется с `DynamicSupervisor`: без `restart: :temporary` комната перезапустится после остановки.
- Приватность голосов проверять тестами всех broadcast payload’ов, а не только UI.
- `yarn dev` должен работать на Windows и Unix-подобных системах; пути и запуск дочерних процессов не должны зависеть от глобально установленных утилит кроме Elixir/Mix и Yarn 4.

## Вне рамок MVP

- Роли и хост: `reveal_cards`/`reset_voting` доступны любому joined-игроку.
- База данных, история раундов, восстановление комнат после рестарта backend.
- Jira/Linear, чат, мульти-нода, rate limiting, i18n, CI, фронтенд-автотесты, мобильная адаптация.
