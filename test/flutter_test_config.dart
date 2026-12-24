import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sisyphus/scene/gpu.dart';

/// The scenes' shaders, loaded once for every test. Checks draw the
/// reusable art coarsely (it's slow without a graphics chip); SHOTS=dir
/// draws it as a phone would.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  Gpu.detail = Platform.environment.containsKey('SHOTS') ? 0.8 : 0.12;
  await Gpu.load();
  await testMain();
}
