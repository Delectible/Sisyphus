import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../core/ambience.dart';
import '../core/expedition.dart';
import '../core/format.dart';
import '../core/laurels.dart';
import '../core/page_colour.dart';
import '../core/plan.dart';
import '../core/poems.dart';
import '../core/scope.dart';
import '../core/session.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../scene/ascent.dart';
import '../scene/clock.dart';
import '../scene/rest.dart';
import '../scene/vase.dart';
import 'home_screen.dart';
import 'summit_screen.dart';

/// The session: the ascent (hands on the boulder) and the rest (the valley),
/// the timer on top, skip / motivate / exit below.
class ClimbScreen extends StatefulWidget {
  const ClimbScreen({super.key});

  @override
  State<ClimbScreen> createState() => _ClimbScreenState();
}

class _ClimbScreenState extends State<ClimbScreen> {
  final clock = SceneClock();
  final ascent = AscentState();
  late final AppLifecycleListener _life;
  late Expedition _exp;
  int _seenEvent = -1;
  double _owlAt = -100;
  final _taps = <double>[];
  String? _bubble;
  int _bubbleId = 0;
  bool _breathing = false;
  bool _leaving = false;
  final _rnd = math.Random();
  Session? _planFor;
  Plan _plan = Plan.standard;

  @override
  void initState() {
    super.initState();
    _life = AppLifecycleListener(
      onShow: clock.start,
      onResume: clock.start,
      onHide: clock.stop,
      onPause: clock.stop,
    );
    clock.start();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final exp = AppScope.of(context).expedition;
    if (_seenEvent < 0) {
      _exp = exp;
      _seenEvent = exp.eventCount;
      exp.addListener(_onEvent);
    }
    final settings = AppScope.of(context).settings;
    clock
      ..still = settings.stillScenes
      ..fps = settings.fps;
  }

  // Keep-screen-on and ambient sound follow the settings and the phase.
  bool _awake = false;
  bool _sound = false;

  void _sync(Settings settings, bool resting, bool dark) {
    if (settings.keepAwake != _awake) {
      _awake = settings.keepAwake;
      unawaited(WakelockPlus.toggle(enable: _awake).catchError((_) {}));
    }
    if (settings.sound != _sound) {
      _sound = settings.sound;
      unawaited(Ambience.instance.play(_sound));
    }
  }

  @override
  void dispose() {
    if (_awake) unawaited(WakelockPlus.disable().catchError((_) {}));
    // The summit screen takes over the sound; otherwise fade it out.
    if (!_leaving || _exp.session == null || !_exp.session!.finished) {
      if (_sound) unawaited(Ambience.instance.play(false));
    }
    _exp.removeListener(_onEvent);
    _life.dispose();
    clock.dispose();
    super.dispose();
  }

  void _onEvent() {
    if (_exp.eventCount == _seenEvent) return;
    _seenEvent = _exp.eventCount;
    switch (_exp.event) {
      case SessionEvent.restBegins:
      case SessionEvent.waitingForRest:
        _say(
          _exp.session?.isLongRest() == true
              ? 'A long rest. Sit by the fire a while.'
              : 'The stone rolls back down. Rest.',
        );
      case SessionEvent.ascentBegins:
      case SessionEvent.waitingForAscent:
        if (_exp.session != null && _exp.session!.index > 0) _say('Back to the stone.');
      case SessionEvent.summit:
        _toSummit();
      case SessionEvent.none:
        break;
    }
  }

