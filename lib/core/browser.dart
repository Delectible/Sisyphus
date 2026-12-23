/// What only the browser version needs: notifications through the page's
/// service worker, the countdown in the tab title, the wind through Web
/// Audio, vibration and downloads. On the phone apps every call is a no-op.
library;

export 'browser_stub.dart' if (dart.library.js_interop) 'browser_web.dart';
