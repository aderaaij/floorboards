# Windows, Linux and Mac

Everything here was made and tried on one Mac (M5 Pro, macOS 27). **The Windows and Linux versions have never been
started.** What could be checked without those systems was; the rest is in the list at the end.

## Building

    bun godot/build.ts               tests, three exports, three zips in godot/build/<version>/, and checks
    bun godot/build.ts --no-tests windows

The checks: kind of file, what is in the package (no tests, tools or notes), icon and version in the exe, and a search for the
user name, home folder and git name of whoever builds it, also inside the packed scripts. The finished Mac app then
plays the thousand duels below. A new version number goes in project.godot and, four times, in export_presets.cfg.

Nothing is signed for Apple or Microsoft, so both systems warn the first time; README.txt in each zip says what to click.
Smart App Control and many company computers refuse unknown programs altogether. The data is inside the exe, which some virus
scanners distrust. If that happens, set binary_format/embed_pck to false: then a .pck lies beside it.

## Picture

Settings "quality": auto, low, medium, high (scripts/graphics.gd). Auto guesses from the card and scripts/platform/keeper.gd
corrects it, by the rules in scripts/platform/pace.gd: down after a slow stretch of 6 seconds at the start or 12 later (18 before low
loses lines), and only when the card itself needs too long; single stalls and a busy processor do not count. Up after half a
minute with room, and only while the picture is covered: Graphics.unseen(), called by the shutters and the cards of a night. A step up
that does not hold doubles the wait. A level is remembered once it held for five minutes. A driver that does not tell the card's
time makes all of this slower.

Graphics time in milliseconds on this Mac, merged game, 1440x900, with other work on the same card, so good for comparing
levels and not as absolute numbers:

| | low | medium | high |
|---|---|---|---|
| well, building / search | 3.0 / 4.6 | 5.6 / 9.0 | 6.5 / 10.4 |
| barrel | 3.2 / 3.3 | 5.2 / 5.0 | 5.8 / 7.2 |
| haystack | 4.0 / 5.2 | 7.5 / 7.3 | 9.1 / 8.8 |
| horse | 3.0 / 2.7 | 7.3 / 3.4 | 5.9 / 10.0 |
| farmhouse, building / visit | 3.1 / 3.5 | 4.5 / 4.4 | 4.7 / 6.8 |
| textures, MB | 81 to 94 | 194 to 213 | 239 to 280 |

Low draws fewer lines (three quarters of the window at the most), smooths edges in a cheaper way, and has one shadow map for
the moon, no ambient shadow or glow and less grass. The number of draw calls is the same at every level (180 to 520, farmhouse
600 to 800), so a slow processor gains little. In the farmhouse the processor needs about 1 ms for the scripts and 0.5 ms to draw,
on this Mac. The farmhouse was measured on another day than the rest; the well was then 4.5 / 5.2, 6.7 / 6.1 and 5.1 / 6.5.

Do not judge speed by the frames per second of a window without focus: after about 20 seconds macOS stretches the short sleep
with which Engine.max_fps waits, and every place drops from 60 to about 42, with an idle card. Set Engine.max_fps to 0 and
switch vsync off, or read viewport_get_measured_render_time_gpu. In the real game this does not matter: without focus the
Keeper goes to 20 by itself.

The first run ever makes the shaders fit for the card. With shaders this Mac had never seen, opening the three places lost
about 7 s in all; preparing them during the title brings that to about 4 s (OpenGL: 8 s to 2 to 5 s). Later runs lose about
0.1 s per place.

Windows and Linux use Vulkan; Windows falls back to Direct3D 12 and then OpenGL by itself. Vulkan was kept because Direct3D 12
is reported to crash Godot 4.8 on Intel graphics (godot issue 126680). OpenGL works here, with shaders that are rewritten at
the start (scripts/platform/old_shaders.gd). It has no ambient shadow or glow. To try it: `--rendering-method gl_compatibility`.

## The same duel on every computer

tests/test_duel_same.gd plays 1000 duels from fixed seeds and compares fingerprints. The Godot editor and the finished Mac
app agree, both on arm64. **An Intel or AMD processor was not compared**: Rosetta is not installed here. From reading the
rules nothing looks at risk: whole minutes, wine in whole units, only adding and dividing, no sin, pow or random numbers, and
ordered dictionaries. To compare, start the game on the other computer with `-- --check`: it says whether the answers are the same.

## Window, keys, files

- The window takes most of the screen the first time and comes back where it was, unless that screen is gone.
- In the background: 20 frames a second and softer sound. Not silent, for the bell in an online duel.
- Started twice: the second copy keeps nothing until it is started again, also when the first one has closed, and says so in its
  title and at the top of the screen. After a crash the next copy waits ten seconds before it writes, and then writes everything.
- 1 to 9, Q and E go by place on the keyboard, other letters by what is printed on them. F11 or Alt + Enter fills the screen.
- Progress: `%APPDATA%\Godot\app_userdata\Hiding`, `~/.local/share/godot/app_userdata/Hiding`,
  `~/Library/Application Support/Godot/app_userdata/Hiding`. The game was called Hiding until 0.7, and the folder keeps that name
  (custom_user_dir_name in project.godot, with small letters for Linux): nothing had to be copied, and an older version beside it
  finds the same progress and the same sign that the game is open. The first line of the file still says hiding-save. **Leave both.**

## To try on real computers

Windows and Linux, best on a laptop without a graphics card of its own:

1. Unpack the zip and start it as README.txt says. Is the warning as described? Does a virus scanner object?
2. Icon in the folder, the taskbar and the title bar. Properties, Details: Floorboards, 0.8.0. With an older version played before: is the progress there?
3. Start with `-- --check` and wait a minute or two. It should say the answers are the same.
4. Every place, one search each, and the duel: black or missing things, stutter the second time a place is opened.
5. Settings: low, medium, high while playing. Then auto for five minutes: does it settle?
6. F11 and Alt + Enter, twice. Move the window to another screen, close, start again.
7. A screen scaled to 125 or 150 percent: are the words sharp and the window inside the screen?
8. Another window in front: softer sound, less fan. Start the game a second time: the title says it keeps nothing.
9. Close with the cross, start again: is the progress there?
10. Touchpad: two fingers turn, pinch zooms. A French or German keyboard: numbers, Q and E, Ctrl + Z.
11. Start with `--rendering-method gl_compatibility`: the same picture, a little brighter.
12. Linux: under Wayland and under X11, full screen and scaling. X11 with fractional scaling is a known weak spot of Godot.
13. An online duel between Windows and a Mac.
