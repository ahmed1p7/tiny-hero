'use strict';
/**
 * Chaos Stone — relay server
 * ==========================
 * A deliberately dumb, reliable WebSocket relay for the "Chaos Stone" mobile
 * co-op game. All game authority lives in the Godot HOST client; this server
 * only does three things:
 *
 *   1. Room bookkeeping — unique random 4-digit codes, max 4 members/room.
 *   2. Message relaying — per-connection ordering preserved, no msg dropped.
 *   3. Liveness — heartbeat pings every 10s, kick after 30s of silence.
 *
 * Protocol (JSON text frames) is documented in README.md.
 * No persistence, no auth — the room code is the only credential.
 */

const crypto = require('crypto');
const WebSocket = require('ws');

// ---------------------------------------------------------------------------
// Configuration (env-overridable so tests can run with a fast heartbeat)
// ---------------------------------------------------------------------------

const PORT = envInt('PORT', 8080);
const HEARTBEAT_INTERVAL_MS = envInt('HEARTBEAT_INTERVAL_MS', 10_000); // ping cadence
const HEARTBEAT_TIMEOUT_MS = envInt('HEARTBEAT_TIMEOUT_MS', 30_000); // silence → kick
const MAX_MEMBERS = 4; // per room, create counts as 1
const NAME_MAX_LEN = 32;

function envInt(name, fallback) {
  const raw = process.env[name];
  if (raw === undefined || raw === '') return fallback;
  const v = Number.parseInt(raw, 10);
  return Number.isFinite(v) && v >= 0 ? v : fallback;
}

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

/** @type {Map<string, Room>} room code -> Room */
const rooms = new Map();

/** @type {Map<string, Client>} client id -> Client */
const clients = new Map();

let nextClientSeq = 0;

// ---------------------------------------------------------------------------
// Room
// ---------------------------------------------------------------------------

class Room {
  /**
   * @param {string} code 4-digit numeric string ("0000".."9999")
   */
  constructor(code) {
    this.code = code;
    this.hostId = null;
    /** @type {Map<string, Client>} insertion order = join order */
    this.members = new Map();
  }

  /** @returns {Client|null} current host, or null if the host already left */
  get host() {
    return this.members.get(this.hostId) || null;
  }

  isFull() {
    return this.members.size >= MAX_MEMBERS;
  }

  add(client, isHost) {
    client.room = this;
    if (isHost) this.hostId = client.id;
    this.members.set(client.id, client);
  }

  /** Snapshot sent in the "room" reply. */
  playersList() {
    return [...this.members.values()].map((c) => ({
      id: c.id,
      name: c.name,
      host: c.id === this.hostId,
    }));
  }

  /** Send a JSON frame to every current member. */
  broadcast(obj) {
    for (const member of this.members.values()) member.send(obj);
  }
}

// ---------------------------------------------------------------------------
// Client
// ---------------------------------------------------------------------------

class Client {
  constructor(ws) {
    this.id = `p${++nextClientSeq}`; // short, unique for this server lifetime
    this.ws = ws;
    this.name = null;
    /** @type {Room|null} */
    this.room = null;
    this.lastSeen = Date.now(); // any inbound frame refreshes this
    clients.set(this.id, this);
  }

  /** Send a JSON object as a single text frame; never throws. */
  send(obj) {
    if (this.ws.readyState !== WebSocket.OPEN) return;
    try {
      this.ws.send(JSON.stringify(obj));
    } catch {
      /* socket died mid-send — its 'close' event handles cleanup */
    }
  }
}

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

/**
 * Unique random 4-digit numeric code ("0000".."9999"), retrying on collision.
 * @returns {string|null} code, or null if all 10k codes are taken.
 */
function allocateCode() {
  for (let i = 0; i < 10_000; i++) {
    const code = String(crypto.randomInt(0, 10_000)).padStart(4, '0');
    if (!rooms.has(code)) return code;
  }
  return null;
}

/** Non-string / empty names fall back to "player"; length is clamped. */
function sanitizeName(name) {
  if (typeof name !== 'string') return 'player';
  const trimmed = name.trim().slice(0, NAME_MAX_LEN);
  return trimmed.length > 0 ? trimmed : 'player';
}

/** Close or terminate a socket without ever throwing. */
function closeSocket(ws, code, reason) {
  try {
    if (ws.readyState === WebSocket.OPEN) ws.close(code, reason);
    else ws.terminate();
  } catch {
    try {
      ws.terminate();
    } catch {
      /* already dead */
    }
  }
}

// ---------------------------------------------------------------------------
// Disconnect / leave logic
// Single source of truth — used by the 'close' event, the "leave" message
// and heartbeat kicks. Idempotent: safe to call twice for the same client.
// ---------------------------------------------------------------------------

function handleLeave(client) {
  clients.delete(client.id);
  const room = client.room;
  if (!room) return;
  client.room = null;

  const wasHost = room.hostId === client.id;
  room.members.delete(client.id);

  if (room.members.size === 0) {
    rooms.delete(room.code); // last one out — room vanishes silently
    return;
  }

  room.broadcast({ t: 'leave', id: client.id });

  if (wasHost) {
    // The host IS the game authority — without a host the room is dead.
    room.broadcast({ t: 'closed', reason: 'host_left' });
    for (const member of room.members.values()) {
      member.room = null; // prevent double-broadcast when 'close' fires below
      closeSocket(member.ws, 1000, 'host_left');
    }
    rooms.delete(room.code);
  }
}

