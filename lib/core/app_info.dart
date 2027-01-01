/// Version shown in Settings and sent to the stores. Bump together with
/// pubspec.yaml's `version:` for every user-visible change.
class AppInfo {
  static const name = 'Sisyphus';
  static const version = '0.3.3';

  /// Play's "What's new" / TestFlight's "What to Test" for this build: one
  /// plain-words line (tool/play/whats_new.py reads it).
  static const latest =
      'Fixed on Android: with the countdown on, every climb and rest now sounds as it ends, not only the last. '
      'Pausing at the very end no longer loses a summit. '
      'Streaks hold when the clocks change, and a climb over midnight counts for both days.';
}
