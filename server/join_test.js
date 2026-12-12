// Test helper: joins a relay room, says hi, echoes traffic for 2s, exits 0 on success.
const WebSocket = require("ws");
const code = process.argv[2] || "0000";
const ws = new WebSocket("ws://127.0.0.1:8080");
let ok = false;
ws.on("open", () => ws.send(JSON.stringify({ t: "join", code, name: "NodeBot", char: "ranger" })));
ws.on("message", (m) => {
  const d = JSON.parse(m.toString());
  if (d.t === "room") { ok = true; }
  if (d.t === "room") setTimeout(() => {
    ws.send(JSON.stringify({ t: "msg", to: "all", d: { t: "ev", k: "hello_from_node" } }));
  }, 300);
});
setTimeout(() => { process.exit(ok ? 0 : 1); }, 2500);
