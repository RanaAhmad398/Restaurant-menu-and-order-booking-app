import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfc_app/art/motion.dart';
import 'package:mfc_app/models.dart';

import 'helpers.dart';

void main() {
  // Overflowing layouts throw, so opening every screen is the check.
  for (final (name, size, text) in const [
    ('small phone', Size(320, 568), 1.0),
    ('large text', Size(390, 844), 1.6),
    ('desktop', Size(1440, 900), 1.0),
  ]) {
    testWidgets('every screen fits: $name', (t) async {
      await start(t, size: size, text: text);
      await tapText(t, 'Menu');
      await tapText(t, 'Zinger Burger');
      expect(t.getSize(find.byType(Rays).last).height, greaterThan(300), reason: 'the picture fills its space');
      await tapText(t, 'Large combo');
      await tapText(t, 'Add to bucket');
      await tapText(t, 'Tables');
      await tapText(t, 'Orders');
      await t.tap(find.bySemanticsLabel('Your bucket, 1 items'));
      await t.pumpAndSettle();
      await tapText(t, 'Go to checkout');
      await tapText(t, 'Dine in');
      await tapText(t, 'Pickup');
      await t.ensureVisible(find.widgetWithText(TextFormField, 'Name'));
      await t.enterText(find.widgetWithText(TextFormField, 'Name'), 'Ahmad');
      await t.enterText(find.widgetWithText(TextFormField, 'Phone number'), '03001234567');
      await tapText(t, 'Place order');
      expect(store.orders.single.mode, OrderMode.pickup);
      expect(find.text('Order received'), findsOneWidget);
    });
  }

  testWidgets('with motion on: splash lifts, food flies, nothing throws', (t) async {
    await start(t, motion: true);
    for (var i = 0; i < 30; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    await t.tap(find.text('Menu'));
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.byTooltip('Add Dil Wala Burger to bucket').hitTestable());
    for (var i = 0; i < 20; i++) {
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(store.itemCount, 1);
    await t.pumpWidget(const SizedBox());
  });
}
