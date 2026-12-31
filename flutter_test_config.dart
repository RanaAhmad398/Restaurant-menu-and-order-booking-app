import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Uses the app's real fonts, so tests catch real overflows. The default test
/// font draws every letter as a full square.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  const families = {
    'Roboto': ['roboto-regular', 'roboto-medium', 'roboto-bold'],
    'RobotoCondensed': ['robotocondensed-regular', 'robotocondensed-bold', 'robotocondensed-bolditalic'],
  };
  for (final e in families.entries) {
    final loader = FontLoader(e.key);
    for (final f in e.value) {
      loader.addFont(Future.value(ByteData.sublistView(File('assets/fonts/$f.ttf').readAsBytesSync())));
    }
    await loader.load();
  }
  await testMain();
}
