# Two players: the duel

## Changes to the contract
All of it is built and tested (rules/duel/, VERSION 1). The numbers are settled: 44 minutes to build, 24 to search.
- **SearchState.here and SearchBook.here are "" at the start**: the searcher stands in the yard and sees both places. The first walk is free, every later one
  costs `Duel.WALK`. While building, y.here is "barrel" from the start, and walking is free until the first job is done.
- **aim "line"** (stab, dig): the tile at the edge of the grid where the line begins: at [0, y] from the left, [16, y] from the right, [x, 0] from above.
  aim "tile" (knock, prise) is a stave: at [0, y] or [8, y], y 1..10. aim "column" (rod, chop): at [x, 0], x 3..5. aim "side" (cart): at "left" or "right".
  aim "none" (pour, dog): at null. `Duel.aims(book, place_id, method) -> Array` lists every `at` that is possible now.
- **Actions**: {method, place, at}; {method: "walk", place}; {method: "give_up"}. Only in the place where the searcher is.
- **Replies** always have all eight keys. When ok is false, text says why, nothing changed, and it is not in the history. outside is that of the
  place where the searcher now is. clues: is "wine", "dry" (a space with air), "wood", "clear" (the rod went through, wine or air); "hay", "loose", "hollow",
  "wood", "soft" (loose hay or a hollow somewhere on this line, he cannot tell which tile).
- **film**: knock {is}; rod {depth: rows it went down, end: "floor"|"wood"|"you"}; pour {got: tiles, 0..10}; prise {wood: tiles}; chop {wood};
  stab {length, soft, end: "hay"|"wood"|"out"|"you"}; dog {level: 0..2, side: ""|"left"|"right"}; dig {length, soft, wood}; cart {soft, wood}.
  When found, film also has at: [x, y], the tile of the hider that was touched or seen.
- **Outside of the barrel**: {place, seen, open: [[x, y]] above the wine and in sight, surface: [[x, y, quarters full 1..4]], walls: [[x, y]] bare ones, hoses: [[x, y]] bare ones}
- **Outside of the haystack**: {place, seen, hay: [[x, y, 0 untouched | 1 a little disturbed | 2 clearly]] every tile on the outside, open: [[x, y]] where hay is missing in plain
  sight, boards: [[x, y]], heap: [tiles left, right] hay at the foot, carts: [times left, right], holes: [[x, y]] the lines stabbed so far, as in at}
  seen is true when the hider is in plain sight. Then the search is over before it starts: found, with all minutes left.
- **SearchBook**: `SearchBook.begin(outsides)` (place to outside) and `book.add(action, reply)` return a new book, or **null when the message cannot be true** (treat that as
  a broken connection). They read everything strictly, so hand them the parsed JSON as it is. Fields: minutes_left, minutes_total, here, found, over, cough,
  first (the outsides at the start), outsides (by now), known {place: {Vector2i: is}}, history [{action, reply}].
- **SearchState** also has book. For the ready message send `s.book.first` as outsides. s.actions is the number of actions done.
- **Duel.verify(jobs_text, salt, commitment, history, outsides)**: give book.first as outsides, or a false first picture goes unnoticed. yard is as it was built.
- **Duel.hidden(y) -> {ok, reason}**: is the hider out of sight now? Warn before "ready" when not. **YardState.place()** is the GameState of the place where the player is.
- Moves that lead nowhere new are struck from y.jobs, so it can get shorter after a move.

Read DESIGN-3D.md, DESIGN-BARREL.md and DESIGN-HAYSTACK.md first. Single player must keep working exactly as it does now.

## The idea to test
**One yard, several hiding places. The hider may build in all of them and hides in one. The searcher has too little time for everything, and
may be poking around in the wrong place.** Work in a place where nobody hides is bait. Every search action gives a clue, also when it finds nobody.

## A match
1. **Build.** Each player gets the same untouched yard and builds. 2. **Search.** Each searches the other's yard. 3. **Reveal.** Everything is cut open and both
searches are replayed. The searcher who found the other with the most minutes left wins; found beats not found; equal is a draw.
Then another match, if they like.
- **On two computers** both build at the same time, and then both search at the same time, so nobody waits long. There are no turns between them.
- **On one computer** the steps go one after another: A builds, B builds, B searches A's yard, A searches B's yard, reveal. A card
  covers the screen whenever it changes hands, and nothing secret may be seen or heard before the next player presses the button.

