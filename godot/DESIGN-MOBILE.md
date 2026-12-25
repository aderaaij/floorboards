# Floorboards on a phone

Can it become a mobile game? **Yes, if** a real iPhone confirms the frame rate and the heat, and if somebody with an Apple account
does the steps marked below. Single player works with fingers now, tried on a Mac. Nothing has run on a phone yet.

Written December 2026, for Godot 4.8 and Xcode 27.3. "Read" means found in a source that is linked. "Measured" means on an M5 Pro.

## The file that is missing

Exporting for iOS needs Godot's iOS template. It is not installed.

- In the editor: Editor, Manage Export Templates, tick only iOS, Install Selected Templates. Godot 4.8 can fetch that part alone
  ([documentation](https://docs.godotengine.org/en/stable/tutorials/export/exporting_projects.html)). Its size for 4.8 was not
  found; for 4.7 `ios.zip` was 202 MB, by a comment in [issue 118161](https://github.com/godotengine/godot/issues/118161).
- Or everything at once: `Godot_v4.8-stable_export_templates.tpz`, 1,351,038,273 bytes, from
  [the release](https://github.com/godotengine/godot/releases/download/4.8-stable/Godot_v4.8-stable_export_templates.tpz).
  `ios.zip` is inside it. There is no separate download of only that file on the release page.

## The simulator

In practice no. Only the Compatibility renderer works there
([documentation](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html)), and this game is not drawn for
it. On Apple silicon linking fails as well: the simulator part of the 4.8 template is made for Intel only
([126450](https://github.com/godotengine/godot/issues/126450), [118161](https://github.com/godotengine/godot/issues/118161)). An
exported project can run on an Apple silicon Mac as "My Mac (Designed for iPad)". That says something about crashes, not speed.

## Trying it on a Mac

    Godot --path godot -- --touch --fresh          a phone (iPhone 18 Pro)
    Godot --path godot -- --touch=ipad --fresh     also: max, se, duo, duo-closed, ipad13, mini

The mouse is one finger. Two fingers cannot be tried like that. Without `--rendering-method mobile` before the `--` it is drawn
with the renderer of the desktop.

Everything hangs on one switch, `Touch.on` in `scripts/touch/touch.gd`: true on a phone or tablet, with `--touch`, or in an app
exported with the feature `touch`. `Touch.compact` is the layout for phones. On a computer both are false.

## Fingers

| With a mouse | With fingers |
| --- | --- |
| Hover shows the tile | A finger points while it is down. A glass above it shows what it hides, with the words beside it |
| Click does the job | Lifting the finger does it. A second finger takes it back |
| | On tiles under 22 points a quick tap only marks the tile: hold and slide, or zoom in |
| Wheel, right-drag, middle-drag | Pinch, two fingers round each other, two fingers together |
| Drag a stroke of jobs | One job for each touch |
| Shift with Pull in the hay | The switch "Crawl along" |
| Hover over a line of his list | Tap it to hold it up against the hideout, tap again to let go |
| Q and E, and the layer picker | Two buttons with the layer between them |
| Click lets the patrol in | The button has to be held for 0.7 seconds: it cannot be taken back |
| Tooltips | None. Tapping the job in hand again says what it does |
| Night marks on the signs | A board with the names of the nights |
| Farmhouse: hover and click a board | Point, lift. For Move: touch who, then where |
| Farmhouse: hold Space to hold their breath | Keep a finger on the picture, or on the button |

Tiles are small. At the first view on an iPhone they are about 17 points in the well and the barrel, 20 in the horse and 25 in the
haystack. Apple asks for 44. The glass and the zoom are the answer to that; whether they feel good needs a real thumb. Everything
else that can be pressed is at least 44 points, and `tests/play_touch.gd` measures that wherever it comes.

In Godot 4.8 a button takes the touch itself and ignores the mouse that is made out of it. A control that listens to mouse events
only gets the second. Whoever handles both must do it once.

## Layout

Landscape only, either way round. The world is 40 tiles wide and 22 high; upright, a tile would be under 10 points. An iPad may
still give the app a window of any shape: with the iOS 27 SDK `UIRequiresFullScreen` no longer prevents that by itself
([TN3192](https://developer.apple.com/documentation/technotes/tn3192-migrating-your-app-from-the-deprecated-uirequiresfullscreen-key)).
When a window comes to need the other layout, the work is saved and the scene begins anew, at the title. That is written but
could not be tried.

A tablet has the layout of the desktop with larger buttons. A phone has the jobs on the right, his list folded behind a tab, and
cards in two columns. All of it keeps out of the safe area.

## Life on a phone

- A call or another app: the hideout is written down, and a search, a visit or a night under pressure is paused until somebody
  presses "Go on". Godot stops drawing and sound by itself then.
- No Quit, no Fullscreen, and no Two players. The duel is hidden, not removed.
- The sound is that of a player of films (`general/ios/session_category`, Playback). Godot's own choice, Ambient, is silent on an
  iPhone that is set to silent, and nobody would know why.
- It may be started upright. `Touch.lying` lays everything out as if it already lay down; sizes made before the turn would stay.
- The screen stays on during a search, the dawn and a visit, and may go dark while building.
- At most 60 frames a second.
- Progress is in the Documents folder of the app, not visible in Files.

## Speed

The phone gets Godot's Mobile renderer; Forward+ on a phone is "supported, but poorly optimized"
([documentation](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)). Mobile has no buffer of directions, so
`shaders/mobile/farm_ink.gdshader` draws the ink from depth alone. It looks nearly the same. Grass and stubble come out darker.

The well at the 2622 x 1206 pixels of an iPhone 18 Pro, measured, best of three runs in turn:

| | Mobile | Forward+ | Textures, Mobile |
| --- | --- | --- | --- |
| Low (60% of the pixels) | 1.9 ms | 5.1 ms | 129 MB |
| Medium | 6.7 ms | 12.5 ms | 286 MB |
| High | 9.0 ms | 11.2 ms | 344 MB |

Other programs used the same GPU, and single runs were up to half slower. In benchmarks the A20 Pro is 2 to 2.5 times slower than
an M5 Pro, before it gets warm. So this is an **estimate**: low 4 to 5 ms, medium 13 to 17, high 18 to 23. A frame has 16.7 ms.
Low should hold 60, with room for heat. Medium is on the edge and will probably not last. High will not. The game therefore
begins on low on a phone, and goes up only when it finds time left. An iPhone of a few years ago may need fewer pixels still.

Only a device can tell: the real frame time, heat and battery after half an hour, memory, the first use of each shader, and
whether 60% of the pixels looks good on such a fine screen.

The game itself exports to a 33 MB package for iOS. The engine comes on top; how large the app gets is not known without the
template.

## The preset

"iOS" in `export_presets.cfg` has `YOURTEAMID` and `com.example.floorboards` where real ones belong. It writes an Xcode project.
Put the real ones in your own copy and do not commit them: the repository is public.

## Known trouble in Godot 4.8 on iOS

Open when this was written, read and not seen:
[125946](https://github.com/godotengine/godot/issues/125946) drawing stops after the banner of a call,
[125817](https://github.com/godotengine/godot/issues/125817) a deadlock when changing to a 3D scene (this game does that for the farmhouse),
[125807](https://github.com/godotengine/godot/issues/125807) a crash when iPadOS gives a new window,
[125691](https://github.com/godotengine/godot/issues/125691) the shader baker on older chips,
[126385](https://github.com/godotengine/godot/issues/126385) VoiceOver sees nothing of the game.

## From here to TestFlight

**You** marks what only the owner can do.

1. **You**: agree to the template, and install it as above.
2. **You**: sign in to Xcode with an Apple account. A free one is enough for your own iPhone; such an app stops after 7 days
   ([comparison](https://developer.apple.com/support/compare-memberships/)).
3. **You**: choose a bundle id, and put it and the team in a copy of the preset.
4. Export, and open the project in Xcode.
5. **You**: connect the iPhone, turn on Developer Mode, trust the computer, press Run.
6. Play all four places and the farmhouse on it. Look first at: thumbs and the glass, frame time, heat, a call during a search, the
   change to the farmhouse and back.
7. Mend what that shows. Keep a list of the oldest iPhone that holds up, and set the least iOS version by it.
8. The icon is `assets/icon_ios.png`, made by `tools/icons.ts`. The licences are read in Settings, only with touch.
9. **You**: join the Apple Developer Program, 99 dollars a year ([what it has](https://developer.apple.com/programs/whats-included/)).
10. **You**: make the app in App Store Connect. Answer the questions about age, privacy and, in the EU, whether you are a trader
    ([requirements](https://developer.apple.com/news/upcoming-requirements/)). The game collects nothing in single player.
11. Raise `application/version`, the number of the build: Apple takes each one once. Export with `--export-release`, then:

    ```sh
    xcodebuild archive -project Floorboards.xcodeproj -scheme Floorboards -configuration Release \
      -destination 'generic/platform=iOS' -archivePath Floorboards.xcarchive -allowProvisioningUpdates CODE_SIGN_IDENTITY="Apple Development"
    PATH=/usr/bin:/bin:/usr/sbin:/sbin xcodebuild -exportArchive -archivePath Floorboards.xcarchive -exportPath export \
      -exportOptionsPlist upload.plist -allowProvisioningUpdates
    ```

    Without that identity the preset's own one gets in the way of automatic signing. Without that PATH an rsync from Homebrew ends
    the upload with "Copy failed". In `upload.plist`: method `app-store-connect`, destination `upload`, your `teamID`, and
    `testFlightInternalTestingOnly` for a build that must never reach the shop.
12. **You**: invite testers. Up to 100 of your own team without a review, up to 10,000 others after a review of the first build
    ([TestFlight](https://developer.apple.com/testflight/)).
