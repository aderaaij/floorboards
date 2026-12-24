// Rooms for two, and passing messages between them. Nothing here knows about Bun, sockets, clocks or the game, so the
// same file can run on another host. Nothing is written down: not the messages, not who sent them, not where from.
//
// What a player says to the relay is JSON with a "t". What is meant for the other player starts with "=" and goes through
// as it is, unread.
//   open                 -> room {code, key}               a new room
//   join {code}          -> room {code, key}               the second player
//   back {code, key}     -> room {code, key}               the same player again, after a lost connection
//   leave                                                  the room is over for both
//   ping                 -> pong
// and from the relay itself:
//   joined               both are here, now or again
//   away                 the other's connection broke; the place is kept for a while
//   gone {why}           the room is over: "left", "time"
//   no {why}             refused, and the connection closes: "code", "full", "size", "rate", "busy", "bad"

export interface Wire {
  send(text: string): void;
  close(): void; // a moment later, so that what was sent last can still be read
}

export interface Tools {
  now(): number; // milliseconds
  random(bytes: number): Uint8Array; // must be fit for secrets
}

export const LIMITS = {
  text: 32 * 1024, // characters in one message
  burst: 40, // messages at once
  perSecond: 8, // and after that
  rooms: 2000,
  wrongCodes: 5, // on one connection
  silence: 40_000, // a player who says nothing for this long, not even ping, is away
  hello: 10_000, // a connection that never asks for a room
  alone: 30 * 60_000, // waiting for somebody to join
  away: 10 * 60_000, // a kept place
  life: 6 * 3600_000, // of a whole room
};

// No 0 O 1 I L: the code is read aloud and typed over.
export const LETTERS = "23456789ABCDEFGHJKMNPQRSTUVWXYZ";
export const CODE_LENGTH = 6;

export function makeCode(tools: Tools): string {
  let code = "";
  while (code.length < CODE_LENGTH)
    for (const b of tools.random(16)) if (b < 248 && code.length < CODE_LENGTH) code += LETTERS[b % 31]; // 248 = 8 * 31
  return code;
}

export function makeKey(tools: Tools): string {
  return [...tools.random(16)].map((b) => b.toString(16).padStart(2, "0")).join("");
}

const say = (wire: Wire | null, t: string, more: object = {}) => wire?.send(JSON.stringify({ t, ...more }));

type Seat = { key: string; wire: Wire | null; since: number };

/** One room. On Cloudflare this would be one Durable Object. */
export class Room {
  seats: Seat[] = [];
  over = false;
  readonly born: number;

  constructor(readonly code: string, private tools: Tools) {
    this.born = tools.now();
  }

  /** A new player. Returns the key to come back with, or null when the room is full. */
  enter(wire: Wire): string | null {
    if (this.over || this.seats.length >= 2) return null;
    const key = makeKey(this.tools);
    this.seats.push({ key, wire, since: this.tools.now() });
    say(wire, "room", { code: this.code, key });
    this.greet();
    return key;
  }

  /** The same player on a new connection. The old one, if it still hangs, is dropped. */
  back(wire: Wire, key: string): boolean {
    const seat = this.seats.find((s) => s.key === key);
    if (this.over || !seat) return false;
    const old = seat.wire;
    seat.wire = wire;
    seat.since = this.tools.now();
    if (old && old !== wire) old.close();
    say(wire, "room", { code: this.code, key });
    this.greet();
    return true;
  }

  private greet() {
    if (this.seats.length < 2) return;
    if (this.seats.every((s) => s.wire)) for (const s of this.seats) say(s.wire, "joined");
    else for (const s of this.seats) say(s.wire, "away");
  }

  pass(from: Wire, text: string) {
    if (this.seats.some((s) => s.wire === from)) for (const s of this.seats) if (s.wire !== from) s.wire?.send(text);
  }

  /** The connection broke. The place is kept. */
  drop(wire: Wire) {
    const seat = this.seats.find((s) => s.wire === wire);
    if (!seat) return;
    seat.wire = null;
    seat.since = this.tools.now();
    for (const s of this.seats) say(s.wire, "away");
  }

