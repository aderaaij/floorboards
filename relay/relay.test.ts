import { afterAll, beforeEach, describe, expect, test } from "bun:test";
import { CODE_LENGTH, LETTERS, LIMITS, Lobby, makeCode, type Wire } from "./core";
import { serve } from "./bun";

let clock = 0;
const tools = { now: () => clock, random: (n: number) => crypto.getRandomValues(new Uint8Array(n)) };

class Phone implements Wire {
  got: any[] = [];
  open = true;
  send(text: string) {
    if (!this.open) throw new Error("sent to a closed line");
    this.got.push(text[0] === "=" ? text : JSON.parse(text));
  }
  close() {
    if (!this.open) return;
    this.open = false;
    lobby.closed(this); // as a host reports it
  }
  last() {
    return this.got.at(-1);
  }
  kinds() {
    return this.got.map((g) => (typeof g === "string" ? g : g.t));
  }
}

let lobby: Lobby;
const call = (d?: object) => {
  const p = new Phone();
  lobby.connect(p);
  if (d) lobby.receive(p, JSON.stringify(d));
  return p;
};
const pair = () => {
  const a = call({ t: "open" });
  const b = call({ t: "join", code: a.last().code });
  return { a, b, code: a.got[0].code as string, keyA: a.got[0].key as string, keyB: b.got[0].key as string };
};
const hang = (p: Phone) => {
  p.open = false;
  lobby.closed(p);
};

beforeEach(() => {
  clock = 1_000_000;
  lobby = new Lobby(tools);
});

describe("rooms", () => {
  test("a code can be read aloud, and differs every time", () => {
    const codes = new Set(Array.from({ length: 2000 }, () => makeCode(tools)));
    expect(codes.size).toBe(2000);
    for (const c of codes) expect([...c].every((l) => LETTERS.includes(l)) && c.length === CODE_LENGTH).toBe(true);
    expect(LETTERS).not.toMatch(/[01ILO]/);
  });

  test("two players find each other and messages go through unread", () => {
    const { a, b, keyA, keyB } = pair();
    expect(a.kinds()).toEqual(["room", "joined"]);
    expect(b.kinds()).toEqual(["room", "joined"]);
    expect(keyA).not.toBe(keyB);
    lobby.receive(a, "={not json at all");
    lobby.receive(b, "=back");
    expect(b.last()).toBe("={not json at all");
    expect(a.last()).toBe("=back");
  });

  test("a wrong code, a few times, then the line closes", () => {
    const p = call({ t: "join", code: "AAAAAA" });
    expect(p.last()).toEqual({ t: "no", why: "code" });
    expect(p.open).toBe(true);
    for (let i = 1; i < LIMITS.wrongCodes; i++) lobby.receive(p, JSON.stringify({ t: "join", code: "AAAAA" + i }));
    expect(p.open).toBe(false);
  });

  test("a third player is refused, and hears nothing", () => {
    const { a, code } = pair();
    const c = call({ t: "join", code });
    expect(c.last()).toEqual({ t: "no", why: "full" });
    lobby.receive(a, "=secret");
    expect(c.kinds()).toEqual(["no"]);
  });

  test("a full room stays full while one is away: only the key brings somebody back", () => {
    const { a, b, code, keyB } = pair();
    hang(b);
    expect(a.last()).toEqual({ t: "away" });
    expect(call({ t: "join", code }).last().why).toBe("full");
    expect(call({ t: "back", code, key: "0".repeat(32) }).last().why).toBe("code");
    expect(call({ t: "back", code, key: 5 }).last().why).toBe("code");
    const b2 = call({ t: "back", code, key: keyB });
    expect(b2.kinds()).toEqual(["room", "joined"]);
    expect(a.last()).toEqual({ t: "joined" });
    lobby.receive(a, "=hello again");
    expect(b2.last()).toBe("=hello again");
  });

  test("coming back while the old line still hangs replaces it", () => {
    const { a, b, code, keyA } = pair();
    const a2 = call({ t: "back", code, key: keyA });
    expect(a.open).toBe(false);
    lobby.closed(a); // the host reports it later
    lobby.receive(b, "=to the new one");
    expect(a2.last()).toBe("=to the new one");
    expect(b.kinds()).not.toContain("away");
  });

  test("who comes back alone hears that the other is away", () => {
    const { a, b, code, keyA } = pair();
    hang(a);
    hang(b);
    expect(call({ t: "back", code, key: keyA }).kinds()).toEqual(["room", "away"]);
  });

  test("leaving ends the room for both", () => {
    const { a, b, code } = pair();
    lobby.receive(a, JSON.stringify({ t: "leave" }));
    expect(b.last()).toEqual({ t: "gone", why: "left" });
    expect(a.open || b.open).toBe(false);
    expect(lobby.size.rooms).toBe(0);
    expect(call({ t: "join", code }).last().why).toBe("code");
  });
});

