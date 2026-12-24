# The relay

Two copies of the game cannot reach each other directly: both sit behind a router. They both connect to this relay, which
puts them in a room with a short code and passes their messages on. It knows rooms and messages, not the game: what the
players send each other is never read, kept or logged. The hideouts are safe from it until the reveal, because the game
itself does not send them before that.

    bun test                          # the tests
    bun bun.ts                        # on ws://127.0.0.1:8787, for this computer only
    bun bun.ts --port=9000
    bun bun.ts --host=0.0.0.0         # for other computers too. Not the default on purpose

Then start the game with `-- --relay=ws://127.0.0.1:8787`, or type that address on its screen for two computers.

- `core.ts`: rooms, codes, limits. No sockets, no Bun, no clock of its own.
- `bun.ts`: the thin layer that joins it to Bun's WebSockets.

## What it promises
- A room is for two. Who has the code first has the second place. A place is kept for 10 minutes after a lost connection, and
  only the secret key that came with it opens it again.
- Codes have 6 characters out of 31, without 0 O 1 I L: about 890 million. Five wrong ones and the connection closes.
- One message is at most 32 KB. 40 at once, and after that 8 a second. 2000 rooms, 4000 connections.
- Rooms disappear: when a player leaves, 10 minutes after one is lost, 30 minutes when nobody comes, and always after 6 hours.
- A line is closed a second after the last word on it, because Godot throws away what it has not read when a line closes.
  Another host has to do the same.
- Everything is in memory. A restart ends all rooms. No names, no addresses, no log.

## What hosting it would take
Nothing is hosted yet. For play over the internet it needs an address that starts with `wss://`, so a host with a certificate.
- **A small server or container** (Fly.io, a VPS, a computer at home): run `bun bun.ts --host=0.0.0.0` behind something that does
  TLS, such as Caddy. One process: rooms are not shared between two. Behind a proxy, let it pass WebSocket upgrades.
- **Cloudflare Workers with Durable Objects**: one object per room, with `Room` from `core.ts` in it and the code as its name.
  `Lobby` is not needed then; its limits per connection have to move into the object. To write: a Worker of about a hundred
  lines that makes the code and hands the socket to the object, keys and times in the object's storage so that it can sleep, and an alarm
  in place of `tick`. A Cloudflare account is needed; check what plan and limits apply at that time.
- Whatever the host, limit connections per address there (the relay itself keeps no addresses, so it cannot), and turn off its
  request log if nothing about the players should be kept.

Then put the address in `SocketLink.RELAY` in `godot/scripts/duel/net/socket_link.gd`.
