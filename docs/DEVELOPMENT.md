# Developer guide

## Setup

Flutter stable 3.47+. `flutter create --org com.dingo --project-name
sisyphus --platforms android,ios .` fills in the platform boilerplate we
don't keep (CI does the same), then `flutter pub get`.

## Structure

- `lib/core/session.dart`: the session as pure logic on wall-clock times.
  Ascent, rest, ... ascent, then the summit. `update(now)` catches up on
  everything that happened while the app was closed. Pause / skip /
  abandon credit focus time as it's earned.
- `lib/core/expedition.dart`: owns the running session; ticks once a second
  while the app is open, saves it (shared_preferences), reschedules alerts,
  writes stats.
- `lib/core/alerts.dart`: notifications scheduled ahead
  (flutter_local_notifications). On Android a live countdown (chronometer)
  sits in the shade; each phase end posts the next phase's countdown on the
  same id. Exact only when the user allows alarms (Settings > On-time
  alerts). iPhone gets plain time-sensitive alerts (a Live Activity would
  need a widget extension target).
- `lib/core/stats.dart`: lifetime totals, focus per day and per label,
  recent sessions, counters for laurels.
- `lib/core/laurels.dart`: laurels (achievements), the boulder skins they
  unlock, and `LaurelWatch`, which announces new ones (banner in app.dart).
- `lib/core/ambience.dart`: ambient wind (shaped brown noise) synthesised
  in an isolate, written once to the cache as a minute-long WAV loop and
  played with audioplayers through the whole session (mixes with other
  audio, respects silent mode).
- `lib/core/poems.dart`: summit poems by mood, owl lines, Motivate cheers.
- `lib/core/plan.dart`: a session's shape (`Plan`: phases in minutes,
  height at any point) and where home puts things (`HomeLayout`). Pure
  Dart, so `tool/web/first_frame.dart` can use it.
- `lib/scene/`: `CustomPainter`s for the scenes, driven by `SceneClock` (a
  timer at the Settings frame rate, 120 as standard, that lands on screen
  frames; drops to an even 60 or 30 (`SceneClock.cap`) on a device that
  can't keep up, stops when the app is hidden; `MainActivity.kt` and
  `core/screen_rate.dart` ask Android for the screen's full rate;
  Still scenes redraws once a second). The heavy drawing is in fragment
  programs, `shaders/*.frag`: sky and clouds, mountains, the climb's
  ground, the meadow, the cloud sea, and the raymarched stone, rocks, hands
  and Sisyphus (posed by joints, `Pose` in `gpu.dart`).
  `gpu.dart` loads them and keeps what can be reused as ready-made pictures
  (`Gpu.bake`, `Still`); `Gpu.warmUp` makes the climb's while home shows.
  `sky.dart` has the palette and the session sky (`Sky.at(progress)`: dawn,
  noon, dusk, stars, or a moonlit night); everything on the ground is
  coloured through `litBy(sky, ...)`. `mountain.dart`, `props.dart` (trees,
  temple, fire, grass, fireflies), then one painter a scene: `home.dart`,
  `ascent.dart`, `rest.dart`, `summit.dart`. Uniforms go in the order the
  .frag file declares them. Tests draw the art small (`Gpu.detail`, set in
  `test/flutter_test_config.dart`).
- `lib/core/page_change.dart`: pages take turns under a sheet of the page's
  colour (`PageChange`, as in Duel) and scenes under the sky's haze
  (`Veil`), so no frame draws two full screens. `lib/core/window.dart`: in
  a wide browser window pages keep a phone's width and scenes fill the
  window (`FullBleed`).
- The site's first picture: `sh tool/web/first.sh` renders home's layers
  (`HomeScene`, at time 0) into `web/first/` and writes the FIRST-FRAME
  block in `web/index.html`; run it after changing home, its sky, the
  standard plan or Sisyphus. `HomeLayout` has the space it's all drawn in.
  `lib/core/opening.dart` + `web/flutter_bootstrap.js` hand over from
  picture to app (words, then the scene drawn unseen, then it melts in);
  `tool/web/check_first.cjs` takes both for a pixel check (the words
  differ). `tool/web/preload.mjs`, run by the deploy, lists all the app
  fetches at the start; `hold.css` (answered late by the server) holds the
  first paint, see `web/index.html`.
- The website never builds the heavy programs (`stone_map`, `figure`,
  `hand`, `rock`): `sh tool/web/art.sh` draws their pieces into `web/art/`
  (`Gpu.firstArt`, `laterArt`); run it after changing one of them or a
  pose. The packed site is close to its 3 MB limit. `Moving` keeps the sky
  between frames, `fillArea` and `Gpu.share` limit the pixels of a big
  window, `SceneClock.pace` sets a browser's rate. A new shader with a
  loop that marches or many noise reads: keep it off the
  website or time it with d3dcompiler_47.dll under Wine; Chrome on Windows
  freezes while it builds. `tool/web/check_first.cjs OUT 1440x800 day 1
  frame` must say "heavy programs: none".
- `lib/widgets/range.dart`: the Ledger's range (one mountain per finished
  session) and the week frieze.
- `lib/screens/`: the screens. `AppScope` hands settings / stats /
  expedition down.

## Easter eggs

Motivate (shove), 7 quick taps on the boulder (it slips), the owl (advice),
Breathe at rest, long-press the title / the mountain count, a rare lightning
strike, a campfire on long rests, version x7 in Settings (Debug, password).
Secret laurels: Wisdom (owl x7), Deep Breath, As It Always Does (slip).

## Debug

CI passes `--dart-define=DEBUG_KEY=<sha256 of "sisyphus-debug:" + password>`
from the `DEBUG_PASSWORD` secret. Debug has a time speed for new sessions
(10x / 60x / 300x), a summit preview and stats reset. Local debug builds
open it with any password.

## Icon

`python3 tool/icon/make_icons.py` (Pillow + numpy) writes every launcher,
store and social image from one drawing.
- How hard the site works a computer: build with `--dart-define=BENCH=true`
  (time then goes one step a frame, so a slow machine still shows the cost
  of each), then `node tool/web/load.cjs BUILD 1440x800 2` prints processor
  time and draws a frame for home, climb and valley. It uses software
  graphics, so compare builds with each other, not with a real laptop.