## The yard
The first version has the **barrel** and the **haystack**. The code takes any list of places; the well joins when its search has real choices.
- One budget of building minutes for the whole yard. **44 minutes.** Walking to another place costs 2; before the first job it is free. You hide where you are when the time is up or when you say
  you are ready. To leave a place you have to be able to get out, and you leave it as it is, with nobody inside.
- The hider sees the searcher's methods, their prices and the searcher's budget. Not where he will use them: there is no list and no preview.
- Nothing in either place needs somebody inside to stay up, so any place can be left and gone back to. The way out leads through loose hay, walls and boards
  of your own. Hay in the arms stays at the foot of the stack, on the side where you came out.

## The search
Step by step: look, act, get a clue, choose again. **24 minutes** for the whole yard. Walking costs 2, the first walk is free. The searcher sees
only the outside: never the cutaway.
| Place | Free look | Methods (minutes) |
|---|---|---|
| Barrel | the open hatch: how high the wine stands (to a quarter of a row), bare walls, hoses | knock on a stave 1 (wine, wood or hollow); rod 2; pour ten tiles 3; prise out a stave and feel three tiles in, through walls 6; chop down a column 7 |
| Haystack | the outside: hay untouched, a little disturbed or clearly so, gaps, bare boards, hay at the foot | stab 2, four packed tiles deep; dog 2; dig eight tiles in 5; cart away three columns 5, twice a side at most |
- A stab tells how many tiles gave way, not which. Digging and carting show every tile they pass.
- **The dog smells every closed hollow the hider dug, whether they are in it or not.** So it asks "is there anything in here?", and can be fooled with a hollow.
  Strong up to 10, weak up to 20, else it yawns.
- Digging leaves the line loose, for later stabs and for the dog. The cart may bring hay down; on the hider, it finds them. Prising and chopping change nothing.
- Hitting wood is a **clue**, not a catch. So are a hollow, a dry patch, a scent. The player is found when touched, or seen.
- Actions change the place for the next one, as in single player.
- The minutes of the search use up the hider's air in a sealed room: four a tile, so six tiles last the whole search. When it is gone the hider coughs: the searcher learns which place, no more.
- The searcher has a **notebook**: the same grid as the hider's, filled in only with what was learned, and room for their own marks.
- The search ends when the hider is found, the budget is gone, or the searcher gives up.

## Balance: what was measured
Simulated players on 12600 random yards, ../research/duel-sim (sim/yards.gd makes the yards with the real rules, yard.ts plays). Four searchers: **random**;
one that **follows the traces**, the most disturbed place first; a **fixed plan**, the best for all yards together; and a **reasoning** one that knows 4000 other yards
and weighs each action by what it may find and tell per minute. After every round both sides adapt: hiders move to what was missed, and the searcher learns that.
Found in %, mean of three runs, each with 1500 hiders tested:
| Round | Random | Traces | Plan | Reasoning | of those in the hay | in the barrel | without bait | with bait | Hiders in the hay |
|---|---|---|---|---|---|---|---|---|---|
| 0 | 25 | 67 | 49 | 89 (88-90) | 92 | 84 | 94 | 83 | 63 |
| 1 | 22 | 52 | 55 | 77 (75-78) | 78 | 75 | 86 | 67 | 55 |
| 2 | 20 | 41 | 36 | 68 (63-70) | 71 | 64 | 82 | 57 | 51 |
| 3 | 18 | 29 | 36 | 58 (57-58) | 59 | 57 | 73 | 50 | 47 |
| 4 | 17 | 22 | 30 | 50 (47-52) | 37 | 62 | 57 | 48 | 46 |
| 5 | 17 | 19 | 27 | 41 (34-45) | 30 | 52 | 40 | 42 | 50 |

- **The best searcher finds about half of the good hiders** (rounds 3 and 4), but it does not settle there: hiders who know exactly what a searcher has learned keep
  slipping away. Hiders who take the first thing that comes to mind are nearly always found.
