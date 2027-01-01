import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sisyphus/core/alerts.dart';
import 'package:sisyphus/core/session.dart';

/// Stands in for Android: an alarm or a notification with the number of one
/// that's there takes its place (the plugin's PendingIntent, and notify()).
class FakeAndroid {
  final alarms = <int, Map<dynamic, dynamic>>{};
  final shade = <int, Map<dynamic, dynamic>>{};
  bool exact = true;

  /// How long each call takes, so two can overlap.
  Duration slow = Duration.zero;

  Future<Object?> call(MethodCall m) async {
    if (slow > Duration.zero) await Future<void>.delayed(slow);
    final a = m.arguments;
    switch (m.method) {
      case 'initialize':
        return true;
      case 'canScheduleExactNotifications':
        return exact;
      case 'cancelAll':
        alarms.clear();
        shade.clear();
      case 'show':
        shade[(a as Map)['id'] as int] = a;
      case 'zonedSchedule':
        alarms[(a as Map)['id'] as int] = a;
    }
    return null;
  }

  static DateTime at(Map<dynamic, dynamic> a) => DateTime.parse('${a['scheduledDateTime']}Z');
  static Map<dynamic, dynamic> android(Map<dynamic, dynamic> a) => a['platformSpecifics'] as Map;
}

void main() {
  late FakeAndroid phone;

  setUp(() async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    phone = FakeAndroid();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('dexterous.com/flutter/local_notifications'),
      phone.call,
    );
    await Alerts.instance.init();
  });
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  Session climb({bool auto = true}) =>
      Session(focusMinutes: 1, restMinutes: 2, climbs: 2, started: DateTime.now(), autoContinue: auto);

  test('every phase end alerts, with the countdown on', () async {
    final s = climb();
    await Alerts.instance.schedule(s, alerts: true, countdown: true);
    final ends = [for (final u in s.upcoming()) u.at.millisecondsSinceEpoch];
    final set = [for (final a in phone.alarms.values) FakeAndroid.at(a).millisecondsSinceEpoch]..sort();
    expect(set.length, 3);
    for (var i = 0; i < 3; i++) {
      expect(set[i], closeTo(ends[i], 1000));
    }
    for (final a in phone.alarms.values) {
      expect(FakeAndroid.android(a)['channelId'], 'phases', reason: 'heard');
    }
  });

  test('one countdown at a time: each goes when its phase ends', () async {
    final s = climb();
    await Alerts.instance.schedule(s, alerts: true, countdown: true);
    final now = FakeAndroid.android(phone.shade.values.single);
    expect(now['timeoutAfter'], closeTo(60000, 1500));
    final alarms = phone.alarms.values.toList()
      ..sort((a, b) => FakeAndroid.at(a).compareTo(FakeAndroid.at(b)));
    expect(
      [for (final a in alarms) FakeAndroid.android(a)['timeoutAfter']],
      [120000, 60000, null],
      reason: 'the rest, the second climb, and the summit, which stays',
    );
  });

  test('paused, the countdown stays', () async {
    final s = climb()..pause(DateTime.now());
    await Alerts.instance.schedule(s, alerts: true, countdown: true);
    expect(FakeAndroid.android(phone.shade.values.single)['timeoutAfter'], isNull);
    expect(phone.alarms, isEmpty);
  });

  test('leaving while alerts are still being set leaves none behind', () async {
    phone.slow = const Duration(milliseconds: 4);
    final a = Alerts.instance.schedule(climb(), alerts: true, countdown: true);
    await Future<void>.delayed(const Duration(milliseconds: 14));
    final b = Alerts.instance.schedule(null, alerts: true, countdown: true);
    await Future.wait([a, b]);
    expect(phone.alarms, isEmpty);
    expect(phone.shade, isEmpty);
  });

  test('on time after a restart: exact alarms are looked up, not remembered', () async {
    await Alerts.instance.schedule(climb(), alerts: true, countdown: false);
    for (final a in phone.alarms.values) {
      expect('${FakeAndroid.android(a)['scheduleMode']}', 'exactAllowWhileIdle');
    }
  });
}