  void _toSummit() {
    if (_leaving) return;
    _leaving = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Up and out: the climb lifts away as the summit settles in.
      Navigator.of(context).pushReplacement(
        PageRouteBuilder<void>(
          transitionDuration: const Duration(milliseconds: 1400),
          pageBuilder: (_, _, _) => const SummitScreen(),
          transitionsBuilder: (_, a, _, child) {
            final e = CurvedAnimation(parent: a, curve: Curves.easeInOutCubic);
            return FadeTransition(
              opacity: e,
              child: ScaleTransition(scale: Tween(begin: 1.12, end: 1.0).animate(e), child: child),
            );
          },
        ),
      );
    });
  }

  void _say(String text) {
    final id = ++_bubbleId;
    setState(() => _bubble = text);
    Future.delayed(const Duration(milliseconds: 2600), () {
      if (mounted && _bubbleId == id) setState(() => _bubble = null);
    });
  }

  void _shove() {
    HapticFeedback.mediumImpact();
    ascent.shove(clock.t);
    _exp.shove();
    _say(shoveLines[_rnd.nextInt(shoveLines.length)]);
  }

  void _tapBoulder() {
    final t = clock.t;
    _taps
      ..add(t)
      ..removeWhere((x) => t - x > 3);
    if (_taps.length >= 7) {
      _taps.clear();
      ascent.slipAt = t;
      HapticFeedback.heavyImpact();
      AppScope.of(context).stats.addSlip();
      _say('It slips... as it always does.');
    } else {
      HapticFeedback.selectionClick();
    }
  }

  void _tapOwl() {
    setState(() => _owlAt = clock.t);
    AppScope.of(context).stats.addOwlTap();
    HapticFeedback.lightImpact();
    _say(owlLines[_rnd.nextInt(owlLines.length)]);
  }

  Future<void> _exit() async {
    final s = _exp.session;
    final p = Palette.of(context);
    final ok = s == null
        ? true
        : await showDialog<bool>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('LEAVE THE MOUNTAIN?'),
              content: Text(
                'The boulder will wait at the bottom. Your ${span(s.focused)} of focus still counts.',
                style: Type.text(p.ink),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: const Text('KEEP CLIMBING'),
                ),
                TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('LEAVE')),
              ],
            ),
          );
    if (ok != true || !mounted) return;
    _leaving = true;
    _exp.abandon();
    final nav = Navigator.of(context);
    if (nav.canPop()) {
      nav.pop();
    } else {
      nav.pushReplacement(MaterialPageRoute<void>(builder: (_) => const HomeScreen()));
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    final dark = p.brightness == Brightness.dark;
    ascent.dark = dark;
    final settings = AppScope.of(context).settings;
    return ListenableBuilder(
      listenable: Listenable.merge([_exp, settings]),
      builder: (context, _) {
        final s = _exp.session;
        if (s == null) return Scaffold(backgroundColor: p.background);
        final now = _exp.now();
        final resting = s.phase == Phase.rest;
        final skin = skinById(settings.skin);
        if (_planFor != s) {
          _planFor = s;
          _plan = Plan.of(
            focus: s.focusMinutes,
            rest: s.restMinutes,
            climbs: s.climbs,
            longMinutes: s.longRestMinutes,
            longEvery: s.longEvery,
          );
        }
        final day = s.overall(now);
        final short = MediaQuery.sizeOf(context).height < 560;
        final sky = Sky.at(day, night: dark);
        // The sky's bands and the slope, carried out beside a wide window.
        setPageColour(
          sky.edge,
          bands: [(0.0, sky.top), (0.17, sky.mid), (0.285, sky.low), (0.36, sky.figure)],
        );
        ascent
          ..skin = skin
          ..plan = _plan
          ..day = day;
        _sync(settings, resting, dark);
        ascent.progress = resting ? 0 : s.progress(now);
        ascent.paused = s.paused || s.waiting;
        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _exit();
          },
          child: Scaffold(
            backgroundColor: dark ? Vase.night : Vase.ink,
            body: Stack(
              fit: StackFit.expand,
              children: [
                RepaintBoundary(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 1400),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    // The view draws back from the stone to the valley (and
                    // closes in again for the climb).
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: ScaleTransition(scale: Tween(begin: 1.08, end: 1.0).animate(a), child: child),
                    ),
                    child: LayoutBuilder(
                      key: ValueKey(resting),
                      builder: (context, box) {
                        final size = box.biggest;
                        return GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapUp: (d) {
                            if (resting) {
                              if (RestPainter.owlRect(size).inflate(12).contains(d.localPosition)) _tapOwl();
                            } else {
                              final (c, r) = AscentPainter.boulderAt(size);
                              if ((d.localPosition - c).distance < r) _tapBoulder();
                            }
                          },
                          child: CustomPaint(
                            size: size,
                            painter: resting
                                ? RestPainter(
                                    clock,
                                    dark: dark,
                                    owlAt: _owlAt,
                                    skin: skin,
                                    longRest: s.isLongRest(),
                                    plan: _plan,
                                    day: day,
                                  )
                                : AscentPainter(clock, ascent),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                SafeArea(
                  child: Column(
                    children: [
                      SizedBox(height: short ? 2 : 10),
                      _TimerPill(
                        session: s,
                        now: now,
                        onTap: _exp.togglePause,
                        ink: sky.text,
                        compact: short,
                        sound: settings.sound,
                        onSound: () => settings.sound = !settings.sound,
                      ),
                      // Lines from the story: under the timer, clear of
                      // Sisyphus and his stone.
                      SizedBox(height: short ? 4 : 10),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: _bubble == null
                            ? const SizedBox(height: 44)
                            : _Bubble(key: ValueKey(_bubble), text: _bubble!),
                      ),
                      const Spacer(),
                      _Controls(
                        resting: resting,
                        night: dark,
                        compact: short,
                        onExit: _exit,
                        onSkip: () {
                          HapticFeedback.selectionClick();
                          _exp.skip();
                        },
                        onMiddle: resting ? () => setState(() => _breathing = true) : _shove,
                      ),
                      SizedBox(height: short ? 6 : 18),
                    ],
                  ),
                ),
                if (s.waiting) _Waiting(session: s, onGo: _exp.proceed),
                if (_breathing)
                  _Breathe(
                    onDone: (finished) {
                      if (finished) AppScope.of(context).stats.addBreath();
                      setState(() => _breathing = false);
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The time, big in the sky with no box around it. Tap to pause.
class _TimerPill extends StatefulWidget {
  const _TimerPill({
    required this.session,
    required this.now,
    required this.onTap,
    required this.ink,
    required this.sound,
    required this.onSound,
    this.compact = false,
  });
  final bool sound, compact;
  final VoidCallback onSound;
  final Session session;
  final DateTime now;
  final VoidCallback onTap;

  /// Ink or bone, whichever reads on the sky right now.
  final Color ink;

  @override
  State<_TimerPill> createState() => _TimerPillState();
}

class _TimerPillState extends State<_TimerPill> with SingleTickerProviderStateMixin {
  // Paused: the time breathes, so it's clearly stopped.
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  );

  // "Tap to pause" shows for the first moments of each phase.
  int _hintPhase = -1;
  DateTime _hintUntil = DateTime(0);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session, now = widget.now, fg = widget.ink;
    final resting = session.phase == Phase.rest;
    final paused = session.paused;
    if (paused && !_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    } else if (!paused && _pulse.isAnimating) {
      _pulse
        ..stop()
        ..value = 0;
    }
    if (_hintPhase != session.index) {
      _hintPhase = session.index;
      _hintUntil = now.add(const Duration(seconds: 6));
    }
    final hint = paused ? 'tap to resume' : (now.isBefore(_hintUntil) ? 'tap the timer to pause' : null);
    final label = paused
        ? 'PAUSED'
        : (resting ? (session.isLongRest() ? 'LONG REST' : 'RESTING') : 'ASCENDING');
    final sub = resting
        ? 'in the valley  ·  ${session.climb} of ${session.climbs} climbed'
        : 'climb ${session.climb} of ${session.climbs}';
    final shadow = [
      Shadow(color: (fg == Vase.ink ? Vase.bone : Vase.ink).withValues(alpha: 0.25), blurRadius: 12),
    ];
    Widget icon(IconData i, String tip, VoidCallback onTap, {bool on = true}) => Semantics(
      button: true,
      label: tip,
      child: InkResponse(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        radius: 24,
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(i, size: 22, color: fg.withValues(alpha: on ? 0.9 : 0.5)),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          icon(
            widget.sound ? Icons.volume_up_rounded : Icons.volume_off_rounded,
            widget.sound ? 'Turn sound off' : 'Turn sound on',
            widget.onSound,
            on: widget.sound,
          ),
          Expanded(
            child: Semantics(
              button: true,
              label: paused ? 'Resume timer' : 'Pause timer',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  widget.onTap();
                },
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 900),
                  style: TextStyle(color: fg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(height: widget.compact ? 2 : 10),
                      Text(
                        label,
                        style: Type.label(
                          fg,
                          size: 14,
                          weight: FontWeight.w700,
                        ).copyWith(letterSpacing: 6, shadows: shadow),
                      ),
                      FadeTransition(
                        opacity: Tween(begin: 1.0, end: 0.35).animate(_pulse),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            clock(session.remaining(now)),
                            style: Type.number(fg, size: widget.compact ? 52 : 84, weight: FontWeight.w500)
                                .copyWith(
                                  height: 1.05,
                                  shadows: shadow,
                                  fontFeatures: const [FontFeature.tabularFigures()],
                                ),
                          ),
                        ),
                      ),
                      // Progress through this phase: an incised line with a
                      // gold run.
                      SizedBox(
                        width: 170,
                        height: 3,
                        child: Stack(
                          children: [
                            Container(color: fg.withValues(alpha: 0.22)),
                            FractionallySizedBox(
                              widthFactor: session.progress(now),
                              child: Container(color: fg == Vase.ink ? Vase.ink : Vase.gold),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(height: widget.compact ? 4 : 8),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 400),
                        child: Text(
                          hint ?? sub,
                          key: ValueKey(hint ?? sub),
                          style: Type.text(
                            fg.withValues(alpha: hint != null ? 1 : 0.85),
                            size: 13.5,
                            weight: hint != null ? FontWeight.w600 : FontWeight.w500,
                          ).copyWith(shadows: shadow),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          icon(
            paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
            paused ? 'Resume' : 'Pause',
            widget.onTap,
          ),
        ],
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.resting,
    required this.night,
    required this.onExit,
    required this.onSkip,
    required this.onMiddle,
    this.compact = false,
  });
  final bool resting, night, compact;
  final VoidCallback onExit, onSkip, onMiddle;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _GlassButton(icon: Icons.close, label: 'Exit', onTap: onExit, compact: compact),
        _GlassButton(
          icon: resting ? Icons.air : Icons.bolt,
          label: resting ? 'Breathe' : 'Motivate',
          onTap: onMiddle,
          big: true,
          compact: compact,
        ),
        _GlassButton(icon: Icons.skip_next_rounded, label: 'Skip', onTap: onSkip, compact: compact),
      ],
    );
  }
}

/// A flat round button: an ink disc with an incised bone ring (the middle
/// one is gold). Reads on the slope and the meadow, by day and night.
class _GlassButton extends StatelessWidget {
  const _GlassButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.big = false,
    this.compact = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool big, compact;

  @override
  Widget build(BuildContext context) {
    final d = compact ? (big ? 58.0 : 48.0) : (big ? 74.0 : 58.0);
    final ring = big ? Vase.gold : Vase.bone.withValues(alpha: 0.5);
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Material(
              color: big ? Vase.clay : Vase.ink.withValues(alpha: 0.88),
              shape: CircleBorder(
                side: BorderSide(color: ring, width: big ? 2 : 1.2),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: SizedBox(
                  width: d,
                  height: d,
                  child: Icon(icon, color: big ? Vase.ink : Vase.bone, size: big ? 32 : 24),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Vase.ink.withValues(alpha: 0.75),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(label.toUpperCase(), style: Type.label(Vase.bone, size: 10.5)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({super.key, required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 44),
      margin: const EdgeInsets.symmetric(horizontal: 28),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: BoxDecoration(
        color: Vase.ink.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Vase.gold.withValues(alpha: 0.7)),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: Type.title(Vase.bone, size: 15, weight: FontWeight.w600).copyWith(letterSpacing: 1.2),
      ),
    );
  }
}

/// Auto-continue off: the next phase waits for a tap.
class _Waiting extends StatelessWidget {
  const _Waiting({required this.session, required this.onGo});
  final Session session;
  final VoidCallback onGo;

  @override
  Widget build(BuildContext context) {
    final rest = session.phase == Phase.rest;
    return Container(
      color: Vase.ink.withValues(alpha: 0.72),
      alignment: Alignment.center,
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            rest ? 'The stone rolls back\nto the valley.' : 'The stone waits\nat the bottom.',
            textAlign: TextAlign.center,
            style: Type.title(Vase.bone, size: 22),
          ),
          const SizedBox(height: 24),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Vase.clay,
              shape: const StadiumBorder(side: BorderSide(color: Vase.gold, width: 1.2)),
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 16),
            ),
            onPressed: onGo,
            child: Text(rest ? 'REST' : 'CLIMB AGAIN', style: Type.label(Vase.ink, size: 14)),
          ),
        ],
      ),
    );
  }
}

/// A short guided breath at rest: in 4, hold 2, out 6, three times.
class _Breathe extends StatefulWidget {
  const _Breathe({required this.onDone});

  /// Called with true when the three breaths were finished.
  final ValueChanged<bool> onDone;

  @override
  State<_Breathe> createState() => _BreatheState();
}

class _BreatheState extends State<_Breathe> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 36))
    ..forward().whenComplete(() => widget.onDone(true));

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => widget.onDone(false),
      child: Container(
        color: Vase.ink.withValues(alpha: 0.78),
        alignment: Alignment.center,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = (_c.value * 36) % 12;
            final (word, size) = t < 4
                ? ('breathe in', 0.45 + 0.55 * Curves.easeInOut.transform(t / 4))
                : t < 6
                ? ('hold', 1.0)
                : ('breathe out', 1 - 0.55 * Curves.easeInOut.transform((t - 6) / 6));
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 220 * size,
                  height: 220 * size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Vase.clay,
                    border: Border.all(color: Vase.gold, width: 2),
                  ),
                ),
                const SizedBox(height: 30),
                Text(
                  word.toUpperCase(),
                  style: Type.label(Vase.bone, size: 16, weight: FontWeight.w400).copyWith(letterSpacing: 6),
                ),
                const SizedBox(height: 8),
                Text('tap to stop', style: Type.text(Vase.bone.withValues(alpha: 0.7), size: 12.5)),
              ],
            );
          },
        ),
      ),
    );
  }
}
