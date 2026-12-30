import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import 'core/page_colour.dart';
import 'core/ambience.dart';
import 'core/expedition.dart';
import 'core/laurels.dart';
import 'core/opening.dart';
import 'core/scope.dart';
import 'core/screen_rate.dart';
import 'core/settings.dart';
import 'core/stats.dart';
import 'core/theme.dart';
import 'scene/clock.dart';
import 'scene/gpu.dart';
import 'screens/climb_screen.dart';
import 'screens/home_screen.dart';
import 'widgets/laurel.dart';

class SisyphusApp extends StatefulWidget {
  const SisyphusApp({
    super.key,
    required this.settings,
    required this.stats,
    required this.expedition,
    required this.laurels,
  });

  final Settings settings;
  final Stats stats;
  final Expedition expedition;
  final LaurelWatch laurels;

  @override
  State<SisyphusApp> createState() => _SisyphusAppState();
}

class _SisyphusAppState extends State<SisyphusApp> with WidgetsBindingObserver {
  // A session left running opens straight onto the mountain. The website
  // opens on home (it's what its opening picture shows), with the way back.
  late final Widget _home = widget.expedition.session == null
      ? const HomeScreen()
      : kIsWeb
      ? const HomeScreen(resume: true)
      : const ClimbScreen();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _screenRate();
    widget.settings.addListener(_screenRate);
    SceneClock.watch();
    Opening.watch();
    SceneClock.touched();
  }

  void _screenRate() => ScreenRate.ask(fast: widget.settings.fps > 60 && !widget.settings.stillScenes);

  @override
  void dispose() {
    widget.settings.removeListener(_screenRate);
    _relayout?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Timer? _relayout;
  bool _away = false;

  /// The browser: text laid out while the window is changing size can keep
  /// a wrong measure. Once it settles, everything is laid out again, once.
  @override
  void didChangeMetrics() {
    if (!kIsWeb) return;
    _relayout?.cancel();
    _relayout = Timer(const Duration(milliseconds: 700), () {
      if (mounted) unawaited(WidgetsBinding.instance.reassembleApplication());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // In a browser "inactive" is another window in front; the page is
    // still in view.
    final shown = state == AppLifecycleState.resumed || (kIsWeb && state == AppLifecycleState.inactive);
    SceneClock.behind(state != AppLifecycleState.resumed);
    // Ready-made art can be lost with the screen while the app is away.
    if (state == AppLifecycleState.paused) _away = true;
    if (state == AppLifecycleState.resumed && _away) {
      _away = false;
      Gpu.refresh();
    }
    widget.expedition.setForeground(shown);
    if (state == AppLifecycleState.resumed || state == AppLifecycleState.paused) {
      Ambience.instance.suspend(!shown);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      settings: widget.settings,
      stats: widget.stats,
      expedition: widget.expedition,
      laurels: widget.laurels,
      child: ListenableBuilder(
        listenable: widget.settings,
        builder: (context, _) => MaterialApp(
          title: 'Sisyphus',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Palette.light),
          darkTheme: buildTheme(Palette.dark),
          themeMode: widget.settings.theme,
          home: _home,
          navigatorObservers: [routes],
          builder: (context, child) {
            Gpu.dpr = math.min(3, MediaQuery.devicePixelRatioOf(context));
            return Listener(
              behavior: HitTestBehavior.translucent,
              onPointerHover: (_) => SceneClock.touched(),
              onPointerDown: (_) => SceneClock.touched(),
              child: Stack(
                children: [
                  child!,
                  LaurelBanner(watch: widget.laurels),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
