import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

import 'browser.dart' as browser;
import 'session.dart';

/// "Phase over" notifications, scheduled ahead for every phase end so they
/// arrive while the app is closed. Rescheduled whenever the session changes.
class Alerts {
  Alerts._();
  static final instance = Alerts._();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;

  static const _icon = 'ic_stat_sisyphus';
  static const _terracotta = Color(0xFFB0502F);

  /// Phase changes that should be heard (sound, heads-up).
  static AndroidNotificationDetails _alerting({bool live = false, DateTime? endsAt, Duration? gone}) =>
      AndroidNotificationDetails(
        'phases',
        'Phase changes',
        channelDescription: 'When an ascent or a rest ends.',
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.alarm,
        icon: _icon,
        color: _terracotta,
        ongoing: live,
        autoCancel: !live,
        usesChronometer: endsAt != null,
        chronometerCountDown: endsAt != null,
        when: endsAt?.millisecondsSinceEpoch,
        showWhen: endsAt != null,
        timeoutAfter: gone?.inMilliseconds,
      );

  /// The quiet live countdown that sits in the shade during a session.
  static AndroidNotificationDetails _quiet({DateTime? endsAt, Duration? gone}) => AndroidNotificationDetails(
    'session',
    'Session countdown',
    channelDescription: 'The time left in the current ascent or rest.',
    importance: Importance.low,
    priority: Priority.low,
    icon: _icon,
    color: _terracotta,
    ongoing: true,
    autoCancel: false,
    onlyAlertOnce: true,
    silent: true,
    usesChronometer: endsAt != null,
    chronometerCountDown: endsAt != null,
    when: endsAt?.millisecondsSinceEpoch,
    showWhen: endsAt != null,
    timeoutAfter: gone?.inMilliseconds,
  );

  static const _ios = DarwinNotificationDetails(interruptionLevel: InterruptionLevel.timeSensitive);