- **Bait pays.** The same 1354 hiders, met by the same searcher: found 81.5% with their work in the other place, 98.5% without it. In the barrel 68 against 98, in the
  haystack 87 against 99. A whole empty room or tunnel helps most, a few loose walls or tufts least. It betrayed hardly anybody (0.5%). The twin without bait has
  its minutes left over, and an untouched place gives away that nobody is in it, which is probably most of the gain.
  Once both sides have adapted (round 5), hiders with and without bait are found about equally often.
- **The haystack** alone gave too much away, and bait only partly mended it (96 against 99) as long as the fork went six deep. At four it does.
  Hiding all kinds of disturbance behind one mark changed little, so the marks still have two strengths.
- No place, seat or plan wins: the hay keeps 42 to 55% of the hiders from round 2 on, no seat more than 8%, the best fixed plan finds 23 to 39%. All nine methods
  get used; the dog and the cart least.
- A match in the simulation is 17 to 19 jobs, and 3 to 9 search actions. How long that takes people has not been measured.

What this does not show: how people play. The searcher's idea of a yard comes from the same generator as the yards. The simulation ignores that digging loosens hay for later
stabs. Once hiders have adapted, following the traces is hardly better than chance (round 5).

## What the tests prove (tests/test_duel_yard.gd, test_duel_search.gd)
- 442 hiders moved to another seat or place in the same yard: 41977 answers, the same byte for byte until somebody is touched, seen or out of air.
- 750 pairs of yards that differ in one hidden tile: whoever does not come near it gets the same answers. The pour, the dog and the cart depend on the whole place, and are left out there.
- 6000 random and damaged job lists: accepted only when a second, separate reading finds them legal. 2616 damaged replies refused; the 129 that could
  have been true are for verify, which catches every false reply, another salt, another hideout and a false first picture.
- Everything survives a round through JSON. act takes under 1 ms, check and search_check under 0.2 ms.

What shows, and is meant to: a cough tells the place; hay in the arms lies on the side of the stack where the hider is.

## Secrets
**The hideout never leaves its owner's computer before the reveal.** The owner's computer answers each action with a small reply. At the start of the search the owner
sends a commitment (SHA-256 of a random salt, 16 bytes or more, and the list of jobs), and at the reveal the salt and the jobs. The other computer replays the jobs through
the rules, and checks the commitment and every reply. What arrives from the other player is untrusted: JSON only, sizes limited, every field checked, jobs judged by
Place.check. Never ConfigFile, str_to_var, bytes_to_var_with_objects or load() on it. Unknown job numbers, -1 included, are refused.