// ---------------------------------------------------------------------------
// Inbound frame handling
// ---------------------------------------------------------------------------

function onFrame(client, raw) {
  client.lastSeen = Date.now(); // any frame (pong or not) counts as liveness

  let msg;
  try {
    msg = JSON.parse(raw.toString());
  } catch {
    return; // malformed JSON → ignore, never crash
  }
  if (!msg || typeof msg !== 'object' || Array.isArray(msg)) return;

  switch (msg.t) {
    case 'create':
      return onCreate(client, msg);
    case 'join':
      return onJoin(client, msg);
    case 'msg':
      return onMsg(client, msg);
    case 'leave':
      return onLeave(client);
    case 'ping':
      return client.send({ t: 'pong' });
    default:
      return; // unknown/missing type → ignore
  }
}

function onCreate(client, msg) {
  if (client.room) return client.send({ t: 'error', msg: 'already_in_room' });

  const code = allocateCode();
  if (!code) return client.send({ t: 'error', msg: 'server_full' });

  const room = new Room(code);
  rooms.set(code, room);
  client.name = sanitizeName(msg.name);
  room.add(client, true); // creator becomes host

  client.send({ t: 'room', code, id: client.id, host: true, players: room.playersList() });
}

function onJoin(client, msg) {
  if (client.room) return client.send({ t: 'error', msg: 'already_in_room' });

  // Lenient on type: accept number 1234 or string "1234".
  const code = String(msg.code ?? '').padStart(4, '0');
  const room = rooms.get(code);
  if (!room) return client.send({ t: 'error', msg: 'room_not_found' });
  if (room.isFull()) return client.send({ t: 'error', msg: 'room_full' });

  client.name = sanitizeName(msg.name);
  room.add(client, false);

  // Joiner's own confirmation goes first, then the room-wide join broadcast
  // (delivered to every member, including the joiner itself).
  client.send({ t: 'room', code, id: client.id, host: false, players: room.playersList() });
  room.broadcast({ t: 'join', id: client.id, name: client.name, host: false });
}

function onMsg(client, msg) {
  const room = client.room;
  if (!room) return client.send({ t: 'error', msg: 'not_in_room' });

  // Payload is relayed verbatim (already JSON-safe since it came from JSON.parse).
  const envelope = { t: 'msg', from: client.id, d: 'd' in msg ? msg.d : null };

  if (msg.to === 'all') {
    // Deterministic rule: "all" = every OTHER member, sender excluded.
    for (const member of room.members.values()) {
      if (member !== client) member.send(envelope);
    }
  } else if (msg.to === 'host') {
    const host = room.host;
    if (host) host.send(envelope);
    else client.send({ t: 'error', msg: 'target_not_found' });
  } else if (typeof msg.to === 'string' && room.members.has(msg.to)) {
    room.members.get(msg.to).send(envelope);
  } else {
    client.send({ t: 'error', msg: 'target_not_found' });
  }
}

function onLeave(client) {
  handleLeave(client); // remove + broadcast leave (+ closed host_left if host)
  closeSocket(client.ws, 1000, 'leave');
}

// ---------------------------------------------------------------------------
// Heartbeat: ping every interval, kick after HEARTBEAT_TIMEOUT_MS of silence
// ---------------------------------------------------------------------------

function heartbeatTick() {
  const now = Date.now();
  for (const client of [...clients.values()]) {
    if (now - client.lastSeen >= HEARTBEAT_TIMEOUT_MS) {
      // terminate() → 'close' event → handleLeave() → leave broadcast.
      try {
        client.ws.terminate();
      } catch {
        /* already gone */
      }
    } else {
      client.send({ t: 'ping' });
    }
  }
}

// ---------------------------------------------------------------------------
// Server wiring
// ---------------------------------------------------------------------------

const wss = new WebSocket.Server({ port: PORT, host: '0.0.0.0' });
const heartbeat = setInterval(heartbeatTick, HEARTBEAT_INTERVAL_MS);

wss.on('listening', () => {
  const addr = wss.address();
  console.log(
    `Chaos Stone relay listening on ws://0.0.0.0:${addr.port} ` +
      `(max ${MAX_MEMBERS}/room, heartbeat ${HEARTBEAT_INTERVAL_MS}ms/${HEARTBEAT_TIMEOUT_MS}ms)`
  );
});

wss.on('connection', (ws) => {
  const client = new Client(ws);
  ws.on('message', (data) => onFrame(client, data));
  ws.on('close', () => handleLeave(client));
  ws.on('error', () => {
    /* transport errors always land in 'close' */
  });
});

wss.on('error', (err) => {
  console.error(`[relay] server error: ${err.message}`);
  process.exit(1);
});

// Graceful shutdown on SIGINT/SIGTERM: close every socket with 1001, then exit.

function shutdown(signal) {
  console.log(`\n[relay] ${signal} — closing all sockets (1001), shutting down`);
  clearInterval(heartbeat);
  for (const client of clients.values()) closeSocket(client.ws, 1001, 'server_shutdown');
  wss.close(() => process.exit(0));
  setTimeout(() => process.exit(0), 1000).unref(); // don't linger on stuck clients
}

process.on('SIGINT', () => shutdown('SIGINT'));
process.on('SIGTERM', () => shutdown('SIGTERM'));
