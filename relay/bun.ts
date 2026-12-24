// The relay on Bun: sockets in, sockets out. Everything else is in core.ts.
import { Lobby, LIMITS, type Wire } from "./core";

// Some clients, Godot's among them, throw away what they have not read yet when the connection closes. So the last word gets
// a moment to be read, and a polite client hangs up by itself.
const GOODBYE = 1000;

export type Options = { host?: string; port?: number; connections?: number };

/** Listens on this computer only, unless another host is given. Port 0 picks a free one. */
export function serve({ host = "127.0.0.1", port = 8787, connections = 4000 }: Options = {}) {
  const lobby = new Lobby({ now: () => Date.now(), random: (n) => crypto.getRandomValues(new Uint8Array(n)) });
  const server = Bun.serve<{ wire: Wire | null }>({
    hostname: host,
    port,
    fetch(request, server) {
      if (lobby.size.connections >= connections) return new Response("busy", { status: 503 });
      if (server.upgrade(request, { data: { wire: null } })) return;
      return new Response("A relay for a hiding game. It speaks WebSocket.\n");
    },
    websocket: {
      maxPayloadLength: LIMITS.text * 4, // bytes; core.ts counts characters
      backpressureLimit: 1024 * 1024,
      closeOnBackpressureLimit: true,
      idleTimeout: 60,
      open(ws) {
        ws.data.wire = { send: (text) => void ws.send(text), close: () => void setTimeout(() => ws.close(), GOODBYE) };
        lobby.connect(ws.data.wire);
      },
      message(ws, text) {
        lobby.receive(ws.data.wire!, text);
      },
      close(ws) {
        lobby.closed(ws.data.wire!);
      },
    },
  });
  const timer = setInterval(() => lobby.tick(), 5000);
  return {
    url: `ws://${host}:${server.port}`,
    lobby,
    stop() {
      clearInterval(timer);
      server.stop(true);
    },
  };
}

if (import.meta.main) {
  const option = (name: string) => process.argv.find((a) => a.startsWith(`--${name}=`))?.slice(name.length + 3);
  const port = Number(option("port") ?? 8787);
  if (!Number.isInteger(port) || port < 0 || port > 65535) throw new Error("--port must be a number up to 65535");
  const relay = serve({ host: option("host"), port });
  console.log(`Relay on ${relay.url}`);
}
