import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sisyphus/core/expedition.dart';
import 'package:sisyphus/core/settings.dart';
import 'package:sisyphus/core/stats.dart';

void main() {
  Future<(SharedPreferences, Stats)> fresh([Map<String, Object> was = const {}]) async {
    SharedPreferences.setMockInitialValues(was);
    final p = await SharedPreferences.getInstance();
    return (p, Stats(p));
  }

  // (Tells only where the clocks change: also run with TZ=Europe/Paris.)
  test('a streak holds on every morning of the year', () async {
    final (_, stats) = await fresh();
    for (var d = 0; d < 365; d++) {
      expect(stats.streak(DateTime(2026, 1, 1 + d, 8)), d, reason: '${DateTime(2026, 1, 1 + d)}');
      stats.addFocus(const Duration(minutes: 25), DateTime(2026, 1, 1 + d, 12));
    }
  });

  test('a climb over midnight counts for both days', () async {
    final (_, stats) = await fresh();
    stats.addFocus(const Duration(minutes: 25), DateTime(2026, 11, 6, 0, 10));
    expect(stats.daily, {'2026-11-05': 15 * 60, '2026-11-06': 10 * 60});
    expect(stats.focus, const Duration(minutes: 25));
  });

  test('ending at midnight counts for the day before', () async {
    final (_, stats) = await fresh();
    stats.addFocus(const Duration(minutes: 25), DateTime(2026, 11, 6));
    expect(stats.daily, {'2026-11-05': 25 * 60});
  });

  test('at a faster debug speed, midnight is split by the clock', () async {
    final (prefs, stats) = await fresh();
    final settings = Settings(prefs)
      ..debugOpen = true
      ..speed = 60;
    var t = DateTime(2026, 11, 5, 23, 59, 50);
    final exp = Expedition(prefs, settings, stats)..now = () => t;
    addTearDown(exp.dispose);
    exp.begin();
    t = DateTime(2026, 11, 6, 0, 0, 10);
    exp.togglePause();
    expect(stats.daily, {'2026-11-05': 600, '2026-11-06': 600});
  });

  test('one broken value costs only itself, and the old save is kept', () async {
    final raw = jsonEncode({
      'mountains': 7,
      'ascents': 'many',
      'focus': 3600,
      'daily': {'2026-11-05': 3600, '2026-11-06': 'x', 'soon': 60},
      'recent': [
        {'s': 1},
      ],
    });
    final (prefs, stats) = await fresh({'stats': raw});
    expect(stats.mountains, 7);
    expect(stats.ascents, 0);
    expect(stats.focus, const Duration(hours: 1));
    expect(stats.daily, {'2026-11-05': 3600});
    stats.addAscent();
    expect(prefs.getString('stats_broken'), raw);
  });
}
