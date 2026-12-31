import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'art/motion.dart';
import 'art/sketch.dart';
import 'screens/shell.dart';
import 'store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadLogo();
  runApp(MfcApp(store: AppStore(await SharedPreferences.getInstance())));
}

class MfcApp extends StatelessWidget {
  const MfcApp({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) => StoreScope(
    store: store,
    child: MaterialApp(
      title: 'MFC',
      debugShowCheckedModeBanner: false,
      theme: mfcTheme(),
      // Lets a mouse drag the sideways lists on desktop and web.
      scrollBehavior: const MaterialScrollBehavior().copyWith(dragDevices: PointerDeviceKind.values.toSet()),
      home: const SplashCurtain(child: Shell()),
    ),
  );
}
