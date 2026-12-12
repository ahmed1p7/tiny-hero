'use strict';
/**
 * Automated protocol test for the Chaos Stone relay.
 *
 * Boots relay.js on a random port (PORT=0) with a fast heartbeat, then drives
 * real WebSocket clients (the `ws` package) through every protocol feature.
 * Prints one PASS line per check; exits 0 only if everything passed.
 */

const { spawn } = require('child_process');
const path = require('path');
const WebSocket = require('ws');

// Fast heartbeat so test #11 (kick after silence) runs in <1s.
const HB_INTERVAL_MS = 100;
const HB_TIMEOUT_MS = 500;

// ---------------------------------------------------------------------------
// Tiny helpers
// ---------------------------------------------------------------------------

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

function assert(cond, message) {
  if (!cond) throw new Error(message || 'assertion failed');
}

const passed = [];
function pass(name) {
  console.log(`PASS ${name}`);
  passed.push(name);
}

/** Wraps one ws client socket with a pollable message queue. */
class TestClient {
  /**
   * @param {import('ws').WebSocket} ws
   * @param {{autoPong?: boolean}} opts autoPong answers server {"t":"ping"}
   *   frames like a real game client, keeping the connection warm. The
   *   heartbeat-kick test (#11) connects with autoPong:false to stay silent.
   */
  constructor(ws, { autoPong = true } = {}) {
    this.ws = ws;
    this.msgs = [];
    /** @type {{code:number, reason:string}|null} filled by the 'close' event */
    this.closed = null;
    ws.on('message', (data) => {
      let msg = null;
      try {
        msg = JSON.parse(data.toString());
      } catch {
        /* non-JSON frame from server — ignore on the client side too */
      }
      if (msg && autoPong && msg.t === 'ping') {
        ws.send('{"t":"pong"}'); // any frame refreshes server-side liveness
        return; // server pings are housekeeping, not part of assertions
      }
      if (msg) this.msgs.push(msg);
    });
    ws.on('close', (code, reason) => {
      this.closed = { code, reason: reason ? reason.toString() : '' };
    });
    ws.on('error', () => {
      /* expected on kicks — surfaced through 'close' */
    });
  }

  send(obj) {
    this.ws.send(typeof obj === 'string' ? obj : JSON.stringify(obj));
  }

  /** Pull the first queued message matching `pred` (or null). */
  take(pred) {
    const i = this.msgs.findIndex(pred);
    return i === -1 ? null : this.msgs.splice(i, 1)[0];
  }

  async waitFor(pred, what, timeout = 2000) {
    const t0 = Date.now();
    while (Date.now() - t0 < timeout) {
      const m = this.take(pred);
      if (m) return m;
      await sleep(10);
    }
    throw new Error(`timeout waiting for ${what}`);
  }

  /** Assert nothing matching `pred` arrives within `ms`. */
  async expectNone(pred, what, ms = 250) {
    const t0 = Date.now();
    while (Date.now() - t0 < ms) {
      const m = this.take(pred);
      if (m) throw new Error(`unexpected ${what}: ${JSON.stringify(m)}`);
      await sleep(20);
    }
  }
}

function connect(url, opts = {}) {
  return new Promise((resolve, reject) => {
    const ws = new WebSocket(url);
    ws.once('open', () => resolve(new TestClient(ws, opts)));
    ws.once('error', reject);
  });
}

function waitClose(client, timeout = 2000) {
  return new Promise((resolve, reject) => {
    const t0 = Date.now();
    (function poll() {
      if (client.closed) return resolve(client.closed);
      if (Date.now() - t0 > timeout) return reject(new Error('timeout waiting for socket close'));
      setTimeout(poll, 10);
    })();
  });
}

// ---------------------------------------------------------------------------
// Relay bootstrap (child process, random port, fast heartbeat)
// ---------------------------------------------------------------------------

let child = null;

function startRelay() {
  return new Promise((resolve, reject) => {
    child = spawn(process.execPath, [path.join(__dirname, 'relay.js')], {
      cwd: __dirname,
      env: {
        ...process.env,
        PORT: '0', // kernel-assigned random port
        HEARTBEAT_INTERVAL_MS: String(HB_INTERVAL_MS),
        HEARTBEAT_TIMEOUT_MS: String(HB_TIMEOUT_MS),
      },
      stdio: ['ignore', 'pipe', 'pipe'],
    });

    let buf = '';
    const timer = setTimeout(
      () => reject(new Error('relay did not start listening within 5s')),
      5000
    );
    child.stdout.on('data', (chunk) => {
      const text = chunk.toString();
      process.stdout.write(`[relay] ${text}`);
      buf += text;
      const m = buf.match(/listening on ws:\/\/[\d.]+:(\d+)/);
      if (m) {
        clearTimeout(timer);
        resolve(`ws://127.0.0.1:${m[1]}`);
      }
    });
    child.stderr.on('data', (d) => process.stderr.write(`[relay stderr] ${d}`));
    child.on('error', reject);
    child.on('exit', (code, signal) => {
      reject(new Error(`relay exited early (code=${code}, signal=${signal})`));
    });
  });
}

