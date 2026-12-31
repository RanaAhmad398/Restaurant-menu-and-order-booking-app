import 'package:flutter_test/flutter_test.dart';
import 'package:mfc_app/data/menu.dart';
import 'package:mfc_app/models.dart';
import 'package:mfc_app/store.dart';
import 'package:mfc_app/widgets/common.dart';
import 'package:shared_preferences/shared_preferences.dart';

late DateTime time;

Future<AppStore> open() async => AppStore(await SharedPreferences.getInstance(), clock: () => time);

CartLine line(String id, {Picks? picks, int qty = 1}) {
  final item = menuById[id]!;
  return CartLine(item, {...defaultPicks(item), ...?picks}, qty);
}

Order place(AppStore s, {DateTime? at}) =>
    s.placeOrder(name: 'Ahmad', phone: '03001234567', place: 'House 1', payment: 'Cash', scheduledFor: at);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    time = DateTime(2026, 5, 4, 18);
  });

  test('menu data is consistent', () {
    expect(menuById.length, menu.length, reason: 'ids must be unique');
    for (final m in menu) {
      expect(categories.any((c) => c.id == m.category), isTrue, reason: m.id);
      expect(m.groups.map((g) => g.id).toSet().length, m.groups.length, reason: m.id);
    }
    for (final c in categories) {
      expect(menu.any((m) => m.category == c.id), isTrue, reason: c.id);
    }
  });

  test('options change the price; a drink only counts with a combo', () {
    expect(line('zinger').unitPrice, 520);
    expect(
      line(
        'zinger',
        picks: {
          'extras': {'cheese', 'patty'},
        },
      ).unitPrice,
      520 + 70 + 220,
    );
    expect(
      line(
        'zinger',
        picks: {
          'drink': {'lassi'},
        },
      ).unitPrice,
      520,
    );
    final combo = line(
      'zinger',
      picks: {
        'meal': {'combo'},
        'drink': {'lassi'},
      },
      qty: 2,
    );
    expect(combo.total, (520 + 340 + 90) * 2);
    expect(combo.summary, 'Mild, Combo with fries and a drink, Mango lassi');
  });

  test('same item with same options merges, different options do not', () async {
    final s = await open();
    s
      ..add(line('fries'))
      ..add(line('fries', qty: 2))
      ..add(
        line(
          'fries',
          picks: {
            'size': {'large'},
          },
        ),
      );
    expect(s.lines.map((l) => l.qty), [3, 1]);
    expect(s.itemCount, 4);
    s.setQty(s.lines.first, 0);
    expect(s.subtotal, 400);
  });

  test('delivery fee, free delivery and promo rules', () async {
    final s = await open();
    expect(s.total, 0);
    s.add(line('solo-box'));
    expect(s.total, 890 + deliveryFee);

    expect(s.applyPromo('nope'), contains('NOPE'));
    expect(s.applyPromo(' mfc10 '), isNull);
    expect(s.discount, 89);
    s.applyPromo('SHERA');
    expect((s.discount, s.fee), (0, 0));
    s.applyPromo('BHAIHAI');
    expect(s.promoApplies, isFalse, reason: 'below the minimum');
    expect(s.discount, 0);
    s.setQty(s.lines.first, 2);
    expect(s.discount, 0, reason: 'Rs 1,780 is still short of 2,000');
    s.setQty(s.lines.first, 3);
    expect(s.discount, 401, reason: '15% of 2,670, rounded');
    expect(s.fee, 0, reason: 'free over the threshold');
    expect(s.applyPromo('udhaar'), contains('band hai'));
    expect(s.promo?.code, 'BHAIHAI', reason: 'the joke code changes nothing');
    s
      ..setQty(s.lines.first, 1)
      ..setMode(OrderMode.pickup);
    expect(s.fee, 0);
  });

  test('an order moves through every stage and can only be cancelled early', () async {
    final s = await open();
    s.add(line('hot-wings'));
    final o = place(s);
    expect(s.lines, isEmpty);
    expect(s.activeOrder, o);
    final seen = <OrderStage>{};
    for (var i = 0; i <= Order.kitchenTime.inSeconds; i++) {
      seen.add(o.stageAt(o.placedAt.add(Duration(seconds: i))));
    }
    expect(seen, {...OrderStage.values}..remove(OrderStage.scheduled));

    time = time.add(const Duration(seconds: 13));
    s.cancelOrder(o);
    expect(o.cancelled, isFalse, reason: 'already frying');
    time = time.add(Order.kitchenTime);
    expect(s.activeOrder, isNull);

    s.add(line('hot-wings'));
    final second = place(s);
    s.cancelOrder(second);
    expect(second.cancelled, isTrue);
    expect(second.number, o.number + 1);
  });

  test('a scheduled order waits, then is ready on time', () async {
    final s = await open();
    s.add(line('fries'));
    final due = DateTime(2026, 5, 4, 20, 30);
    final o = place(s, at: due);
    expect(o.stageAt(time), OrderStage.scheduled);
    expect(o.canCancel(time), isTrue);
    expect(o.readyAt, due);
    expect(o.stageAt(due), OrderStage.done);
  });

  test('everything survives a restart, and an old order can be repeated', () async {
    final s = await open();
    s
      ..setMode(OrderMode.pickup)
      ..setBranch('Exam Hall Canteen')
      ..add(
        line(
          'double-zinger',
          picks: {
            'meal': {'large'},
            'extras': {'jalapeno'},
          },
          qty: 2,
        ),
      );
    final placed = place(s);
    s
      ..add(line('cone'))
      ..applyPromo('MFC10')
      ..bookTable(
        branch: 'Exam Hall Canteen',
        when: DateTime(2026, 5, 9, 20),
        guests: 6,
        name: 'Ahmad',
        phone: '03001234567',
      );

    final again = await open();
    expect(again.mode, OrderMode.pickup);
    expect(again.branch, 'Exam Hall Canteen');
    expect(again.lines.single.item.id, 'cone');
    expect(again.promo?.code, 'MFC10');
    expect(again.bookings.single.guests, 6);
    expect(again.orders.single.total, placed.total);

    again
      ..setQty(again.lines.first, 0)
      ..reorder(again.orders.single);
    expect(again.subtotal, (790 + 460 + 60) * 2);
  });

  test('unreadable saved data does not stop the app opening', () async {
    SharedPreferences.setMockInitialValues({'mfc-state': '{"mode": "teleport"'});
    expect((await open()).lines, isEmpty);
  });

  test('time and money formatting', () {
    expect(clock(DateTime(2026, 1, 1)), '12:00 AM');
    expect(clock(DateTime(2026, 1, 1, 13, 5)), '1:05 PM');
    expect(day(DateTime(2026, 5, 5, 0, 30), time), 'Tomorrow');
    expect(day(DateTime(2026, 5, 9), time), 'Sat 9 May');
    expect(halfHours(DateTime(2026, 1, 1, 23, 40), 2), [DateTime(2026, 1, 2), DateTime(2026, 1, 2, 0, 30)]);
    expect(halfHours(DateTime(2026, 1, 1, 9), 1), [DateTime(2026, 1, 1, 9)]);
  });
}
