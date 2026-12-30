import 'dart:typed_data';

void startBrowser() {}

bool get notifyAllowed => false;
Future<bool> askNotify() async => false;
Future<void> notify(String title, String body) async {}

void wordsDrawn() {}
void sceneDrawn({required bool same, required void Function() over}) {}
Future<Uint8List?> fetchArt(String name) async => null;
bool get stuckBefore => false;
void setTitle(String title) {}
void vibrate(int ms) {}
void download(Uint8List bytes, String name, String type) {}

Future<void> windPlay(Uint8List wav) async {}
void windVolume(double v) {}
void windStop() {}

void pageColour(String hex) {}
