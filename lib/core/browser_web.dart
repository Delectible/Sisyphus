import 'dart:async';
import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

web.ServiceWorkerRegistration? _worker;

/// Registers the small notification worker (web/sw.js) and lets the first
/// tap or key unlock sound (browsers only start audio after a gesture).
void startBrowser() {
  unawaited(_register());
  void unlock(web.Event _) {
    final c = _context();
    if (c.state == 'suspended') unawaited(c.resume().toDart.then((_) {}, onError: (_) {}));
  }

  for (final type in const ['pointerdown', 'touchend', 'keydown']) {
    web.window.addEventListener(type, unlock.toJS, web.AddEventListenerOptions(capture: true, passive: true));
  }
}

Future<void> _register() async {
  try {
    _worker = await web.window.navigator.serviceWorker.register('sw.js'.toJS).toDart;
  } catch (_) {
    // Private windows and old browsers: notifications fall back to the page.
  }
}

bool get notifyAllowed {
  try {
    return web.Notification.permission == 'granted';
  } catch (_) {
    return false;
  }
}

Future<bool> askNotify() async {
  try {
    if (web.Notification.permission == 'default') {
      await web.Notification.requestPermission().toDart;
    }
  } catch (_) {}
  return notifyAllowed;
}

Future<void> notify(String title, String body) async {
  if (!notifyAllowed) return;
  final options = web.NotificationOptions(body: body, icon: 'icons/Icon-192.png', tag: 'phase');
  try {
    final w = _worker;
    if (w != null) {
      await w.showNotification(title, options).toDart;
      return;
    }
  } catch (_) {}
  try {
    web.Notification(title, options);
  } catch (_) {}
}

@JS('scenePlain')
external set _scenePlain(bool v);

/// The last start here never got its first scene drawn (within a week).
bool get stuckBefore {
  try {
    final at = int.tryParse(web.window.localStorage.getItem('scene-stuck-2') ?? '') ?? 0;
    final yes = DateTime.now().millisecondsSinceEpoch - at < 7 * 86400000;
    if (yes) _scenePlain = true;
    return yes;
  } catch (_) {
    return false;
  }
}

/// A file of web/art/, or null when it can't be had.
Future<Uint8List?> fetchArt(String name) async {
  try {
    final r = await web.window.fetch('art/$name'.toJS).toDart;
    return r.ok ? (await r.arrayBuffer().toDart).toDart.asUint8List() : null;
  } catch (_) {
    return null;
  }
}

/// The app's words are drawn, on nothing: they can lie over the picture.
void wordsDrawn() => web.window.dispatchEvent(web.Event('words-drawn'));

/// Tells web/flutter_bootstrap.js that the app's first scene is drawn;
/// [over] when the page's picture has gone from on top of it.
void sceneDrawn({required bool same, required void Function() over}) {
  web.window.addEventListener(
    'opening-over',
    ((web.Event _) => over()).toJS,
    web.AddEventListenerOptions(once: true),
  );
  web.window.dispatchEvent(web.CustomEvent('scene-drawn', web.CustomEventInit(detail: same.toJS)));
}

void setTitle(String title) => web.document.title = title;

void vibrate(int ms) {
  try {
    web.window.navigator.vibrate(ms.toJS);
  } catch (_) {}
}

void download(Uint8List bytes, String name, String type) {
  final blob = web.Blob(<JSAny>[bytes.toJS].toJS, web.BlobPropertyBag(type: type));
  final url = web.URL.createObjectURL(blob);
  final a = web.HTMLAnchorElement()
    ..href = url
    ..download = name;
  web.document.body?.append(a);
  a.click();
  a.remove();
  Timer(const Duration(seconds: 10), () => web.URL.revokeObjectURL(url));
}

// The wind: one decoded buffer looping without a seam, through a gain.
web.AudioContext? _ctx;
web.AudioBuffer? _buffer;
web.AudioBufferSourceNode? _source;
web.GainNode? _gain;

web.AudioContext _context() => _ctx ??= web.AudioContext();

Future<void> windPlay(Uint8List wav) async {
  final c = _context();
  // decodeAudioData takes the buffer over, so it gets a copy.
  _buffer ??= await c.decodeAudioData(Uint8List.fromList(wav).buffer.toJS).toDart;
  windStop();
  final gain = _gain = c.createGain();
  gain.gain.value = 0;
  gain.connect(c.destination);
  final source = _source = c.createBufferSource();
  source.buffer = _buffer;
  source.loop = true;
  source.connect(gain);
  source.start();
  if (c.state == 'suspended') {
    try {
      await c.resume().toDart;
    } catch (_) {}
  }
}

void windVolume(double v) => _gain?.gain.value = v;

void windStop() {
  try {
    _source?.stop();
  } catch (_) {}
  _source?.disconnect();
  _gain?.disconnect();
  _source = null;
  _gain = null;
}

/// Tells the page around us (dingodigital.app, when it frames the app) the
/// colour at the screen's edges, and sets the browser's own bar to match.
void pageColour(String hex) {
  try {
    final meta = web.document.querySelectorAll('meta[name="theme-color"]');
    for (var i = 0; i < meta.length; i++) {
      (meta.item(i) as web.Element?)?.setAttribute('content', hex);
    }
    if (web.window.parent != web.window) {
      web.window.parent?.postMessage(
        {'type': 'page-colour', 'colour': hex}.jsify(),
        'https://dingodigital.app'.toJS,
      );
    }
  } catch (_) {
    // Cross-origin quirks: the colour is a nicety.
  }
}
