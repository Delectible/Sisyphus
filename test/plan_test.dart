import 'package:flutter_test/flutter_test.dart';
import 'package:sisyphus/core/plan.dart';
import 'package:sisyphus/core/stats.dart';

void main() {
  test('plan mountain: slopes per climb, ledges per rest', () {
    final p = Plan.of(focus: 25, rest: 5, climbs: 4);
    expect(p.phases, [25, 5, 25, 5, 25, 5, 25]);
    expect(p.total, 115);
    expect(p.heightAt(0), 0);
    expect(p.heightAt(1), closeTo(p.height, 1e-9));
    // The first rest is a level ledge a quarter of the way up, at least 7%
    // of the width.
    expect(p.heightAt(26 / 115), closeTo(0.25 * p.height, 1e-9));
    expect(p.heightAt(29 / 115), closeTo(0.25 * p.height, 1e-9));
    expect(p.edges[2] - p.edges[1], greaterThanOrEqualTo(0.07 - 1e-9));
    expect(p.edges.last, 1);
    final prof = p.profile(72);
    expect(prof.length, 73);
    expect(prof.first, 0);
    expect(prof.last, closeTo(p.height, 1e-9));
  });

  test('longer sessions stand taller, within a floor and a ceiling', () {
    final brief = Plan.of(focus: 15, rest: 3, climbs: 4);
    final classic = Plan.of(focus: 25, rest: 5, climbs: 4);
    final deep = Plan.of(focus: 50, rest: 10, climbs: 4);
    expect(brief.height, lessThan(classic.height));
    expect(classic.height, lessThan(deep.height));
    expect(Plan.of(focus: 1, rest: 1, climbs: 1).height, greaterThanOrEqualTo(0.55));
    expect(Plan.of(focus: 120, rest: 60, climbs: 12).height, lessThanOrEqualTo(1));
  });

  test('long rests make longer ledges', () {
    final p = Plan.of(focus: 25, rest: 5, climbs: 5, longMinutes: 15, longEvery: 2);
    expect(p.phases, [25, 5, 25, 15, 25, 5, 25, 15, 25]);
    expect(p.edges[4] - p.edges[3], greaterThan((p.edges[2] - p.edges[1]) * 1.5));
  });

  test('old records get a shape; new ones keep their minutes', () {
    final old = SessionRecord.fromJson({
      's': 0,
      'e': const Duration(minutes: 115).inMilliseconds,
      'f': const Duration(minutes: 100).inSeconds,
      'c': 4,
      'p': 4,
      'k': 0,
      'v': 0,
      'u': true,
    });
    expect(old.focusMinutes, isNull);
    final shape = Plan.record(
      focus: old.focus,
      length: old.end.difference(old.start),
      climbsDone: old.climbsDone,
      climbsPlanned: old.climbsPlanned,
    );
    expect(shape.phases, [25, 5, 25, 5, 25, 5, 25]);

    final fresh = SessionRecord(
      start: DateTime(2026),
      end: DateTime(2026),
      focus: Duration.zero,
      climbsDone: 1,
      climbsPlanned: 4,
      skips: 0,
      shoves: 0,
      summited: false,
      focusMinutes: 50,
      restMinutes: 10,
    );
    final back = SessionRecord.fromJson(fresh.toJson());
    expect(back.focusMinutes, 50);
    expect(back.restMinutes, 10);
  });
}
