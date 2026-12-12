# Chaos Stone Relay

A zero-friction WebSocket relay server for **Chaos Stone** (Godot 4.3 mobile co-op).
The server is intentionally **dumb**: all game authority lives in the Godot *host*
client. The relay only manages rooms, relays messages in order, and kicks dead
connections. No persistence, no auth — the room code is the only credential.

- **Runtime:** Node.js 18+ (tested on Node 20/24)
- **Deps:** only [`ws`](https://www.npmjs.com/package/ws) ^8.x
- **Port:** `PORT` env var, default `8080`
- **Engine:** `server/relay.js` · **Tests:** `server/test.js`

---

## Run it / طريقة التشغيل

### Local (English)

```bash
cd server
npm install
npm start          # listens on ws://0.0.0.0:8080
PORT=9000 npm start   # custom port
```

Run the automated protocol test (boots the relay on a random port, 12 checks):

```bash
npm test
```

### Local (العربية)

```bash
cd server
npm install
npm start              # الخادم يستمع على ws://0.0.0.0:8080
PORT=9000 npm start    # لتغيير المنفذ
npm test                # تشغيل الاختبارات
```

### Docker

```bash
cd server
docker compose up --build -d      # ws://localhost:8080
docker compose logs -f            # watch it
# or without compose:
docker build -t chaos-stone-relay . && docker run -p 8080:8080 chaos-stone-relay
```

**دوكر (العربية):** `docker compose up --build -d` ثم اتصل بـ `ws://localhost:8080`.
لإيقاف الخدمة: `docker compose down`.

### Cloud

Deploy the `server/` folder to any Node host with **WebSocket support**
(Fly.io, Render, Railway, Koyeb, a VPS with the Dockerfile…). Most platforms
inject `PORT` automatically; otherwise set it (default `8080`). The relay has
no state on disk, so restarts/redeploys are safe (players just reconnect).

**السحابة (العربية):** انشر مجلد `server/` على أي استضافة تدعم Node.js و
WebSocket، وحدّد متغير `PORT` (الافتراضي 8080). لا توجد قاعدة بيانات، لذا
إعادة تشغيل الخادم آمنة.

---

## Protocol (JSON text frames)

Every frame is a single JSON object. `code` is a 4-digit numeric string
(`"0000"`–`"9999"`), `id` is the server-assigned client id.

### Client → server

| Send | Meaning / reply |
|---|---|
| `{"t":"create","name":"Ahmed"}` | Creates a room with a unique random 4-digit code. Creator becomes host. Server replies `{"t":"room","code":"1234","id":"<clientId>","host":true,"players":[{id,name,host}]}` |
| `{"t":"join","code":"1234","name":"Sara"}` | Joins that room. Server replies `{"t":"room","code","id","host":false,"players":[...]}`. On failure: `{"t":"error","msg":"room_not_found"}` or `"room_full"`. |
| `{"t":"msg","to":"all"\|"host"\|"<clientId>","d":<any JSON>}` | Relayed as `{"t":"msg","from":"<senderId>","d":<same payload>}` to the targets. Deterministic routing: `"all"` = every **other** member (sender excluded). `"host"` = the host only. `<clientId>` = that member only. |
| `{"t":"leave"}` | Graceful exit: server removes you, broadcasts `leave`, closes your socket (code 1000). |
| `{"t":"ping"}` | Server replies `{"t":"pong"}`. |

### Server → client (spontaneous)

| Frame | When |
|---|---|
| `{"t":"join","id","name","host":false}` | Broadcast to every member of the room (including the joiner, right after the joiner's `room` reply) when someone joins. |
| `{"t":"leave","id"}` | Broadcast to remaining members when someone leaves (graceful `leave`, dropped socket, or heartbeat kick). |
| `{"t":"closed","reason":"host_left"}` | Sent to all remaining members when the **host** leaves, then their sockets are closed (code 1000). The room is gone. |
| `{"t":"error","msg"}` | `room_not_found` · `room_full` · `already_in_room` · plus `not_in_room` / `target_not_found` for bad `msg` routing, `server_full` if all 10k codes are taken. |

### Rules

- **Max 4 members per room** (`create` counts as 1). A 5th join gets `room_full`.
- **Codes** are unique, random 4 digits; collisions are retried.
- **Heartbeat:** the server sends `{"t":"ping"}` to every client every **10s**.
  If **no frame at all** is received from a client for **30s**, the socket is
  terminated and a `leave` is broadcast (host kick ⇒ `closed host_left` like any host departure). A client
  may keep the link warm by answering pings with `{"t":"pong"}` — any frame counts.
- **Host authority is client-side.** The server never inspects `d` payloads; it
  relays every valid `msg` in per-connection order (WebSocket ordering).
- **Malformed input is ignored** (bad JSON, missing fields, unknown `t`) — the
  server never crashes on garbage frames.
- **Names:** non-string/empty names fall back to `"player"`; clamped to 32 chars.
- **Graceful shutdown** on `SIGINT`/`SIGTERM`: all sockets closed with code **1001**.

### Environment variables

| Var | Default | Purpose |
|---|---|---|
| `PORT` | `8080` | Listen port (`0` = random, for tests) |
| `HEARTBEAT_INTERVAL_MS` | `10000` | Ping cadence |
| `HEARTBEAT_TIMEOUT_MS` | `30000` | Silence window before kick |

---

## Example session (Godot `WebSocketPeer` pseudocode)

```gdscript
# Host
send_text('{"t":"create","name":"Ahmed"}')      # → {"t":"room","code":"1234",...}
# Share code "1234" with friends, then:
send_text('{"t":"msg","to":"all","d":{"spawn":"goblin","x":4,"y":7}}')
# Everyone else receives:
# {"t":"msg","from":"<hostId>","d":{"spawn":"goblin","x":4,"y":7}}

# Client
send_text('{"t":"join","code":"1234","name":"Sara"}')
send_text('{"t":"msg","to":"host","d":{"input":"attack"}}')
```
