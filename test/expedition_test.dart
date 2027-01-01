import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sisyphus/core/expedition.dart';
import 'package:sisyphus/core/session.dart';
import 'package:sisyphus/core/settings.dart';
import 'package:sisyphus/core/stats.dart';

void main() {
  late Stats stats;
  late SharedPreferences prefs;
  late DateTime t;

  Future<Expedition> begin({int climbs = 1}) async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    stats = Stats(prefs);
    t = DateTime(2026, 11, 5, 9);
    final settings = Settings(prefs)..climbs = climbs;
    final exp = Expedition(prefs, settings, stats)..now = () => t;
    addTearDown(exp.dispose);
    return exp..begin();
  }

  test('pausing just after the last climb ended still reaches the summit', () async {
    final exp = await begin();
    t = exp.session!.endsAt!.add(const Duration(milliseconds: 400));
    exp.togglePause();
    expect(exp.event, SessionEvent.summit);
    expect(exp.last?.summited, isTrue);
    expect(Stats(prefs).sessions, 1, reason: 'saved, should the app be closed now');
    expect(stats.recent, hasLength(1));
  });

  test('pausing just after a climb ended marks the rest, and pauses it', () async {
    final exp = await begin(climbs: 2);
    t = exp.session!.endsAt!.add(const Duration(milliseconds: 400));
    exp.togglePause();
    expect(exp.event, SessionEvent.restBegins);
    expect(exp.session!.index, 1);
    expect(exp.session!.paused, isTrue);
  });

  test('skip in the last moment of a climb doesn\'t skip the rest as well', () async {
    final exp = await begin(climbs: 2);
    t = exp.session!.endsAt!.add(const Duration(milliseconds: 400));
    exp.skip();
    expect(exp.session!.index, 1);
    expect(exp.session!.skips, 0);
  });

  test('leaving just after the last climb ended keeps the summit', () async {
    final exp = await begin();
    t = exp.session!.endsAt!.add(const Duration(milliseconds: 400));
    expect(exp.abandon()?.summited, isTrue);
    expect(stats.mountains, 1);
  });
}
