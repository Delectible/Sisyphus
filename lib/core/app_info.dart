/// Version shown in Settings and sent to the stores. Bump together with
/// pubspec.yaml's `version:` for every user-visible change.
class AppInfo {
  static const name = 'Sisyphus';
  static const version = '0.3.2';

  /// Play's "What's new" / TestFlight's "What to Test" for this build: one
  /// plain-words line (tool/play/whats_new.py reads it).
  static const latest =
      'Smoother: scenes now run at 120 frames a second on screens that can. '
      'Settings still has 60 and 30, which use less battery. '
      'The climb and the valley are framed anew for tablets and phones on their side.';
}
