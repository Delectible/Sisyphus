/// Version shown in Settings and sent to the stores. Bump together with
/// pubspec.yaml's `version:` for every user-visible change.
class AppInfo {
  static const name = 'Sisyphus';
  static const version = '0.2.3';

  /// Play's "What's new" / TestFlight's "What to Test" for this build: one
  /// plain-words line (tool/play/whats_new.py reads it).
  static const latest =
      'A fresh look: everything is painted like a Greek vase. Home is your next session as a mountain, '
      'the sky turns from dawn to stars as you climb, and every finished session joins your range.';
}
