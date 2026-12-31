# MFC: Mehar Fast Food Corner

A fan-made menu and order booking app for the home of the Dil Wala Burger,
built with Flutter. The flow is
inspired by KFC's app: pick delivery, pickup or dine in, browse the menu,
customise, fill your bucket, check out and follow the order.

Orders, kitchen progress and payments are pretend. Nothing is sent anywhere,
and everything is saved on the device.

## What you need

Flutter 3.47.5 or newer (Dart 3.13.4). For Android, also the Android SDK with
platform 36; `flutter doctor` tells you what is missing.

## Run it

```
flutter pub get
flutter run -d chrome
```

Use `flutter devices` to see phones and other targets. To serve the finished
web build instead:

```
flutter build web --no-web-resources-cdn --no-wasm-dry-run
python tool/serve_web.py
```

## Build the Android app

```
flutter build apk --release --target-platform android-arm,android-arm64
```

The APK lands in `build/app/outputs/flutter-apk/app-release.apk` and runs on
ARM phones with Android 7 or newer. It is signed with the debug key of the
computer that builds it: fine for sharing with friends, not for the Play Store.
A phone with an APK from another computer has to uninstall that one first.

If the build runs out of memory, lower `-Xmx8G` in `android/gradle.properties`.

## Change things

| What | Where |
| --- | --- |
| Menu, prices, options, promo codes, branches, delivery fee | `lib/data/menu.dart` |
| How long each kitchen stage takes | `stageLength` in `lib/models.dart` |
| Colours and type | `lib/theme.dart` |
| Food drawings | `lib/art/food_art.dart` |
| Dil Wala Burger and meme deal drawings | `lib/art/meme_art.dart` |
| Logo on the app and packaging | `assets/images/logo.png` |
| Tracking jokes | `stageBanter` in `lib/screens/tracking_page.dart` |
| Kitchen, scooter and table scenes | `lib/art/scenes.dart` |
| Splash, toss into the bucket, confetti | `lib/art/motion.dart` |

All art is drawn in code. Animations switch off when the device is set to
reduce motion.

## Test

```
flutter test
```

`store_test.dart` covers prices, promos, order stages and saving.
`flows_test.dart` taps through ordering and table booking, and opens every
burger and meme deal.
`layout_test.dart` opens the main screens on a small phone, with large text and
on desktop.

Fonts are Roboto and Roboto Condensed (licence in `assets/fonts`).
