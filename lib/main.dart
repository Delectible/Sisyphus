import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/alerts.dart';
import 'core/browser.dart' as browser;
import 'core/expedition.dart';
import 'core/laurels.dart';
import 'core/opening.dart';
import 'core/settings.dart';
import 'core/stats.dart';
import 'scene/gpu.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  } catch (_) {
    // Browsers mostly can't lock the screen's turn.
  }
  // The scenes' shader programs; a device that's slow with them starts without.
  final art = Future.wait([
    if (!browser.stuckBefore) Gpu.load(),
    Gpu.fetchAll(),
  ]).timeout(const Duration(seconds: kIsWeb ? 20 : 4), onTimeout: () => const []);
  final prefs = await SharedPreferences.getInstance();
  await Alerts.instance.init();
  final settings = Settings(prefs);
  final stats = Stats(prefs);
  final expedition = Expedition(prefs, settings, stats, alerts: Alerts.instance);
  final laurels = LaurelWatch(prefs, stats);
  // (The website shows its words while the scene is still on its way.)
  if (!kIsWeb) await art;
  runApp(SisyphusApp(settings: settings, stats: stats, expedition: expedition, laurels: laurels));
  if (kIsWeb) unawaited(art.whenComplete(Opening.ready));
}
