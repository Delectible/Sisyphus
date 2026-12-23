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
  height at any point), where home puts things (`HomeLayout`) and the
  figures as plain circles and polygons. Pure Dart, so
  `tool/web/first_frame.dart` draws the same home into `web/index.html`
  (run it again after changing any of them).
- `lib/scene/`: `CustomPainter`s for the scenes, driven by `SceneClock` (a
  plain timer at the Settings frame rate, stopped when the app is hidden;
  Still scenes redraws once a second). Everything is a flat vase painting:
  `vase.dart` has the palette, the session sky (`Sky.at(progress)`: dawn,
  noon, dusk, stars; night is red-figure on black), the plan mountain,
  the flat boulder (its chips and cracks come from `lib/core/stone.dart`,
  pure Dart, so `tool/web/first_frame.dart` draws the same stone) and the
  Greek key; `kit.dart` the small helpers.
  Text on a scene uses `Sky.text` (ink or bone, whichever reads).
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