  bool get _supported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> init() async {
    if (kIsWeb) {
      browser.startBrowser();
      _ready = true;
      return;
    }
    if (!_supported) return;
    try {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_stat_sisyphus'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  /// Asks for permission the first time a session starts.
  Future<void> ask() async {
    if (!_ready) return;
    if (kIsWeb) {
      await browser.askNotify();
      return;
    }
    try {
      final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
      if (android != null) {
        await android.requestNotificationsPermission();
      }
      await _plugin
          .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
          ?.requestPermissions(alert: true, sound: true);
    } catch (_) {}
  }

  /// Android 14+: exact alarms are off by default; this opens the switch.
  Future<bool> askExact() async {
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return true;
    try {
      await android.requestExactAlarmsPermission();
    } catch (_) {}
    return exactAllowed();
  }

  Future<bool> exactAllowed() async {
    if (kIsWeb) return true;
    final android = _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return true;
    try {
      return await android.canScheduleExactNotifications() ?? false;
    } catch (_) {
      return false;
    }
  }

  /// Lines up every notification for [s]: on Android with [countdown], a
  /// live countdown now and, at each phase end, the next phase's countdown
  /// (alerting when [alerts]); otherwise plain alerts at each phase end.
  ///
  /// Each has a number of its own: to Android an alarm with the number of
  /// one already set replaces it. So a countdown doesn't take the last one's
  /// place by itself; each goes ([AndroidNotificationDetails.timeoutAfter])
  /// as its phase ends and the next one shows.
  Future<void> schedule(Session? s, {required bool alerts, required bool countdown}) async {
    if (!_ready) return;
    if (kIsWeb) return _scheduleWeb(s, alerts: alerts, countdown: countdown);
    // One at a time, and a newer call ends the one under way: else what it
    // still sets would stay behind (alerts for a climb that was left).
    final turn = ++_turn;
    return _queue = _queue.then((_) async {
      if (turn == _turn) await _schedulePhone(s, alerts: alerts, countdown: countdown, turn: turn);
    });
  }

  int _turn = 0;
  Future<void> _queue = Future.value();

  Future<void> _schedulePhone(
    Session? s, {
    required bool alerts,
    required bool countdown,
    required int turn,
  }) async {
    try {
      await _plugin.cancelAll();
      if (s == null || s.finished) return;
      final android = defaultTargetPlatform == TargetPlatform.android;
      final live = android && countdown;
      if (!alerts && !live) return;
      // (Asked each time: it can be switched in Android's settings, and a
      // restart forgets.)
      final exact = await exactAllowed();
      if (turn != _turn) return;
      final now = DateTime.now();
      final mode = exact
          ? AndroidScheduleMode.exactAllowWhileIdle
          : AndroidScheduleMode.inexactAllowWhileIdle;

      if (live) {
        final (title, body) = _now(s, now);
        await _plugin.show(
          id: _liveId,
          title: title,
          body: body,
          notificationDetails: NotificationDetails(
            android: _quiet(endsAt: s.endsAt, gone: s.endsAt?.difference(now)),
          ),
        );
      }
      for (final u in s.upcoming()) {
        if (turn != _turn) return;
        if (!u.at.isAfter(now)) continue;
        final last = u.index >= s.phaseCount - 1;
        final next = u.index + 1;
        final continues = !last && s.autoContinue;
        final (title, body) = _text(s, u.index);
        NotificationDetails details;
        if (live) {
          // (Alerts off: nothing to say once the countdowns are over.)
          if (!alerts && !continues) continue;
          final gone = continues ? s.phaseLength(next) : null;
          final endsAt = gone == null ? null : u.at.add(gone);
          details = NotificationDetails(
            android: alerts
                ? _alerting(live: continues, endsAt: endsAt, gone: gone)
                : _quiet(endsAt: endsAt, gone: gone),
          );
        } else {
          details = NotificationDetails(android: _alerting(), iOS: _ios);
        }
        await _plugin.zonedSchedule(
          id: u.index + 1,
          scheduledDate: tz.TZDateTime.from(u.at, tz.UTC),
          notificationDetails: details,
          androidScheduleMode: mode,
          title: title,
          body: body,
        );
      }
    } catch (_) {
      // Alerts are a nicety; the timer itself never depends on them.
    }
  }

  static const _liveId = 1000;

  // Browser: a timer per phase end while the page is open, and the time
  // left in the tab title (the browser's stand-in for the live countdown).
  final _timers = <Timer>[];
  Timer? _title;
  static const _page = 'Sisyphus';

  void _scheduleWeb(Session? s, {required bool alerts, required bool countdown}) {
    for (final t in _timers) {
      t.cancel();
    }
    _timers.clear();
    _title?.cancel();
    _title = null;
    browser.setTitle(_page);
    if (s == null || s.finished) return;
    if (countdown) {
      void show() => browser.setTitle(_tab(s, DateTime.now()));
      show();
      _title = Timer.periodic(const Duration(seconds: 1), (_) => show());
    }
    if (!alerts) return;
    final now = DateTime.now();
    for (final u in s.upcoming()) {
      if (!u.at.isAfter(now)) continue;
      final (title, body) = _text(s, u.index);
      _timers.add(Timer(u.at.difference(now), () => browser.notify(title, body)));
    }
  }

  String _tab(Session s, DateTime now) {
    if (s.finished) return _page;
    if (s.waiting) return '${s.phase == Phase.rest ? 'Ready to rest' : 'The stone waits'} · $_page';
    final name = s.phase == Phase.ascent ? 'Ascending' : (s.isLongRest() ? 'Long rest' : 'Resting');
    final left = _mmss(s.remaining(now));
    return s.paused ? 'Paused · $left · $_page' : '$left · $name · $_page';
  }

  /// The live notification's text right now.
  (String, String) _now(Session s, DateTime now) {
    final climb = 'climb ${s.climb} of ${s.climbs}';
    if (s.waiting) {
      return (s.phase == Phase.rest ? 'Ready to rest' : 'The stone waits', 'Open Sisyphus to carry on.');
    }
    final name = s.phase == Phase.ascent ? 'Ascending' : (s.isLongRest() ? 'Long rest' : 'Resting');
    if (s.paused) {
      return ('Paused · $name', '${_mmss(s.remaining(now))} left · $climb');
    }
    return (name, '$climb${s.label != null ? ' · ${s.label}' : ''}');
  }

  static String _mmss(Duration d) => '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  (String, String) _text(Session s, int endingIndex) {
    final last = endingIndex >= s.phaseCount - 1;
    if (last) return ('The summit', 'The boulder rests at the top. So can you.');
    if (endingIndex.isEven) {
      final long = s.isLongRest(endingIndex + 1);
      final mins = (s.phaseLength(endingIndex + 1) * s.speed).inMinutes;
      return (
        long ? 'Long rest' : 'Rest',
        'The boulder rolls back down. ${long ? 'A long rest' : 'Rest'} in the valley for $mins min.',
      );
    }
    return ('Ascend', 'Back to the stone: climb ${endingIndex ~/ 2 + 2} of ${s.climbs}.');
  }
}
