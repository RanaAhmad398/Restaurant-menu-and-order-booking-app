import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mfc_app/data/menu.dart';
import 'package:mfc_app/models.dart';
import 'package:mfc_app/screens/item_page.dart';

import 'helpers.dart';

void main() {
  testWidgets('customise, check out and follow a delivery order', (t) async {
    await start(t);
    await tapText(t, 'Menu');
    await tapText(t, 'Zinger burgers');
    await tapText(t, 'Zinger Burger');
    expect(find.text('Combo drink'), findsNothing);
    await tapText(t, 'Full mirchi');
    await tapText(t, 'Combo with fries and a drink');
    expect(find.text('Combo drink'), findsOneWidget);
    await tapText(t, 'Add to bucket');
    expect(store.subtotal, 860);

    await t.tap(find.bySemanticsLabel('Your bucket, 1 items'));
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Apply'));
    await t.enterText(find.byType(TextField), 'mfc10');
    await tapText(t, 'Apply');
    expect(store.discount, 86);

    await tapText(t, 'Go to checkout');
    await tapText(t, 'Place order');
    expect(store.orders, isEmpty, reason: 'details are missing');
    expect(find.text('Enter the address to deliver to.'), findsOneWidget);
    await t.enterText(find.widgetWithText(TextFormField, 'Delivery address'), '12 Canal Road');
    await t.enterText(find.widgetWithText(TextFormField, 'Name'), 'Ahmad');
    await t.enterText(find.widgetWithText(TextFormField, 'Phone number'), '0300 1234567');
    await t.pumpAndSettle();
    expect(find.text('Enter the address to deliver to.'), findsNothing, reason: 'errors clear once fixed');
    await tapText(t, 'Place order');

    final order = store.orders.single;
    expect((order.total, order.place), (860 - 86 + 150, '12 Canal Road'));
    expect(find.text('Order received'), findsOneWidget);
    expect(find.text('Cancel order'), findsOneWidget);
    time = time.add(const Duration(seconds: 20));
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(find.text('In the fryer'), findsOneWidget);
    expect(find.text('Cancel order'), findsNothing);
    time = time.add(Order.kitchenTime);
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(find.text('Delivered'), findsOneWidget);
    await tapText(t, 'Order again');
    expect(store.subtotal, 860);
  });

  testWidgets('quick add, remove and undo', (t) async {
    await start(t);
    await tapText(t, 'Menu');
    await t.enterText(find.byType(TextField), 'nugget');
    await t.pumpAndSettle();
    expect(find.text('Zinger Burger').hitTestable(), findsNothing);
    await t.tap(find.byTooltip('Add Nuggets to bucket').hitTestable());
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel('Your bucket, 1 items'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Fewer: Nuggets'));
    await t.pumpAndSettle();
    expect(find.text('Nothing in here yet'), findsOneWidget);
    await tapText(t, 'Put it back');
    expect(store.lines.single.qty, 1);
  });

  testWidgets('search with no match offers a way back', (t) async {
    await start(t);
    await tapText(t, 'Menu');
    await t.enterText(find.byType(TextField), 'pizza');
    await t.pumpAndSettle();
    await tapText(t, 'Show the full menu');
    expect(find.text('Dil Wala Burger').hitTestable(), findsWidgets);
  });

  testWidgets('the star burger leads the menu and the joke code is turned down', (t) async {
    await start(t);
    expect(find.text('Mehar Fast Food Corner'), findsWidgets);
    expect(menu.first.name, 'Dil Wala Burger');
    expect(menu.firstWhere((m) => m.name == '20/20 Practical Marks').price, 4999);
    await tapText(t, 'Udhaar');
    expect(find.textContaining('Udhaar band hai'), findsOneWidget);
    expect(store.promo, isNull);
  });

  for (final item in menu.where((m) => m.category == 'burgers' || m.category == 'memes')) {
    testWidgets('${item.name} opens, moves and goes in the bucket', (t) async {
      await start(t, motion: true);
      for (var i = 0; i < 30; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      Navigator.of(t.element(find.text('Menu'))).push(MaterialPageRoute<void>(builder: (_) => ItemPage(item: item, heroTag: 'test')));
      for (var i = 0; i < 45; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(find.text(item.name).hitTestable(), findsWidgets);
      await t.tap(find.textContaining('Add to bucket').hitTestable());
      for (var i = 0; i < 20; i++) {
        await t.pump(const Duration(milliseconds: 100));
      }
      expect(store.lines.single.item.name, item.name);
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('book a table, then cancel it', (t) async {
    await start(t);
    await tapText(t, 'Tables');
    // No redraw between taps: every one still has to count.
    for (var i = 0; i < 4; i++) {
      await t.tap(find.byTooltip('More: guests'));
    }
    await t.pumpAndSettle();
    expect(find.text('Table for 6'), findsOneWidget);
    expect(find.text('5:30 PM'), findsNothing, reason: 'already past today');
    await tapText(t, 'Tomorrow');
    await tapText(t, '8:30 PM');
    await t.enterText(find.widgetWithText(TextFormField, 'Name'), 'Ahmad');
    await t.enterText(find.widgetWithText(TextFormField, 'Phone number'), '03001234567');
    await tapText(t, 'Book table');
    expect(find.text('Table booked'), findsOneWidget);
    final b = store.bookings.single;
    expect((b.guests, b.when), (6, DateTime(2026, 5, 5, 20, 30)));
    await tapText(t, 'Done');
    await tapText(t, 'Cancel');
    await tapText(t, 'Cancel table');
    expect(store.bookings, isEmpty);
  });
}
