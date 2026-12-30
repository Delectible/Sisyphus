import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/expedition.dart';
import '../core/format.dart';
import '../core/laurels.dart';
import '../core/opening.dart';
import '../core/page_colour.dart';
import '../core/window.dart';
import '../core/page_change.dart';
import '../core/plan.dart';
import '../core/scope.dart';
import '../core/session.dart';
import '../core/settings.dart';
import '../core/stats.dart';
import '../core/theme.dart';
import '../scene/clock.dart';
import '../scene/gpu.dart';
import '../scene/home.dart';
import '../scene/kit.dart';
import '../scene/sky.dart';
import '../widgets/common.dart';
import 'climb_screen.dart';
import 'laurels_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';
import 'summit_screen.dart';

/// Home is one painting: sky, sun, and the mountain of the next session,
/// its outline the plan itself (a slope per climb, a ledge per rest, the
/// summit where it ends). Sisyphus waits at its foot.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.resume = false});

  /// A session is under way: home leads back to it instead of a new one.
  final bool resume;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin, RouteAware {
  // Begin was pressed before the website's scene was there.
  bool _wanted = false;

  // The mountain eases from one plan's shape to the next.
  late final _shape = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
  List<double> _from = Plan.standard.profile(HomeLayout.samples);
  List<double> _to = Plan.standard.profile(HomeLayout.samples);

  // Begin: the view closes in on Sisyphus, then the climb takes over.
  late final _go = AnimationController(vsync: this, duration: const Duration(milliseconds: 760));
  bool _going = false;
  late bool _resume = widget.resume;

  // In the browser the scene first lies still over the page's own picture
  // of it; then your mountains, the words and the buttons join it.
  late final _arrive = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 550),
    value: Opening.done.value ? 1 : 0,
  );
  void _shown() => setState(() {});

  // The scene over the website's opening picture, from next to nothing.
  late final _melt = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: Opening.drawn.value ? 1 : 0.01,
  );
  void _drawn() {
    if (_wanted || !Opening.same) _melt.duration = const Duration(milliseconds: 150);
    _melt.forward().whenComplete(Opening.finish);
  }

  void _opened() {
    setState(() {});
    clock.start();
    _replan();
    _arrive.forward();
    if (_wanted) unawaited(_begin());
    _warm();
  }

  // Everything the climb needs, made ready while home is on screen.
  void _warm() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (mounted) unawaited(Gpu.warmUp(night: Theme.of(context).brightness == Brightness.dark));
  });

  // The painting moves (clouds, birds, fires) while home is on top.
  final clock = SceneClock()..calm = true;
  late final AppLifecycleListener _life = AppLifecycleListener(
    onShow: _wake,
    onResume: _wake,
    onHide: clock.stop,
    onPause: clock.stop,
  );
  bool _covered = false;
  void _wake() {
    if (!_covered && Opening.done.value) clock.start();
  }

  Settings? _settings;

  Color _edge = Vase.clay;

  @override
  void initState() {
    super.initState();
    _life;
    if (Opening.done.value) {
      clock.start();
      _warm();
    } else {
      Opening.done.addListener(_opened);
      Opening.scene.addListener(_shown);
      Opening.drawn.addListener(_drawn);
    }
  }

  @override
  void didPushNext() {
    _covered = true;
    // Moving until the next page has covered it.
    Future<void>.delayed(const Duration(milliseconds: 700), () {
      if (mounted && _covered) clock.stop();
    });
  }

  @override
  void didPopNext() {
    _covered = false;
    clock.start();
    setPageColour(_edge);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != null) routes.subscribe(this, route);
    final s = AppScope.of(context).settings;
    clock
      ..still = s.stillScenes
      ..fps = s.fps;
    if (_settings != s) {
      _settings?.removeListener(_replan);
      _settings = s..addListener(_replan);
      _replan();
    }
  }

  @override
  void dispose() {
    routes.unsubscribe(this);
    _settings?.removeListener(_replan);
    _life.dispose();
    clock.dispose();
    _shape.dispose();
    _go.dispose();
    _arrive.dispose();
    Opening.done.removeListener(_opened);
    Opening.scene.removeListener(_shown);
    Opening.drawn.removeListener(_drawn);
    _melt.dispose();
    super.dispose();
  }

  static Plan _plan(Settings s) => Plan.of(
    focus: s.focus,
    rest: s.rest,
    climbs: s.climbs,
    longMinutes: s.longRest ? s.longMinutes : 0,
    longEvery: s.longEvery,
  );

  void _replan() {
    if (!Opening.done.value) return;
    final next = _plan(_settings!).profile(HomeLayout.samples);
    if (_same(next, _to)) return;
    _from = _lerp(_from, _to, Curves.easeInOutCubic.transform(_shape.value));
    _to = next;
    _shape.forward(from: 0);
  }

  static bool _same(List<double> a, List<double> b) {
    for (var i = 0; i < a.length; i++) {
      if ((a[i] - b[i]).abs() > 1e-6) return false;
    }
    return true;
  }

  static List<double> _lerp(List<double> a, List<double> b, double t) => [
    for (var i = 0; i < a.length; i++) a[i] + (b[i] - a[i]) * t,
  ];

  Future<void> _begin() async {
    if (_going) return;
    if (!Opening.done.value) {
      _wanted = true;
      return;
    }
    final scope = AppScope.of(context);
    unawaited(HapticFeedback.mediumImpact());
    _going = true;
    if (!_resume) scope.expedition.begin();
    clock.calm = false;
    await _go.forward(from: 0);
    if (!mounted) return;
    // (It may have reached the summit while home was open.)
    final over = scope.expedition.session?.finished ?? false;
    await Navigator.of(
      context,
    ).push(veilRoute(over ? const SummitScreen() : const ClimbScreen(), homeVeil(context)));
    _going = false;
    clock.calm = true;
    if (!mounted) return;
    setState(() => _resume = false);
    _go.value = 0;
  }

  void _push(Widget w) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => w));

  @override
  Widget build(BuildContext context) {
    final scope = AppScope.of(context);
    final s = scope.settings, stats = scope.stats;
    final night = Theme.of(context).brightness == Brightness.dark;
    final sky = Sky.home(night: night);
    final groundCol = homeGround(night: night);
    const onGround = Vase.bone;
    setPageColour(_edge = sky.edge);
    if (!Opening.done.value) {
      Opening.same = Theme.of(context).brightness == MediaQuery.platformBrightnessOf(context);
    }
    return Scaffold(
      // (The opening's steps rebuild this: see _shown, _opened.)
      backgroundColor: Opening.done.value ? groundCol : Colors.transparent,
      body: LayoutBuilder(
        builder: (context, box) {
          final w = box.maxWidth, h = box.maxHeight;
          // A phone on its side: the painting on the left, the plan and
          // Begin on the right, no quote.
          final wide = w > h * 1.15 && h < 600;
          final pw = wide ? math.min(w * 0.56, h * 1.15) : w;
          final sw = HomeLayout.scene(pw, h, side: wide);
          double sceneX(double f) => pw / 2 + (f - 0.5) * sw;
          final figure = Offset(
            sceneX(HomeLayout.stoneX - HomeLayout.stoneR * 0.9),
            h * HomeLayout.ground - sw * 0.07,
          );
          return AnimatedBuilder(
            animation: _go,
            builder: (context, child) {
              final g = Curves.easeInCubic.transform(_go.value);
              return Stack(
                fit: StackFit.expand,
                children: [
                  Transform(
                    transform: Matrix4.identity()
                      ..translateByDouble(figure.dx, figure.dy, 0, 1)
                      ..scaleByDouble(1 + 3.2 * g, 1 + 3.2 * g, 1, 1)
                      ..translateByDouble(-figure.dx, -figure.dy, 0, 1),
                    child: child,
                  ),
                  if (g > 0)
                    // The climb's veil takes over from here: the same colour,
                    // and as wide as the window.
                    IgnorePointer(
                      child: FullBleed(
                        builder: (context, _) =>
                            ColoredBox(color: homeVeil(context).withValues(alpha: smooth((g - 0.35) / 0.65))),
                      ),
                    ),
                ],
              );
            },
            child: ListenableBuilder(
              listenable: Listenable.merge([s, stats, _shape]),
              builder: (context, _) {
                final profile = _lerp(_from, _to, Curves.easeInOutCubic.transform(_shape.value));
                // (Until the first picture has gone, the plan drawn in it.)
                final plan = _plan(s), shown = Opening.done.value ? plan : Plan.standard;
                final done = _shape.isAnimating || _shape.value < 1 ? _shape.value : 1.0;
                final summit = DateTime.now().add(Duration(minutes: plan.total.round()));
                final groundY = h * HomeLayout.ground;
                final peakTop =
                    groundY -
                    (HomeLayout.ground - HomeLayout.peakY) *
                        HomeLayout.refH /
                        HomeLayout.refW *
                        sw *
                        profile.last;
                final labelRight = w - sceneX(HomeLayout.summitX) + 14;
                final topBar = Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      _TopButton(
                        icon: Icons.leaderboard_outlined,
                        label: 'Stats',
                        color: wide ? onGround : sky.text,
                        onTap: () => _push(const StatsScreen()),
                      ),
                      const Spacer(),
                      _TopButton(
                        icon: Icons.emoji_events_outlined,
                        label: 'Laurels',
                        color: wide ? onGround : sky.text,
                        onTap: () => _push(const LaurelsScreen()),
                      ),
                      const Spacer(),
                      _TopButton(
                        icon: Icons.tune,
                        label: 'Settings',
                        color: wide ? onGround : sky.text,
                        onTap: () => _push(const SettingsScreen()),
                      ),
                    ],
                  ),
                );
                Widget title(Color c, double size) => GestureDetector(
                  onLongPress: () {
                    HapticFeedback.mediumImpact();
                    ScaffoldMessenger.of(
                      context,
                    ).showSnackBar(const SnackBar(content: Text('Roll the stone. Rest. Roll again.')));
                  },
                  child: Text(
                    'SISYPHUS',
                    style: Type.title(c, size: size, weight: FontWeight.w700),
                  ),
                );
                final foot = _Foot(
                  settings: s,
                  stats: stats,
                  plan: plan,
                  ink: onGround,
                  ground: groundCol,
                  night: night,
                  onBegin: _begin,
                  under: _resume ? scope.expedition : null,
                  onStats: () => _push(const StatsScreen()),
                );
                final painting = Stack(
                  fit: StackFit.expand,
                  children: [
                    if (Opening.scene.value)
                      FadeTransition(
                        opacity: _melt,
                        child: FullBleed(
                          builder: (context, past) => CustomPaint(
                            painter: HomePainter(
                              clock,
                              arrive: _arrive,
                              middle: past + pw / 2,
                              groundY: groundY,
                              width: sw,
                              go: _go,
                              profile: profile,
                              plan: shown,
                              settled:
                                  _to.length == profile.length &&
                                  (done == 1 || done == 0 && !_shape.isAnimating),
                              grow: _shape.isAnimating ? done : 1,
                              sky: sky,
                              skin: skinById(s.skin),
                              range: [for (final r in stats.recent.take(6)) planOf(r)],
                            ),
                          ),
                        ),
                      ),
                  ],
                );
                final summitLabel = Positioned(
                  right: labelRight,
                  top: peakTop - 46,
                  child: FadeTransition(
                    opacity: kAlwaysCompleteAnimation,
                    child: IgnorePointer(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text('SUMMIT', style: Type.label(sky.text, size: 10.5)),
                          Text(
                            timeOfDay(summit),
                            style: Type.number(sky.text, size: 17, weight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
                if (wide) {
                  return Stack(
                    fit: StackFit.expand,
                    children: [
                      painting,
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [groundCol.withValues(alpha: 0), groundCol],
                            stops: [(pw - h * HomeLayout.meltFrom) / w, (pw + h * HomeLayout.meltTo) / w],
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          SizedBox(width: pw),
                          Expanded(
                            child: FadeTransition(
                              opacity: kAlwaysCompleteAnimation,
                              child: SafeArea(
                                left: false,
                                child: Column(
                                  children: [
                                    topBar,
                                    title(onGround, 28),
                                    Expanded(child: foot),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (!_resume) summitLabel,
                    ],
                  );
                }
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    painting,
                    if (!_resume) summitLabel,
                    FadeTransition(
                      opacity: kAlwaysCompleteAnimation,
                      child: SafeArea(
                        child: Column(
                          children: [
                            topBar,
                            SizedBox(height: h * 0.025),
                            title(sky.text, 36),
                            const SizedBox(height: 6),
                            Text(
                              'One must imagine Sisyphus happy.',
                              style: Type.title(
                                sky.text,
                                size: 14,
                                weight: FontWeight.w400,
                              ).copyWith(letterSpacing: 1.2),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              'Albert Camus',
                              style: Type.text(sky.text.withValues(alpha: 0.75), size: 12),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      top: groundY,
                      bottom: 0,
                      child: FadeTransition(
                        opacity: kAlwaysCompleteAnimation,
                        child: SafeArea(top: false, child: foot),
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}

/// The shape of a finished session, from what was saved about it.
Plan planOf(SessionRecord r) => Plan.record(
  focus: r.focus,
  length: r.end.difference(r.start),
  climbsDone: r.climbsDone,
  climbsPlanned: r.climbsPlanned,
  focusMinutes: r.focusMinutes,
  restMinutes: r.restMinutes,
);

/// The sky's haze that home and the climb pass through on the way to each
/// other.
Color homeVeil(BuildContext context) =>
    Sky.at(0, night: Theme.of(context).brightness == Brightness.dark).haze;

class _TopButton extends StatelessWidget {
  const _TopButton({required this.icon, required this.label, required this.onTap, required this.color});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      onPressed: onTap,
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      icon: Icon(icon, size: 19, color: color),
      label: Text(label.toUpperCase(), style: Type.label(color, size: 11)),
    );
  }
}

/// The foot of the vase: the presets, the plan in one line, Begin.
class _Foot extends StatelessWidget {
  const _Foot({
    required this.settings,
    required this.stats,
    required this.plan,
    required this.ink,
    required this.ground,
    required this.night,
    required this.onBegin,
    required this.onStats,
    this.under,
  });

  /// The session under way that Begin leads back to, if any.
  final Expedition? under;
  final Settings settings;
  final Stats stats;
  final Plan plan;
  final Color ink, ground;
  final bool night;
  final VoidCallback onBegin, onStats;

  @override
  Widget build(BuildContext context) {
    final s = settings;
    const presets = [('Classic', 25, 5), ('Deep', 50, 10), ('Brief', 15, 3)];
    final line = [
      '${s.focus} focus',
      '${s.rest} rest',
      '${s.climbs} ${s.climbs == 1 ? 'climb' : 'climbs'}',
      ?s.label,
    ].join('  ·  ');
    return LayoutBuilder(
      builder: (context, box) {
        final tight = box.maxHeight < 210;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Column(
            children: [
              SizedBox(height: tight ? 4 : 8),
              KeyBand(color: ink.withValues(alpha: 0.6), height: 14, unit: 2.6),
              SizedBox(height: tight ? 2 : 6),
              if (under case final under?)
                _UnderWay(under, ink: ink)
              else ...[
                Row(
                  children: [
                    for (final (name, f, r) in presets)
                      Expanded(
                        child: _Preset(
                          name: name,
                          sub: '$f / $r',
                          on: s.focus == f && s.rest == r,
                          ink: ink,
                          onTap: () {
                            HapticFeedback.selectionClick();
                            s.preset(f, r);
                          },
                        ),
                      ),
                  ],
                ),
                Semantics(
                  button: true,
                  label: 'Change the plan: $line',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => showPlanSheet(context),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              line,
                              overflow: TextOverflow.ellipsis,
                              style: Type.text(ink, size: 14.5, weight: FontWeight.w500),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(Icons.expand_more, size: 18, color: ink.withValues(alpha: 0.7)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              const Spacer(),
              SizedBox(
                width: double.infinity,
                child: _BeginButton(night: night, back: under != null, onTap: onBegin),
              ),
              SizedBox(height: tight ? 4 : 10),
              if (stats.sessions > 0)
                GestureDetector(
                  onTap: onStats,
                  behavior: HitTestBehavior.opaque,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      '${stats.mountains} ${stats.mountains == 1 ? 'mountain' : 'mountains'} climbed'
                      '  ·  ${hours(stats.focus)} h of focus',
                      style: Type.label(ink.withValues(alpha: 0.7), size: 10.5),
                    ),
                  ),
                )
              else
                const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}

class _Preset extends StatelessWidget {
  const _Preset({
    required this.name,
    required this.sub,
    required this.on,
    required this.ink,
    required this.onTap,
  });
  final String name, sub;
  final bool on;
  final Color ink;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: on,
      label: '$name, $sub',
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              Text(name.toUpperCase(), style: Type.label(ink.withValues(alpha: on ? 1 : 0.82), size: 11.5)),
              const SizedBox(height: 1),
              Text(sub, style: Type.text(ink.withValues(alpha: on ? 0.9 : 0.74), size: 12)),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 2,
                width: on ? 28 : 0,
                color: Vase.gold,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Where the session under way has got to.
class _UnderWay extends StatelessWidget {
  const _UnderWay(this.expedition, {required this.ink});
  final Expedition expedition;
  final Color ink;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: expedition,
    builder: (context, _) {
      final s = expedition.session;
      if (s == null) return const SizedBox.shrink();
      final what = s.finished
          ? 'The summit is reached'
          : '${s.phase == Phase.rest ? 'Rest after climb' : 'Climb'} ${s.climb} of ${s.climbs}';
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Column(
          children: [
            Text(
              s.finished
                  ? 'DONE'
                  : s.paused
                  ? 'PAUSED'
                  : s.waiting
                  ? 'WAITING'
                  : 'UNDER WAY',
              style: Type.label(ink, size: 11.5),
            ),
            if (!s.finished)
              Text(
                clock(s.remaining(expedition.now())),
                style: Type.number(ink, size: 34, weight: FontWeight.w600),
              ),
            Text(what, style: Type.text(ink.withValues(alpha: 0.9), size: 14.5)),
          ],
        ),
      );
    },
  );
}

class _BeginButton extends StatelessWidget {
  const _BeginButton({required this.night, required this.back, required this.onTap});
  final bool night, back;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = night ? const Color(0xFF8E4527) : Vase.clay;
    const fg = Color(0xFFFFF4DE);
    return Material(
      color: bg,
      shape: const StadiumBorder(side: BorderSide(color: Vase.gold, width: 1.2)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.landscape_outlined, size: 18, color: fg),
              const SizedBox(width: 10),
              Text(
                back ? 'BACK TO THE MOUNTAIN' : 'BEGIN THE ASCENT',
                style: Type.label(fg, size: 14, weight: FontWeight.w700),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The exact numbers and the label, as a sheet over home.
Future<void> showPlanSheet(BuildContext context) {
  final s = AppScope.of(context).settings;
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => ListenableBuilder(
      listenable: s,
      builder: (context, _) {
        final p = Palette.of(context);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 0, 14, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('THE PLAN', style: Type.label(p.ink, size: 13)),
                ),
                _Stepper(
                  label: 'Ascent',
                  hint: 'focus',
                  value: s.focus,
                  unit: 'min',
                  onChanged: (v) => s.focus = v,
                  min: Settings.minFocus,
                  max: Settings.maxFocus,
                  step: (v, up) => up ? (v < 10 ? 1 : 5) : (v <= 10 ? 1 : 5),
                ),
                Divider(height: 1, color: p.line),
                _Stepper(
                  label: 'Rest',
                  hint: 'break',
                  value: s.rest,
                  unit: 'min',
                  onChanged: (v) => s.rest = v,
                  min: Settings.minRest,
                  max: Settings.maxRest,
                  step: (v, up) => up ? (v < 10 ? 1 : 5) : (v <= 10 ? 1 : 5),
                ),
                Divider(height: 1, color: p.line),
                _Stepper(
                  label: 'Climbs',
                  hint: 'rounds',
                  value: s.climbs,
                  unit: '',
                  onChanged: (v) => s.climbs = v,
                  min: Settings.minClimbs,
                  max: Settings.maxClimbs,
                  step: (v, up) => 1,
                ),
                const SizedBox(height: 14),
                _Labels(settings: s),
                const SizedBox(height: 10),
                Text(
                  s.longRest
                      ? 'A ${s.longMinutes} min long rest after every ${s.longEvery} climbs (Settings).'
                      : 'Long rests are in Settings.',
                  style: Type.text(p.muted, size: 12.5),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _Stepper extends StatelessWidget {
  const _Stepper({
    required this.label,
    required this.hint,
    required this.value,
    required this.unit,
    required this.onChanged,
    required this.min,
    required this.max,
    required this.step,
  });

  final String label, hint, unit;
  final int value, min, max;
  final ValueChanged<int> onChanged;
  final int Function(int value, bool up) step;

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label.toUpperCase(), style: Type.label(p.ink, size: 13)),
                Text(hint, style: Type.text(p.muted, size: 12.5)),
              ],
            ),
          ),
          _RoundButton(
            icon: Icons.remove,
            label: 'Less $label',
            enabled: value > min,
            onStep: () => onChanged(math.max(min, value - step(value, false))),
          ),
          SizedBox(
            width: 78,
            child: Column(
              children: [
                Text('$value', style: Type.number(p.ink, size: 26)),
                if (unit.isNotEmpty) Text(unit, style: Type.text(p.muted, size: 11)),
              ],
            ),
          ),
          _RoundButton(
            icon: Icons.add,
            label: 'More $label',
            enabled: value < max,
            onStep: () => onChanged(math.min(max, value + step(value, true))),
          ),
        ],
      ),
    );
  }
}

/// +/- that repeats while held.
class _RoundButton extends StatefulWidget {
  const _RoundButton({required this.icon, required this.label, required this.enabled, required this.onStep});
  final IconData icon;
  final String label;
  final bool enabled;
  final VoidCallback onStep;

  @override
  State<_RoundButton> createState() => _RoundButtonState();
}

class _RoundButtonState extends State<_RoundButton> {
  Timer? _repeat;

  void _stop() {
    _repeat?.cancel();
    _repeat = null;
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    return Semantics(
      button: true,
      label: widget.label,
      child: GestureDetector(
        onTap: widget.enabled
            ? () {
                HapticFeedback.selectionClick();
                widget.onStep();
              }
            : null,
        onLongPressStart: widget.enabled
            ? (_) => _repeat = Timer.periodic(const Duration(milliseconds: 110), (_) {
                if (!mounted) return _stop();
                widget.onStep();
              })
            : null,
        onLongPressEnd: (_) => _stop(),
        child: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: widget.enabled ? p.ink.withValues(alpha: 0.4) : p.line),
          ),
          child: Icon(widget.icon, size: 20, color: widget.enabled ? p.ink : p.muted.withValues(alpha: 0.4)),
        ),
      ),
    );
  }
}

/// What the next session is for: label chips (tap to pick, long press to
/// remove, + to add).
class _Labels extends StatelessWidget {
  const _Labels({required this.settings});
  final Settings settings;

  Future<void> _add(BuildContext context) async {
    final ctrl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('NEW LABEL'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLength: 18,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Reading, Code, Thesis...'),
          onSubmitted: (v) => Navigator.pop(context, v),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          TextButton(onPressed: () => Navigator.pop(context, ctrl.text), child: const Text('ADD')),
        ],
      ),
    );
    if (name != null) settings.addLabel(name);
  }

  Future<void> _remove(BuildContext context, String name) async {
    unawaited(HapticFeedback.mediumImpact());
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('REMOVE "${name.toUpperCase()}"?'),
        content: const Text('Its past focus stays in the ledger.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('KEEP')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('REMOVE')),
        ],
      ),
    );
    if (ok == true) settings.removeLabel(name);
  }

  @override
  Widget build(BuildContext context) {
    final p = Palette.of(context);
    Widget chip(String text, bool on, VoidCallback onTap, {VoidCallback? onLong, IconData? icon}) => Padding(
      padding: const EdgeInsets.only(right: 8, bottom: 8),
      child: Material(
        color: on ? p.ink : Colors.transparent,
        shape: StadiumBorder(side: BorderSide(color: on ? p.ink : p.line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          onLongPress: onLong,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 40, minWidth: 44),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon != null) Icon(icon, size: 16, color: on ? p.background : p.muted),
                  if (text.isNotEmpty)
                    Text(
                      text,
                      style: Type.text(on ? p.background : p.ink, size: 14, weight: FontWeight.w500),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('FOR', style: Type.label(p.muted, size: 10.5)),
        const SizedBox(height: 8),
        Wrap(
          children: [
            for (final l in settings.labels)
              chip(
                l,
                settings.label == l,
                () => settings.label = settings.label == l ? null : l,
                onLong: () => _remove(context, l),
              ),
            chip('', false, () => _add(context), icon: Icons.add),
          ],
        ),
      ],
    );
  }
}
