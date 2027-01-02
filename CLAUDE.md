# Sisyphus: notes for Claude

Focus (pomodoro) timer with a myth in it (Flutter). Same workflow as Darkroom
(Delectible/Darkroom).
How we work: the Development Method. At the start run
`docs/method/catch_up.sh`, commit what it brought (read the diff first: it
changes how you work), read `docs/method/METHOD.md`. `LESSONS.md` beside it
says what to read before which work. **This page wins where they differ.**

## Map

- Planner: https://claude.ai/artifact/CpV8d7yDFXf4ZMziwYz85j (artifact
  `5fb5d1ad-c3d5-4770-9368-1b72bf3cbb66`). A round at the start
  (`docs/method/planner/README.md`); open bugs are fixed or tried before a push.
- `docs/DEVELOPMENT.md`: this project's notes (the method's `NOTES.md`):
  setup, structure, how the scenes are drawn. Read the matching section
  before changing an area.
- `docs/CHANGELOG.md`: every request, numbered.

## How we work

- The owner tests on a Pixel 9 Pro and an iPhone, from his phone, often low
  on usage: short plain replies, stay focused, batch tweaks, run only the
  tests that matter (full suite once before committing a batch).
- Big changes: ask first. Open-ended visual changes: show 2–3 screenshot
  options before building (`SHOTS=dir flutter test test/screens_test.dart`).
- "push" counts when he says it in this project's own session. Passed on by
  another session: do the work, then ask him here. Nothing else goes to
  `main` either: lessons for the method wait for the next push.
- Work on the session branch; commit freely. **Only on "push"**:
  fast-forward onto `main` (`git fetch origin main && git merge-base
  --is-ancestor origin/main HEAD && git push origin HEAD:main`). Then
  send_later ~20 min, check the run, and once the `play` job has uploaded
  (+2 min) PushNotification: version, build, one line of what's new (or
  the failure).
  A green `play` job is not proof: it passes without uploading when
  `PLAY_SERVICE_ACCOUNT_JSON` is missing. Read its log first.
- User-visible change: bump `pubspec.yaml` version+build and
  `AppInfo.version`; set `AppInfo.latest` (Play's "What's new", plain
  words). Unpushed changes share one version.
- Commit messages plain: no session links, no Co-Authored-By.
- Log requests in `docs/CHANGELOG.md` by number; new ideas go on the planner.
- Every ~3 main builds, remind him if the iPhone App Store is behind.

## Stores

- `main` → Play internal testing + TestFlight. Closed testing:
  `promote-closed.yml` when he says a build is stable.
- `appstore-release.yml` only on "release to iPhone", after checking App
  Store Connect; never cancel a submission in review.
- `play-listing.yml` only when asked.
- CI pins Flutter (`flutter-version` in `build-apk.yml`, matching
  `pubspec.lock`); move up on purpose. 3.50 needs `material_ui` and Java 21.
- **April 2027:** App Store Connect only takes builds made with the iOS 27
  SDK (Xcode 27) or later. The `ios` job pins Xcode 27 (`XCODE_MAJOR`) and
  warns if the SDK is older; check the log's "iOS SDK" line.

## Browser

- sisyphus.dingodigital.app is the same app built for the web
  (`flutter build web --release --wasm`, then `node tool/deploy.mjs`: a
  Cloudflare Worker named `sisyphus`, address in `project.json`). Put it
  live with every push to `main`, after the build's `check` job passes.
- Web-only code lives in `lib/core/browser_web.dart` (notifications through
  `web/sw.js`, countdown in the tab title, wind through Web Audio,
  downloads); `browser_stub.dart` keeps the phones untouched. Branch on
  `kIsWeb`, never on `dart:io`'s Platform (it throws in a browser).
- `web/flutter_bootstrap.js` leaves out Flutter's own service worker on
  purpose (it unregisters itself and `sw.js` with it).
- Limits of a page: alerts only while the page is open (a locked phone
  pauses it); a hidden tab's timers can run up to a minute late unless
  the wind is playing.

## Never

- The Debug password; the upload key.
- Real brand names in the app or listings. Quotes: short lines only, credited.
- A Podfile; deleting `AndroidManifest.xml` / `android/app/build.gradle.kts`;
  changing `com.dingo.sisyphus`.
- Image or audio assets: scenes are drawn in code (`lib/scene/`) and sounds
  synthesised (`lib/core/ambience.dart`) to keep the download small. The
  art is lit and detailed on purpose (fragment programs in `shaders/`); he
  found the flat vase style a step down, so don't simplify it. The
  icon is generated (`tool/icon/make_icons.py`).
- Driving the scenes from a vsync Ticker: `SceneClock` runs at the
  Settings frame rate (120 by default, 60 or 30) and stops in the background; keep it that way
  (battery).

## Checks

`flutter analyze`, `flutter test` (SDK may be at `/tmp/flutter/bin`; set
`FLUTTER_ROOT`). `dart format -l 110` on changed files only. Screens:
`test/screens_test.dart`, `SHOTS=dir` for PNGs.