  end(why: string, but: Wire | null = null) {
    if (this.over) return;
    this.over = true;
    for (const s of this.seats) {
      if (s.wire !== but) say(s.wire, "gone", { why });
      const w = s.wire;
      s.wire = null;
      w?.close();
    }
  }

  /** Ends the room when its time is up. */
  tick() {
    const now = this.tools.now();
    const gone = this.seats.some((s) => !s.wire && now - s.since > LIMITS.away);
    const alone = this.seats.length < 2 && now - this.born > LIMITS.alone;
    if (gone || alone || now - this.born > LIMITS.life) this.end("time");
  }
}

type Line = { wire: Wire; room: Room | null; heard: number; tokens: number; filled: number; wrong: number };

/** All rooms of one process, and everybody who is connected to it. */
export class Lobby {
  private rooms = new Map<string, Room>();
  private lines = new Map<Wire, Line>();

  constructor(private tools: Tools) {}

  get size() {
    return { rooms: this.rooms.size, connections: this.lines.size };
  }

  connect(wire: Wire) {
    const now = this.tools.now();
    this.lines.set(wire, { wire, room: null, heard: now, tokens: LIMITS.burst, filled: now, wrong: 0 });
  }

  closed(wire: Wire) {
    const line = this.lines.get(wire);
    this.lines.delete(wire);
    line?.room?.drop(wire);
  }

  private refuse(line: Line, why: string) {
    say(line.wire, "no", { why });
    this.closed(line.wire);
    line.wire.close();
  }

  receive(wire: Wire, text: unknown) {
    const line = this.lines.get(wire);
    if (!line) return;
    if (typeof text !== "string") return this.refuse(line, "bad");
    if (text.length > LIMITS.text) return this.refuse(line, "size");
    const now = this.tools.now();
    line.heard = now;
    line.tokens = Math.min(LIMITS.burst, line.tokens + ((now - line.filled) / 1000) * LIMITS.perSecond);
    line.filled = now;
    if (--line.tokens < 0) return this.refuse(line, "rate");
    if (text[0] === "=") return line.room ? line.room.pass(wire, text) : this.refuse(line, "bad");
    let d: any;
    try {
      d = JSON.parse(text);
    } catch {
      return this.refuse(line, "bad");
    }
    this.obey(line, d);
  }

  private obey(line: Line, d: any) {
    const t = d && typeof d === "object" ? d.t : null;
    if (t === "ping") return say(line.wire, "pong");
    if (t === "leave") {
      line.room?.end("left", line.wire);
      this.closed(line.wire);
      line.wire.close();
      return this.sweep();
    }
    if (line.room || (t !== "open" && t !== "join" && t !== "back")) return this.refuse(line, "bad");
    if (t === "open") {
      if (this.rooms.size >= LIMITS.rooms) return this.refuse(line, "busy");
      let code = makeCode(this.tools);
      while (this.rooms.has(code)) code = makeCode(this.tools);
      line.room = new Room(code, this.tools);
      this.rooms.set(code, line.room);
      line.room.enter(line.wire);
      return;
    }
    const room = typeof d.code === "string" && d.code.length === CODE_LENGTH ? this.rooms.get(d.code) : undefined;
    if (!room || room.over) return this.wrong(line);
    if (t === "back") {
      if (typeof d.key !== "string" || !room.seats.some((s) => s.key === d.key)) return this.wrong(line);
      line.room = room;
      room.back(line.wire, d.key);
    } else if (room.seats.length >= 2) this.refuse(line, "full");
    else {
      line.room = room;
      room.enter(line.wire);
    }
  }

  /** A wrong code may be tried again a few times on the same connection. */
  private wrong(line: Line) {
    if (++line.wrong >= LIMITS.wrongCodes) this.refuse(line, "code");
    else say(line.wire, "no", { why: "code" });
  }

  private sweep() {
    for (const [code, room] of this.rooms) if (room.over) this.rooms.delete(code);
  }

  /** Call this every few seconds. */
  tick() {
    const now = this.tools.now();
    for (const line of [...this.lines.values()])
      if (now - line.heard > (line.room ? LIMITS.silence : LIMITS.hello)) {
        this.closed(line.wire);
        line.wire.close();
      }
    for (const room of this.rooms.values()) room.tick();
    this.sweep();
  }
}
