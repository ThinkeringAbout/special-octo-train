# Poker Vue

Веб-приложение для planning poker: комната, пресет карт, голосование, раскрытие результатов и новый раунд. Состояние комнат хранится в памяти backend.

## Требования

- Elixir 1.15+ и Erlang/OTP
- Node.js и Yarn 4 (версия закреплена в `frontend/.yarn/releases/`)
- Backend-зависимости ставятся через Mix, frontend-зависимости — через Yarn

## Быстрый старт

Один раз установить зависимости:

```bash
yarn install
cd frontend && yarn install
cd ../backend && mix deps.get
```

Запустить backend и frontend одной командой из корня репозитория:

```bash
yarn dev
```

- Frontend: http://localhost:5173
- Backend: http://localhost:4000

Остановка — `Ctrl+C`.

Комната создаётся на главной странице: название + пресет → карточка комнаты. После ввода имени игрок автоматически подключается к комнате.

## Конфигурация

Backend:

| Переменная | По умолчанию | Назначение |
|---|---|---|
| `PORT` | `4000` | HTTP-порт |
| `CORS_ORIGINS` | `http://localhost:5173,http://127.0.0.1:5173` | Разрешённые origin через запятую |
| `SECRET_KEY_BASE` | — | Обязательно для production |
| `PHX_HOST` | `example.com` | Хост production |

Frontend:

| Переменная | По умолчанию | Назначение |
|---|---|---|
| `VITE_BACKEND_URL` | `http://localhost:4000` | Базовый URL REST и WebSocket |

Пример для `frontend/.env.local`:

```env
VITE_BACKEND_URL=http://localhost:4000
```

## Проверки

```bash
cd backend && mix precommit
cd frontend && yarn lint
cd frontend && yarn typecheck
cd frontend && yarn build
```

## Структура

- `backend/` — Elixir/Phoenix 1.8, JSON API и Phoenix Channels, состояние в `GenServer` без БД.
- `frontend/` — Vue 3, TypeScript, Vite, Pinia, Tailwind CSS v4.
- `plan.md` — план работ и статус выполнения.

## Ограничения MVP

- Нет регистрации, аккаунтов, ролей и хоста.
- После рестарта backend комнаты и голоса теряются.
- Раскрывать карты и запускать новый раунд может любой участник комнаты.
