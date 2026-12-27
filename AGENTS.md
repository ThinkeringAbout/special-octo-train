# AGENTS.md

## Repo layout
- `backend/` — Elixir/Phoenix 1.8 (Bandit), JSON API + Phoenix Channels. In-memory state, no database.
- `frontend/` — Vue 3 + TypeScript + Vite + Pinia + Tailwind v4 + shadcn-vue (`components.json`).
- Backend-specific Phoenix/Elixir rules live in `backend/AGENTS.md`.
- `SPEC.md` — product specification. `plan.md` — working checklist.

## Commands
- One-command dev server from repo root: `yarn dev` (runs `mix phx.server` in `backend/` and `yarn dev` in `frontend/` via `concurrently`).
- Setup once: `yarn install` (root), `cd frontend && yarn install`, `cd backend && mix deps.get`.
- Backend dev server: `cd backend && mix phx.server` (port 4000; `PORT` env is supported).
- Frontend dev server: `cd frontend && yarn dev` (port 5173).
- Backend checks: `cd backend && mix precommit` (`compile --warnings-as-errors`, `deps.unlock --unused`, `format`, `test`). Focused test: `cd backend && mix test test/path_test.exs`.
- Frontend checks: `cd frontend && yarn lint`, `cd frontend && yarn typecheck`, `cd frontend && yarn build`.
- Use Yarn 4; do not add `package-lock.json` or `npm` lockfiles.

## Environment
- Backend: `PORT` (default 4000), `CORS_ORIGINS` (comma-separated; dev defaults `http://localhost:5173,http://127.0.0.1:5173`), production `SECRET_KEY_BASE`, `PHX_HOST`.
- Frontend: `VITE_BACKEND_URL` (default `http://localhost:4000`) is the single source for REST and WS URLs.
- Do not log `player_token` or vote values before reveal.

## Architecture
- Room creation: `POST /api/rooms` (`BackendWeb.RoomController`) → `Backend.Rooms.Supervisor.start_room/1` → `Backend.Rooms.RoomServer` GenServer registered in `Backend.Rooms.Registry` by `room_id`.
- Realtime: socket `/socket`, channel `room:<roomId>` (`BackendWeb.RoomSocket` / `RoomChannel`). Join accepts optional `player_id` + `player_token` for reconnect; ack returns `player_id`, `player_token`, `your_vote`.
- State lives in `RoomState` inside `RoomServer`. Public payloads mask `vote` in `voting`; `cards_revealed`/`revealed` contains real votes. `player_token` is never serialized into room payloads.
- Lifecycle: disconnect marks player `online: false` and starts a 60s grace timer; reconnect restores the same player without consuming the 8-player limit. Empty rooms stop after 30 minutes via `Supervisor.stop_room/1`.
- Channel events: `room_state`, `player_joined`, `player_presence`, `player_voted`, `cards_revealed`, `voting_reset`, `player_left`. Errors are `%{reason: "<code>"}`.
- Frontend stores (`src/state/use*Store.ts`) are Pinia setup stores; JSON keys are snake_case. `@` aliases `src/`.
- Frontend socket identity: server `player_id`/`player_token` stored per room in `localStorage` under `poker_room_<roomId>`; `useRoomStore.me` and `myCurrentVote` use the server player ID.
- Presets are string arrays. Built-ins: Fibonacci `0,1,2,3,5,8,13,21,34,55,89` and powers of two `0,1,2,4,8,16,32,64`; custom presets live in `localStorage` key `presets`.

## Contracts to preserve
- `POST /api/rooms` returns `201` with `room_id`, `display_name`, `preset`, `invite_url`; validation errors are `422` with `{error: {code, message, details}}`; malformed JSON is `400`.
- `reveal_cards` and `reset_voting` reply `:ok`; `submit_vote` replies `{:ok, %{your_vote: ...}}`.
- `submit_vote` accepts only values from the room preset or `nil`.
- No host/role restrictions: any joined player can reveal/reset, but the sender must be a joined player.

## Verification notes
- `mix precommit` reformats files and may touch line endings; check the diff.
- `yarn lint` ignores `dist/`, `node_modules/`, `.yarn/`, and `public/` and allows single-word shadcn component names under `src/components/ui/`.