## Contract: res://rules/duel/ (pure, no nodes, no clock, no randomness; the caller supplies the salt)
    class_name YardState (RefCounted, immutable like GameState)
        places: Dictionary[String, GameState]; here: String; minutes_left, minutes_total: float; jobs: Array[PackedInt32Array]   # everything done, in order
    class_name Duel (static)
        const PLACES: Array[String]; const VERSION: int             # raise VERSION when rules or numbers change; both players need the same
        new_yard() -> YardState
        check(y, job, at) / apply(y, job, at)                       # in the place where the player is; as in Place
        walk_check(y, to) -> {ok, cost, reason} / walk(y, to) -> YardState
        encode_jobs(y) -> String / replay_jobs(text) -> YardState   # null for anything not entirely legal; short enough to send
        commitment(y, salt) -> String
        methods(place_id) -> Array[Dictionary]                      # {method: String, name, price, aim: "tile"|"column"|"line"|"side"|"none", hint}
        begin_search(y) -> SearchState
    class_name SearchState (owner's side, SECRET)
        minutes_left; here; actions; found; over; yard (as it is by now)
    Duel.outside(s, place_id) -> Dictionary                         # what can be seen from outside now; plain JSON values only
    Duel.search_check(book, action) -> {ok, cost, reason}           # from the searcher's side, without secrets
    Duel.act(s, action) -> {state: SearchState, reply: Dictionary}  # action: {method, place, at: [x, y] or side}. walk and give_up are actions too
        reply: {ok, minutes_left, clues: [{at: [x, y], is: "wine"|"dry"|"wood"|"hay"|"loose"|"hollow"|...}], text, outside, found, cough: place or "", film: small values for the picture}
    class_name SearchBook (searcher's side): built ONLY from outside() and replies. begin(outsides) / add(action, reply); known tiles per place, minutes_left, here, history
    Duel.verify(jobs_text, salt, commitment, history) -> {ok, reason, yard}
A test must prove that two yards that look the same from outside and answer the same give byte for byte the same outside() and replies: nothing leaks.

## Contract: views, res://scripts/duel/
    class_name OutsideView (Node3D), with BarrelOutside and HaystackOutside: a place as the searcher sees it, not sliced open. Knows only the book.
        open(place_id, rig, audio) / show_book(book) / aim_under(mouse, method) -> Variant / hover(method, aim, ok) / play_action(action, reply) (await until done) / close()
    The hider's side and the reveal use the existing PlaceViews.

## Contract: talking, res://scripts/duel/net/
    class_name DuelLink: signals message(d: Dictionary), joined, left(reason); send(d). LocalLink for one computer, SocketLink (WebSocket through a relay) for two.
    Messages: hello {version, yard, name?, signs?}, sign {what}, ready {commitment, outsides}, act {n, action}, reply {n, reply}, reveal {salt, jobs}, again, bye.
    The relay only passes messages between two players in a room with a short code. It keeps nothing and knows no rules.
**Names and noises came after the first version, and VERSION is still 1**, because the rules did not change. Copies of the first version skip fields in the hello that they
do not know, and hang up on messages that they do not know. So the name and the list of noises are optional fields of the hello, and a sign goes only to a copy that listed it.
Old and new copies can play each other; the old one is "the other player" and hears nothing. tests/duel_seat_v1.gd is the old seat, kept to prove it.
- A name is 14 letters, cleaned on arrival by DuelGuard.name_of (digits, space, ' - . and the Latin letters that our fonts have, with their accents), shown as plain text, and fixed at the first hello. A name with a letter of another script, or one that looks like You, Player 1 or Player 2, is no name at all.
- sign: "knock", "whistle" or "laugh", with exactly those three fields. Three at once, one more every 4 seconds, 40 a match. The sender keeps to it, and the listener drops what is over it.
  An unknown one, or one before the hello, ends the match like every strange message. They are sent by a player's click only, never by the game, so they say nothing about the match.

## What the players see around the rules
- **Changing hands on one computer**: everything of the last player is removed and the sound is off before the card is drawn. The card shows who may look, and who may not. After the button it counts to
  three, and only then is the next yard made. The menu stops the count. Behind the card is a drawn night (DuelNight) that covers everything and is the same in every match. Whoever has the computer already is told to keep it.
- **Menu and settings** are those of the single player: its boards, and SettingsPanel.
- **What they bring**: the methods as pictures, folded away after the first match. Pointing at one shows the shape of its reach from one side after another, over all the places it could be used. It does not say what it would find in general, but every single check that would find the hider as the hideout is now
  (DuelWeak tries them all on the hider's own yard, a little in every frame) says so on its card, once in the picture for the cheap ones, and in the question before "Stay here". That is worked out on the hider's
  screen, sent to nobody, and wiped with the rest when the computer changes hands.
- **An answer**: the act, a breath of half a second that is the same whatever the answer is, then the picture, the words and a new line in the notebook.
- **Waiting on two computers**: a player can go back to their own hideout. It shows the yard as it was built. Nothing on that screen, in its sounds or in its times follows from what the other one does
  there: DuelSeat does not even tell the screen about it.
- **The reveal** (DuelStory, RevealMarks) is worked out from the yard and the history. The nearest miss within three tiles, and the find, are told slowly. "Setting: calm" leaves out the close-ups.
- **Awards** (DuelAwards) are worked out from the same two records, with their proof. At most three, at most two for one player. Both computers give the same ones. tests/test_duel_awards.gd works every one out once more from the yard and the answers alone. No awards when the check fails.
- **The score** counts matches between the same two names on one computer until the game is closed, and matches in one room on two.
