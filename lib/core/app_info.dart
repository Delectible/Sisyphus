/// Version shown in Settings and sent to the stores. Bump together with
/// pubspec.yaml's `version:` for every user-visible change.
class AppInfo {
  static const name = 'Sisyphus';
  static const version = '0.3.0';

  /// Play's "What's new" / TestFlight's "What to Test" for this build: one
  /// plain-words line (tool/play/whats_new.py reads it).
  static const latest =
      'The art is redrawn from the ground up: a real stone with cracks and moss, sculpted hands, clouds, '
      'stars and a mountain you could climb. Home is alive now, and every screen moves more smoothly.';
}
