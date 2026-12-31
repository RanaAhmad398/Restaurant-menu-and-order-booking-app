import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfc_app/art/sketch.dart';
import 'package:mfc_app/main.dart';
import 'package:mfc_app/screens/shell.dart';
import 'package:mfc_app/store.dart';
import 'package:shared_preferences/shared_preferences.dart';

late DateTime time;
late AppStore store;

/// Opens the app with motion turned off, so nothing loops forever.
Future<void> start(WidgetTester t, {Size size = const Size(390, 844), double text = 1, bool motion = false}) async {
  SharedPreferences.setMockInitialValues({});
  time = DateTime(2026, 5, 4, 18);
  tab.value = home;
  store = AppStore(await SharedPreferences.getInstance(), clock: () => time);
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = text;
  t.platformDispatcher.accessibilityFeaturesTestValue = FakeAccessibilityFeatures(disableAnimations: !motion);
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearAllTestValues);
  await t.runAsync(loadLogo);
  await t.pumpWidget(MfcApp(store: store));
  await t.pump(const Duration(milliseconds: 100));
}

Future<void> tapText(WidgetTester t, String text) async {
  final f = find.text(text).hitTestable();
  if (f.evaluate().isEmpty) await t.ensureVisible(find.text(text).last);
  await t.pumpAndSettle();
  await t.tap(find.text(text).hitTestable().last);
  await t.pumpAndSettle();
}
