import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/menu.dart';
import 'models.dart';

/// All app state. Saved to the device after every change.
class AppStore extends ChangeNotifier {
  AppStore(this._prefs, {DateTime Function()? clock}) : now = clock ?? DateTime.now {
    _load();
  }

  static const _key = 'mfc-state';
  final SharedPreferences _prefs;

  /// The current time. Tests swap this for a clock they control.
  final DateTime Function() now;

  OrderMode mode = OrderMode.delivery;
  String branch = branches.first;
  final List<CartLine> lines = [];
  Promo? promo;
  String name = '';
  String phone = '';
  String address = '';
  final List<Order> orders = [];
  final List<Booking> bookings = [];

  static AppStore of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  /// For callbacks: reads the store without rebuilding on change.
  static AppStore read(BuildContext context) => context.getInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  // Bucket ------------------------------------------------------------------

  int get itemCount => lines.fold(0, (n, l) => n + l.qty);
  int get subtotal => lines.fold(0, (n, l) => n + l.total);

  bool get promoApplies => promo != null && subtotal >= promo!.minimum;

  int get discount {
    if (!promoApplies) return 0;
    final off = (subtotal * promo!.percent / 100).round() + promo!.amount;
    return off.clamp(0, subtotal);
  }

  int get fee {
    if (mode != OrderMode.delivery || lines.isEmpty) return 0;
    if (subtotal >= freeDeliveryFrom) return 0;
    if (promoApplies && promo!.freeDelivery) return 0;
    return deliveryFee;
  }

  int get total => subtotal - discount + fee;

  void add(CartLine line) {
    _merge(line);
    _changed();
  }

  void _merge(CartLine line) {
    final same = lines.where((l) => l.key == line.key).firstOrNull;
    same == null ? lines.add(line) : same.qty += line.qty;
  }

  void setQty(CartLine line, int qty) {
    qty <= 0 ? lines.remove(line) : line.qty = qty;
    _changed();
  }

  /// Puts back a line the customer removed by mistake.
  void restore(CartLine line, int index) {
    lines.insert(index.clamp(0, lines.length), line);
    _changed();
  }

  /// Returns what went wrong, or null when the code was applied.
  String? applyPromo(String code) {
    final wanted = code.trim().toUpperCase();
    if (wanted.isEmpty) return 'Enter a code first.';
    final found = promos.where((p) => p.code == wanted).firstOrNull;
    if (found == null) return '$wanted is not a valid code.';
    if (found.refusal != null) return found.refusal;
    promo = found;
    _changed();
    return null;
  }

  void clearPromo() {
    promo = null;
    _changed();
  }

  // Orders ------------------------------------------------------------------

  void setMode(OrderMode value) {
    mode = value;
    _changed();
  }

  void setBranch(String value) {
    branch = value;
    _changed();
  }

  Order placeOrder({
    required String name,
    required String phone,
    required String place,
    required String payment,
    String note = '',
    DateTime? scheduledFor,
  }) {
    assert(lines.isNotEmpty);
    this.name = name;
    this.phone = phone;
    if (mode == OrderMode.delivery) address = place;
    final placed = now();
    final order = Order(
      number: orders.isEmpty ? 101 : orders.first.number + 1,
      mode: mode,
      placedAt: placed,
      // A scheduled order should be ready at the chosen time.
      startAt: scheduledFor?.subtract(Order.kitchenTime) ?? placed,
      lines: [for (final l in lines) OrderLine.of(l)],
      subtotal: subtotal,
      discount: discount,
      fee: fee,
      name: name,
      phone: phone,
      place: place,
      note: note,
      payment: payment,
    );
    orders.insert(0, order);
    lines.clear();
    promo = null;
    _changed();
    return order;
  }

  void cancelOrder(Order order) {
    if (!order.canCancel(now())) return;
    order.cancelled = true;
    _changed();
  }

  /// Puts a past order back in the bucket at today's prices.
  void reorder(Order order) {
    for (final l in order.lines) {
      final line = CartLine.fromJson(l.source);
      if (line != null) _merge(line);
    }
    _changed();
  }

  Order? get activeOrder {
    final t = now();
    return orders.where((o) => o.isActive(t)).firstOrNull;
  }

  // Tables ------------------------------------------------------------------

  Booking? bookingAt(DateTime when) => bookings.where((b) => b.when == when).firstOrNull;

  Booking bookTable({
    required String branch,
    required DateTime when,
    required int guests,
    required String name,
    required String phone,
  }) {
    this.name = name;
    this.phone = phone;
    final booking = Booking(
      code: 'T${(now().millisecondsSinceEpoch ~/ 1000 % 100000).toString().padLeft(5, '0')}',
      branch: branch,
      when: when,
      guests: guests,
      name: name,
      phone: phone,
    );
    bookings
      ..add(booking)
      ..sort((a, b) => a.when.compareTo(b.when));
    _changed();
    return booking;
  }

  void cancelBooking(Booking booking) {
    bookings.remove(booking);
    _changed();
  }

  // Saving ------------------------------------------------------------------

  void _changed() {
    notifyListeners();
    _prefs.setString(
      _key,
      jsonEncode({
        'mode': mode.name,
        'branch': branch,
        'lines': [for (final l in lines) l.toJson()],
        'promo': promo?.code,
        'name': name,
        'phone': phone,
        'address': address,
        'orders': [for (final o in orders) o.toJson()],
        'bookings': [for (final b in bookings) b.toJson()],
      }),
    );
  }

  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      mode = OrderMode.values.byName(j['mode']);
      if (branches.contains(j['branch'])) branch = j['branch'];
      for (final l in j['lines']) {
        final line = CartLine.fromJson(l);
        if (line != null) lines.add(line);
      }
      promo = promos.where((p) => p.code == j['promo']).firstOrNull;
      name = j['name'];
      phone = j['phone'];
      address = j['address'];
      orders.addAll([for (final o in j['orders']) Order.fromJson(o)]);
      bookings.addAll([for (final b in j['bookings']) Booking.fromJson(b)]);
    } catch (e) {
      // Saved by an incompatible version: keep whatever was readable.
      debugPrint('Could not read all saved data: $e');
    }
  }
}

class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child}) : super(notifier: store);
}
