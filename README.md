# Floorboards

A puzzle game about hiding, and about staying calm. A patrol is coming. You have a few minutes to make a hiding place, and then you sit still and find out whether it was good enough.

![A kitchen, cut open. A polite officer kneels at the window; three people lie still under the floor](docs/farmhouse.jpg)

## Places

- **The well.** Dig sideways, and mind the air.
- **The barrel.** You and the wine have to share it.
- **The haystack.** Whatever you disturb, somebody will notice.
- **The horse.** Nobody ordered a wooden horse. They take it home anyway.
- **The farmhouse.** You are the farmer. Three people lie under your kitchen floor, and an officer comes to talk.

There is also a duel for **two players** on one computer: both hide, and then both search.

| | |
|---|---|
| ![The barrel, cut open, with a rod coming down](docs/barrel.jpg) | ![The haystack at night](docs/haystack.jpg) |
| ![The wooden horse is pulled uphill](docs/horse.jpg) | ![Searching the barrel from outside in the duel](docs/two-players.jpg) |

## Play

Download it for Mac, Windows or Linux from the [releases](https://github.com/aderaaij/floorboards/releases), unpack the zip and read the README.txt in it.

It is an early version:

- It was made and played on one Mac. **The Windows and Linux versions have never been started on a real computer.** If you try one, please open an issue and say how it went.
- The apps are not signed, so your computer warns you the first time. On a Mac, open System Settings, Privacy & Security, and click Open Anyway. On Windows, click More info and then Run anyway.
- Playing the duel over the internet is built, but there is no public server for it.

## Build

You need [Godot 4.8](https://godotengine.org) with its export templates, and [Bun](https://bun.sh).

```
bun godot/build.ts               # tests, then all three systems, into godot/build/<version>/
bun godot/build.ts --no-tests mac
```

Or open `godot/project.godot` in Godot. The rules are in `godot/rules` and know nothing about pictures; everything you see is in `godot/scripts` and `godot/shaders`. The `DESIGN` files say why things are as they are. They and the tests give away solutions.

The game began as a small prototype for the browser, which is still in `src`. The server for the online duel is in `relay`.

## Rights

Copyright © 2026 Arden de Raaij. All rights reserved: you are welcome to read the code and play the game, but there is no licence to reuse it. Models, textures, sounds and fonts by others keep their own licences (CC0 and the SIL Open Font License). They are listed in [godot/CREDITS.md](godot/CREDITS.md).
