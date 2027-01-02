# Change log

Requests by number, newest last.

1. **0.1.0** First version: ascent / rest / summit scenes, timer with
   pause (tap) / skip / exit, presets, stats ledger with week chart and
   streaks, summit poems, alerts, light and dark, 60/30 fps setting, still
   scenes, boulder app icon. Easter eggs: Motivate, slipping boulder, owl,
   Breathe, lightning, Camus.
2. **0.1.1** Motivate spam keeps the ground moving smoothly: settled shoves
   fold into a running total instead of being dropped (the stones used to
   jump back after the 6th shove). Slip recovery also ends seamlessly.
3. **0.1.1** Pause eases the climb to a stop (steps and ground slow over
   ~0.7 s, then a breathing sway) and eases back in on resume. Valley:
   mountain ridges, outcrops, scree, scrub, pines, snow streaks, a temple
   on a ledge, a stream with moving light, an olive tree, a dry-stone wall,
   bushes, grazing sheep, butterflies; the still parts are cached as a
   picture so the extra detail costs nothing per frame. Home medallion:
   the boulder rests on the slope.
4. **0.2.0** Climb scene: layered ranges, a glow behind the ridge that
   grows near the top, ravens, two-tone storm clouds, crags, the worn path,
   a dead tree and a cairn on the ridge, mist, big rocks by the path,
   thistles, amphora shards, bones, rain at night and dust by day.
   Features: live Android countdown notification (each phase end posts the
   next phase's countdown); long rest (every N climbs, campfire in the
   valley); laurels (14, three secret) unlocking boulder stones (sandstone,
   marble, mossy, obsidian, bronze, gold); session labels with stats per
   label; shareable summit card; ambient sound generated in code (wind,
   stream and birds or crickets, summit breeze); keep screen on. Extras:
   metres climbed, laurel banner, laurels on the summit card, sound toggle
   on the timer.
5. **0.2.1** Sound: the valley stream, birds and crickets are gone; one
   soft wind plays through the whole session (warm brown noise trimmed
   below ~80 Hz for phone speakers, slow swells of a few dB, a minute-long
   seamless loop). Motivate: dropped "Zeus is watching" and "The gods
   tremble" (now "Keep rolling", "Almost there").
6. **0.2.2** Upkeep from the hub's review: CI pins Flutter 3.47.9 (3.50
   broke Darkroom's unpinned build); the wind player no longer polls its
   position every frame (battery); the iPhone build picks Xcode 27, needed
   for App Store uploads from April 2027. Planner made (hub method).
7. **web** Browser version at sisyphus.dingodigital.app, the same app
   (Flutter web): alerts as browser notifications while the page is open,
   countdown in the tab title, wind through Web Audio, the summit card
   shares or downloads, phone-width on wide screens. Deployed as its own
   Cloudflare Worker (`tool/deploy.mjs`, from the hub method). CI checks
   the web build compiles.
8. **0.2.3** Visual overhaul (the hub's three ideas). The mountain is the
   plan: home is one vase painting, the next session drawn as a mountain
   (a slope per climb as long as its minutes, a ledge per rest, the finish
   time at the summit) that reshapes when the plan changes; presets one
   tap away, the exact numbers and labels in a sheet from one line, one
   Begin, which closes in on Sisyphus. One painted world: flat
   black-figure by day, red-figure at night, the sky going dawn → noon →
   dusk → stars with the session, the timer big in the sky with no box,
   the far mountain on the climb and the valley is the session with a
   gold mark where you are, flat hands with hard shadows, valley with
   olive tree, sheep, temple and owl column, Sisyphus against the sun on
   the summit. Your range: every finished session stands as a mountain on
   the Ledger (tap for its day and label) and faintly behind home; the
   week is a frieze; laurels are painted discs. Records now also keep
   their focus and rest minutes (older ones are shaped from what they
   kept). Web: the page's first picture is the home painting as inline
   SVG (`tool/web/first_frame.dart`), it may be framed by dingodigital.app
   (CSP frame-ancestors, `frameAncestors` in project.json) and tells the
   framing page its edge colour (`page-colour` messages).
   After the hub's review: the mountain is a clear staircase (ledges at
   least 10% wide, a long rest wider, the peak higher for a longer plan),
   a phone on its side gets its own layout (painting left, plan and Begin
   right; smaller timer and stone on the climb), no stars behind text,
   the valley's line sits under the timer, the boulder has chips, cracks
   and a broken lit facet (`lib/core/stone.dart`, shared with the web's
   first picture, which now shows the whole stone), a worn path on the
   climb, hands seen from the back, and a wide browser window carries the
   sky's bands out to the sides.
9. **0.3.0** "The graphics went down; draw at your limit, add animations,
   app and site, smooth like Duel." The flat vase look is gone; the plan
   mountain, the session's sky, the range and the presets stay. All scenes
   redrawn as lit, detailed art (still no image files): a cracked, mossy
   stone that really turns, sculpted hands with leather bracers, a posed
   Sisyphus, moving clouds, sun rays, moon and stars, a rocky mountain with
   trail, temple, trees and a beacon, a meadow in the wind with a stream,
   a sea of cloud at the summit. New movement: home is alive (clouds,
   birds, grass, fireflies, Sisyphus leaning in; on Begin he pushes off),
   mountains rise on the Ledger, stones roll into place, scenes change
   through the sky's haze. Site: WebAssembly build, scenes fill a wide
   window, pages take turns, new first picture that the app fades in over,
   no accidental selecting or bouncing. Also carries the site's opening
   fixes made after 0.2.3.