// ---------------------------------------------------------------------------
// The 11 protocol checks (+1 shutdown bonus)
// ---------------------------------------------------------------------------

async function main() {
  const url = await startRelay();

  // 1. create → room with 4-digit code, players length 1, host true --------
  const A = await connect(url);
  A.send({ t: 'create', name: 'Ahmed' });
  const roomA = await A.waitFor((m) => m.t === 'room', 'create → room reply');
  assert(/^\d{4}$/.test(roomA.code), `code is not 4 digits: "${roomA.code}"`);
  assert(roomA.host === true, 'creator must be host');
  assert(Array.isArray(roomA.players) && roomA.players.length === 1, 'players.length must be 1');
  assert(
    roomA.players[0].id === roomA.id && roomA.players[0].name === 'Ahmed' && roomA.players[0].host === true,
    `bad players entry: ${JSON.stringify(roomA.players)}`
  );
  assert(typeof roomA.id === 'string' && roomA.id.length > 0, 'missing clientId');
  pass('1. create → 4-digit code, host:true, players length 1');

  const code = roomA.code;

  // 2. second client joins → both see join broadcast, players length 2 ------
  const B = await connect(url);
  B.send({ t: 'join', code, name: 'Sara' });
  const roomB = await B.waitFor((m) => m.t === 'room', 'join → room reply');
  assert(roomB.code === code && roomB.host === false, 'join reply has wrong code/host');
  assert(roomB.players.length === 2, `players.length must be 2, got ${roomB.players.length}`);
  const joinSeenByA = await A.waitFor((m) => m.t === 'join', 'A sees join broadcast');
  assert(joinSeenByA.id === roomB.id && joinSeenByA.name === 'Sara' && joinSeenByA.host === false,
    `bad join broadcast: ${JSON.stringify(joinSeenByA)}`);
  const joinSeenByB = await B.waitFor((m) => m.t === 'join', 'B sees join broadcast');
  assert(joinSeenByB.id === roomB.id, 'joiner must also see the join broadcast');
  pass('2. join → both clients see join broadcast, players length 2');

  // 3. 3rd + 4th join fill the room; 5th → error room_full -----------------
  const C = await connect(url);
  C.send({ t: 'join', code, name: 'Omar' });
  const roomC = await C.waitFor((m) => m.t === 'room', '3rd join reply');
  assert(roomC.players.length === 3, `players.length must be 3, got ${roomC.players.length}`);
  const D = await connect(url);
  D.send({ t: 'join', code, name: 'Lina' });
  const roomD = await D.waitFor((m) => m.t === 'room', '4th join reply');
  assert(roomD.players.length === 4, `players.length must be 4, got ${roomD.players.length}`);
  assert(roomD.players[0].host === true && roomD.players[1].host === false, 'host flags wrong in players');
  const E = await connect(url);
  E.send({ t: 'join', code, name: 'Fifth' });
  const errE = await E.waitFor((m) => m.t === 'error', '5th join error');
  assert(errE.msg === 'room_full', `expected room_full, got "${errE.msg}"`);
  E.ws.close();
  pass('3. 3rd+4th join fill the room, 5th join → error room_full');

  // 4. msg "all" from a non-host → other 3 get it, sender doesn't ----------
  B.send({ t: 'msg', to: 'all', d: { hi: 1 } });
  for (const [cl, label] of [[A, 'A'], [C, 'C'], [D, 'D']]) {
    const m = await cl.waitFor((m) => m.t === 'msg', `msg "all" → ${label}`);
    assert(m.from === roomB.id, `wrong from for ${label}: ${m.from}`);
    assert(m.d && m.d.hi === 1, `wrong payload for ${label}: ${JSON.stringify(m.d)}`);
  }
  await B.expectNone((m) => m.t === 'msg', '"all" echo back to sender');
  pass('4. msg "all" → other 3 members receive it with correct "from"');

  // 5. msg "host" reaches only host; msg <clientId> reaches only that client -
  B.send({ t: 'msg', to: 'host', d: 'to-host' });
  const toHost = await A.waitFor((m) => m.t === 'msg', 'msg → host');
  assert(toHost.from === roomB.id && toHost.d === 'to-host', 'bad host relay');
  await C.expectNone((m) => m.t === 'msg', '"host" message leaking to C');
  await D.expectNone((m) => m.t === 'msg', '"host" message leaking to D');
  await B.expectNone((m) => m.t === 'msg', '"host" message echoing to sender');

  A.send({ t: 'msg', to: roomC.id, d: { n: 42 } });
  const direct = await C.waitFor((m) => m.t === 'msg', 'msg → specific clientId');
  assert(direct.from === roomA.id && direct.d.n === 42, 'bad direct relay');
  await B.expectNone((m) => m.t === 'msg', 'direct message leaking to B');
  await D.expectNone((m) => m.t === 'msg', 'direct message leaking to D');
  pass('5. msg "host" reaches only host; msg <clientId> reaches only that client');

  // 6. host sends msg "all" → 3 clients receive, no self-echo --------------
  A.send({ t: 'msg', to: 'all', d: 'host-broadcast' });
  for (const cl of [B, C, D]) {
    const m = await cl.waitFor((m) => m.t === 'msg', 'host msg "all"');
    assert(m.from === roomA.id && m.d === 'host-broadcast', 'bad host broadcast relay');
  }
  await A.expectNone((m) => m.t === 'msg', 'host self-echo on "all"');
  pass('6. host msg "all" → 3 clients receive, host gets no echo');

  // 7. duplicate join/create on the same socket → already_in_room ----------
  B.send({ t: 'join', code, name: 'Sara2' });
  const dupB = await B.waitFor((m) => m.t === 'error', 'duplicate join error');
  assert(dupB.msg === 'already_in_room', `expected already_in_room, got "${dupB.msg}"`);
  A.send({ t: 'create', name: 'Ahmed2' });
  const dupA = await A.waitFor((m) => m.t === 'error', 'duplicate create error');
  assert(dupA.msg === 'already_in_room', `expected already_in_room, got "${dupA.msg}"`);
  pass('7. duplicate join/create on same socket → error already_in_room');

  // 8. non-host leaves → others get leave broadcast -------------------------
  D.send({ t: 'leave' });
  for (const cl of [A, B, C]) {
    const m = await cl.waitFor((m) => m.t === 'leave', 'leave broadcast');
    assert(m.id === roomD.id, `leave id must be ${roomD.id}, got ${m.id}`);
  }
  const closedD = await waitClose(D);
  assert(closedD.code === 1000, `leaving socket should close with 1000, got ${closedD.code}`);
  pass('8. non-host leave → others get leave broadcast');

  // 9. host leaves → remaining get closed host_left, sockets close --------
  A.send({ t: 'leave' });
  for (const cl of [B, C]) {
    const m = await cl.waitFor((m) => m.t === 'leave', 'host leave broadcast');
    assert(m.id === roomA.id, `leave id must be ${roomA.id}, got ${m.id}`);
    const closed = await cl.waitFor((m) => m.t === 'closed', 'closed host_left');
    assert(closed.reason === 'host_left', `reason must be host_left, got "${closed.reason}"`);
  }
  for (const cl of [B, C]) {
    const closed = await waitClose(cl);
    assert(closed.code === 1000, `remaining socket should close with 1000, got ${closed.code}`);
  }
  pass('9. host leave → remaining get closed host_left, sockets close');

  // 10. malformed frames don't kill the server ------------------------------
  const F = await connect(url);
  F.send('this is not json {{{'); // non-JSON text
  F.send('{"t":'); // truncated JSON
  F.ws.send(Buffer.from([0xde, 0xad, 0xbe, 0xff])); // binary garbage
  F.send({ t: 'join', code: '0000', name: 'Ghost' }); // no rooms exist now
  const notFound = await F.waitFor((m) => m.t === 'error', 'room_not_found');
  assert(notFound.msg === 'room_not_found', `expected room_not_found, got "${notFound.msg}"`);
  F.send({ t: 'ping' });
  await F.waitFor((m) => m.t === 'pong', 'pong after garbage');
  F.send({ t: 'create', name: 'Healthy' });
  const roomF = await F.waitFor((m) => m.t === 'room', 'create after garbage');
  assert(/^\d{4}$/.test(roomF.code), 'relay must still allocate rooms after malformed frames');
  pass('10. malformed frames ignored — server alive, valid msg still works');

  // 11. heartbeat kick: silent client gets terminated -----------------------
  const G = await connect(url, { autoPong: false }); // never sends anything at all
  const closedG = await waitClose(G, 3000);
  assert(closedG.code !== undefined, 'silent client must be kicked');
  pass(`11. heartbeat kick: silent client terminated after timeout (close code ${closedG.code})`);

  // 12. bonus: graceful shutdown closes sockets with 1001 and exits cleanly --
  const H = await connect(url);
  const exited = new Promise((resolve) => child.once('exit', resolve));
  child.kill('SIGTERM');
  const closedH = await waitClose(H);
  assert(closedH.code === 1001, `shutdown close code must be 1001, got ${closedH.code}`);
  const exitCode = await exited; // 'exit' resolves with the exit code
  assert(exitCode === 0, `relay should exit 0 on SIGTERM, got ${exitCode}`);
  pass('12. SIGTERM → sockets closed with 1001, relay exits 0');

  console.log(`\nALL TESTS PASSED (${passed.length} checks) — relay protocol OK`);
  process.exit(0);
}

// Global watchdog: never hang forever.
setTimeout(() => {
  console.error('FAIL: global test timeout (30s)');
  if (child) child.kill('SIGKILL');
  process.exit(1);
}, 30_000).unref();

main().catch((err) => {
  console.error(`\nFAIL: ${err && err.message}`);
  console.error(err && err.stack);
  if (child) {
    try {
      child.kill('SIGKILL');
    } catch {
      /* already gone */
    }
  }
  process.exit(1);
});