describe("limits", () => {
  test("too long, too many, or not text", () => {
    const { a, b } = pair();
    lobby.receive(a, "=" + "x".repeat(LIMITS.text));
    expect(a.last()).toEqual({ t: "no", why: "size" });
    expect(a.open).toBe(false);
    expect(b.kinds()).toEqual(["room", "joined", "away"]);
    for (let i = 0; i < LIMITS.burst + 5 && b.open; i++) lobby.receive(b, "=x");
    expect(b.last()).toEqual({ t: "no", why: "rate" });
    const c = call();
    lobby.receive(c, new Uint8Array(3));
    expect(c.last().why).toBe("bad");
  });

  test("a normal pace is never too much", () => {
    const { a } = pair();
    for (let i = 0; i < 500; i++) {
      clock += 200;
      lobby.receive(a, "=x");
    }
    expect(a.open).toBe(true);
  });

  test("nonsense closes the line and nothing else", () => {
    const { a, b } = pair();
    for (const bad of ["", "{", "null", "[]", "5", '"open"', '{"t":"kick"}', '{"t":["open"]}', "=before a room", '{"t":"__proto__"}']) {
      const p = call();
      lobby.receive(p, bad);
      expect(p.last().why).toBe("bad");
      expect(p.open).toBe(false);
    }
    lobby.receive(a, JSON.stringify({ t: "open" })); // a second room on one line
    expect(a.open).toBe(false);
    expect(b.open).toBe(true);
  });

  test("only so many rooms", () => {
    for (let i = 0; i < LIMITS.rooms; i++) call({ t: "open" });
    expect(call({ t: "open" }).last().why).toBe("busy");
  });
});

describe("time", () => {
  const pass = (ms: number, awake: Phone[] = []) => {
    for (const end = clock + ms; clock < end; ) {
      clock += 5000;
      for (const p of awake) if (p.open) lobby.receive(p, '{"t":"ping"}');
      lobby.tick();
    }
  };

  test("a silent line counts as away, a line that pings does not", () => {
    const { a, b } = pair();
    pass(LIMITS.silence + 5000, [a]);
    expect(b.open).toBe(false);
    expect(a.open).toBe(true);
    expect(a.kinds()).toContain("away");
  });

  test("a kept place runs out", () => {
    const { a, b, code, keyB } = pair();
    hang(b);
    pass(LIMITS.away - 60_000, [a]);
    expect(a.open).toBe(true);
    pass(120_000, [a]);
    expect(a.last()).toEqual({ t: "gone", why: "time" });
    expect(call({ t: "back", code, key: keyB }).last().why).toBe("code");
    expect(lobby.size.rooms).toBe(0);
  });

  test("nobody comes, and nobody ever asks", () => {
    const a = call({ t: "open" });
    const idle = call();
    pass(LIMITS.hello + 5000, [a]);
    expect(idle.open).toBe(false);
    pass(LIMITS.alone, [a]);
    expect(a.last()).toEqual({ t: "gone", why: "time" });
    expect(lobby.size).toEqual({ rooms: 0, connections: 0 });
  });
});

describe("on Bun", () => {
  const relay = serve({ port: 0 });
  afterAll(() => relay.stop());

  const dial = async (first: object) => {
    const ws = new WebSocket(relay.url);
    const got: any[] = [];
    const waiting: ((d: any) => void)[] = [];
    ws.onmessage = (e) => {
      const d = e.data[0] === "=" ? e.data : JSON.parse(e.data);
      const w = waiting.shift();
      w ? w(d) : got.push(d);
    };
    await new Promise((done, fail) => ((ws.onopen = done), (ws.onerror = fail)));
    ws.send(JSON.stringify(first));
    return { ws, next: () => (got.length ? Promise.resolve(got.shift()) : new Promise<any>((r) => waiting.push(r))) };
  };

  test("listens on this computer only", () => expect(relay.url).toStartWith("ws://127.0.0.1:"));

  test("a real pair, a real break, and back", async () => {
    const a = await dial({ t: "open" });
    const room = await a.next();
    const b = await dial({ t: "join", code: room.code });
    const seat = await b.next();
    expect((await a.next()).t).toBe("joined");
    expect((await b.next()).t).toBe("joined");
    a.ws.send("=één");
    expect(await b.next()).toBe("=één");
    b.ws.close();
    expect((await a.next()).t).toBe("away");
    const b2 = await dial({ t: "back", code: room.code, key: seat.key });
    expect((await b2.next()).t).toBe("room");
    expect((await b2.next()).t).toBe("joined");
    expect((await a.next()).t).toBe("joined");
    b2.ws.send(JSON.stringify({ t: "leave" }));
    expect(await a.next()).toEqual({ t: "gone", why: "left" });
  });

  test("the last word can be read before the line closes", async () => {
    const a = await dial({ t: "open" });
    const { code } = await a.next();
    const b = await dial({ t: "join", code });
    await b.next();
    const c = await dial({ t: "join", code });
    expect(await c.next()).toEqual({ t: "no", why: "full" });
    await Bun.sleep(300);
    expect(c.ws.readyState).toBe(WebSocket.OPEN); // a game that reads only once a frame still finds the word
    await new Promise((r) => (c.ws.onclose = r));
  });

  test("something far too big closes the line", async () => {
    const a = await dial({ t: "open" });
    await a.next();
    const closed = new Promise((r) => (a.ws.onclose = r));
    a.ws.send("=" + "x".repeat(LIMITS.text * 5));
    await closed;
  });
});