10. **0.3.1** The way into the site (feedback through the hub: a low-detail
    figure, then a fade to a different picture). The page's first picture
    is now the home scene itself, rendered by the app's own code into
    layers (`web/first/`, WebP, about 160 kB for a phone; the website only,
    never in the app). Home is drawn in one fixed space and scaled, so the
    picture lies exactly under it in any window. The app holds still until
    its scene is really on screen, then comes to life and the words and
    buttons fade in. dingodigital.app may read the layers (`readBy`).
11. **0.3.2** 120 fps as standard, as in Duel and Darkroom. Scenes ran at 60
    at most; Settings now has 120 (default), 60 and 30, and an old 60
    becomes 120. Android is asked for the screen's fastest rate the way
    Darkroom found the Pixel 9 Pro needs (mode, rate and surface), with
    Duel's opt-out from Android 15's power-saving cap; at 60, 30 or still
    scenes it asks for 60 Hz. A phone that can't paint in time drops to an
    even 60, then 30, and Settings says so.
12. **0.3.2** The website stayed on its still picture on a laptop (Chrome).
    Cause, timed in Microsoft's own shader compiler: before its
    first frame it built the stone's surface (20 s) and Sisyphus (12 s),
    then the hands (5 s); everything else takes under a second. And the
    sky was worked out afresh for every pixel of every frame. The website
    now gets those pieces ready drawn (`web/art/`), the sky is drawn 15
    times a second and kept in between (phones too), big windows draw sky
    and ground a little coarser, and the browser goes down to 60, 30 or 15
    by how often frames really come. A start that hasn't drawn in 20 s
    makes the next one plain (no shader programs) for a week.
13. **0.3.2** Website: a flash between the opening picture and the app, and
    a phone-shaped box in the zoom to a climb. The app is now drawn under
    the picture, which fades once frames come evenly, and only then does
    the scene start to move (not seen here, so to be confirmed on his
    laptop). The zoom's sheet of colour is as wide as the window, and the
    colour of the climb's veil (phones too: it was blue, then peach).
14. **0.3.2** Website: the flash on the way in from dingodigital.app, found:
    its launch ends on our mountain, then our page asked the server about
    each picture again and showed bare sky for a tenth of a second. The
    pictures in `web/first/` may now be reused for an hour (so a new one
    can take that long to show). The page also opens on home when a climb
    is under way, with its clock and "Back to the mountain", instead of
    jumping into it. A climb that ends while the app is closed goes on to
    its summit (phones too), and the climb no longer blanks as it closes.
15. **0.3.2** Website: the land and Sisyphus still flickered on the way in,
    and the buttons took three seconds. The live scene matches its picture
    but not to the pixel, so detail shimmered when they were swapped; now
    it melts in over 0.9 s, and the page's first paint waits (0.8 s at
    most) until every layer of the picture is ready. The words and buttons
    come first, over the picture, before the scene is drawn, and
    everything the app needs is asked for at once.
16. **0.3.2** Website: his laptop's fan ran hard. Measured part by part
    (`tool/web/load.cjs`), the picture kept the same: the site starts at 60
    frames a second instead of 120 (120 is still in Settings); home, the
    valley, the summit and a pause run at half that; so does everything
    after a minute without a touch, and 20 with another window in front;
    the sky is drawn 8 times a second and by day a little coarser; grass,
    mist, meadow and reeds are kept as layers drawn 15 times a second; the
    climb's ground, over half of its work, skips what can't be seen (behind
    the stone, distant grit, rain when it's dry; phones too) and is a
    little coarser on sharp screens; the paused timer no longer asks for
    every frame the screen has.
17. **0.3.2** The climb looked wrong in a wide window: too wide, and the
    background hidden. The mountain was stretched across the window into a
    low hill behind the stone. A wide window (and a tablet or phone on its
    side) now has its own view: closer in, the horizon higher, a proper
    peak right of the stone, the sun's way on the left, rocks across the
    whole slope. The valley's mountain keeps its shape too, the summit sits
    over its words, and home on a phone's side melts into its panel.
    Checked from 320x568 to 2200x900; `test/framing_test.dart` holds it.
18. **0.3.3** Bugs the hub found reading the code; each shown by a test that
    failed first. Android, countdown on: every phase end was set under one
    number, and Android replaces an alarm that has the same number, so only
    the last one of a session sounded. Each has its own now, and a countdown
    removes itself as its phase ends, so there's still one. Setting alerts
    is queued (leaving a climb while they were being set could leave some
    behind), on-time alarms are checked each time (a restart forgot them),
    and with alerts off the summit stays quiet too. Pause or Skip in the
    second after a phase ends marks that end first: a summit isn't lost, a
    rest isn't skipped along. Streaks count calendar days (24 hours back
    missed a day after the spring clock change), and a climb over midnight
    is shared between its days. One unreadable value in the saved stats now
    costs only itself, and the old save is put aside.
19. Docs only: the shared development method (`docs/method/`, from
    DingoDigital/dingodigital-site) with its skills: brainstorm, spar,
    deep-dive, finish, try-out. Sisyphus's own rules win where they differ.
