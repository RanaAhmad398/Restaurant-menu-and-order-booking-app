import 'art/food_art.dart';
import 'data/menu.dart';

enum OrderMode {
  delivery('Delivery'),
  pickup('Pickup'),
  dineIn('Dine in');

  const OrderMode(this.label);
  final String label;
}

/// One thing you can pick inside an [OptionGroup], e.g. "Extra hot".
class Choice {
  const Choice(this.id, this.label, [this.price = 0]);
  final String id;
  final String label;
  final int price;
}

class OptionGroup {
  const OptionGroup(this.id, this.title, this.choices, {this.multi = false, this.onlyWithCombo = false});
  final String id;
  final String title;
  final List<Choice> choices;

  /// Any number of choices, including none. Otherwise exactly one is picked.
  final bool multi;

  /// Only offered once a combo is picked in the 'meal' group.
  final bool onlyWithCombo;
}

class MenuCategory {
  const MenuCategory(this.id, this.name, this.art);
  final String id;
  final String name;
  final Food art;
}

class MenuItem {
  const MenuItem({
    required this.id,
    required this.name,
    required this.about,
    required this.price,
    required this.category,
    required this.art,
    this.groups = const [],
    this.popular = false,
    this.veg = false,
  });
  final String id;
  final String name;
  final String about;
  final int price;
  final String category;
  final Food art;
  final List<OptionGroup> groups;
  final bool popular;
  final bool veg;
}

typedef Picks = Map<String, Set<String>>;

/// First choice of every single-pick group; nothing in multi-pick groups.
Picks defaultPicks(MenuItem item) => {
  for (final g in item.groups) g.id: g.multi ? {} : {g.choices.first.id},
};

bool hasCombo(Picks picks) => (picks['meal'] ?? const {}).any((c) => c != 'solo');

/// The groups that apply to the current picks (the drink needs a combo).
Iterable<OptionGroup> activeGroups(MenuItem item, Picks picks) =>
    item.groups.where((g) => !g.onlyWithCombo || hasCombo(picks));

class CartLine {
  CartLine(this.item, this.picks, [this.qty = 1]);

  final MenuItem item;
  final Picks picks;
  int qty;

  Iterable<Choice> get _chosen sync* {
    for (final g in activeGroups(item, picks)) {
      for (final c in g.choices) {
        if (picks[g.id]?.contains(c.id) ?? false) yield c;
      }
    }
  }

  int get unitPrice => _chosen.fold(item.price, (sum, c) => sum + c.price);
  int get total => unitPrice * qty;

  /// "Extra hot, Combo, Mint lemonade". Leaves out the plain "just this" pick.
  String get summary => _chosen.where((c) => c.id != 'solo').map((c) => c.label).join(', ');

  /// Two lines with the same key are the same product and get merged.
  String get key => '${item.id}|${_chosen.map((c) => c.id).join(',')}';

  Map<String, dynamic> toJson() => {
    'item': item.id,
    'qty': qty,
    'picks': {for (final e in picks.entries) e.key: e.value.toList()},
  };

  /// Null when the item is no longer on the menu.
  static CartLine? fromJson(Map<String, dynamic> j) {
    final item = menuById[j['item']];
    if (item == null) return null;
    final saved = j['picks'] as Map<String, dynamic>;
    final picks = defaultPicks(item);
    for (final g in item.groups) {
      final valid = {
        for (final id in (saved[g.id] as List? ?? const []).cast<String>())
          if (g.choices.any((c) => c.id == id)) id,
      };
      if (g.multi || valid.length == 1) picks[g.id] = valid;
    }
    return CartLine(item, picks, j['qty'] as int);
  }
}

/// What was bought, frozen at the price paid.
class OrderLine {
  OrderLine(this.name, this.summary, this.qty, this.total, this.source);
  OrderLine.of(CartLine l) : this(l.item.name, l.summary, l.qty, l.total, l.toJson());

  final String name;
  final String summary;
  final int qty;
  final int total;

  /// The cart line as JSON, so the order can be put back in the bucket.
  final Map<String, dynamic> source;

  Map<String, dynamic> toJson() => {'name': name, 'summary': summary, 'qty': qty, 'total': total, 'source': source};
  OrderLine.fromJson(Map<String, dynamic> j)
    : this(j['name'], j['summary'], j['qty'], j['total'], (j['source'] as Map).cast<String, dynamic>());
}

enum OrderStage { scheduled, received, frying, packing, onTheWay, done }

/// How long the pretend kitchen spends on each stage. Short on purpose, so a
/// whole order can be watched in about a minute and a half.
const stageLength = {
  OrderStage.received: Duration(seconds: 12),
  OrderStage.frying: Duration(seconds: 26),
  OrderStage.packing: Duration(seconds: 16),
  OrderStage.onTheWay: Duration(seconds: 36),
};

class Order {
  Order({
    required this.number,
    required this.mode,
    required this.placedAt,
    required this.startAt,
    required this.lines,
    required this.subtotal,
    required this.discount,
    required this.fee,
    required this.name,
    required this.phone,
    required this.place,
    required this.note,
    required this.payment,
    this.cancelled = false,
  });

  final int number;
  final OrderMode mode;
  final DateTime placedAt;

  /// When the kitchen starts: right away, or later for a scheduled order.
  final DateTime startAt;
  final List<OrderLine> lines;
  final int subtotal;
  final int discount;
  final int fee;
  final String name;
  final String phone;
  final String place;
  final String note;
  final String payment;
  bool cancelled;

  int get total => subtotal - discount + fee;
  int get itemCount => lines.fold(0, (n, l) => n + l.qty);

  static final Duration kitchenTime = stageLength.values.reduce((a, b) => a + b);
  DateTime get readyAt => startAt.add(kitchenTime);

  /// Worked out from the clock, so it stays right after an app restart.
  OrderStage stageAt(DateTime now) {
    if (now.isBefore(startAt)) return OrderStage.scheduled;
    var end = startAt;
    for (final e in stageLength.entries) {
      end = end.add(e.value);
      if (now.isBefore(end)) return e.key;
    }
    return OrderStage.done;
  }

  bool isActive(DateTime now) => !cancelled && stageAt(now) != OrderStage.done;

  /// Until the chicken hits the oil.
  bool canCancel(DateTime now) => !cancelled && stageAt(now).index <= OrderStage.received.index;

  double progressAt(DateTime now) => (now.difference(startAt).inMilliseconds / kitchenTime.inMilliseconds).clamp(0, 1);

  Map<String, dynamic> toJson() => {
    'number': number,
    'mode': mode.name,
    'placedAt': placedAt.toIso8601String(),
    'startAt': startAt.toIso8601String(),
    'lines': [for (final l in lines) l.toJson()],
    'subtotal': subtotal,
    'discount': discount,
    'fee': fee,
    'name': name,
    'phone': phone,
    'place': place,
    'note': note,
    'payment': payment,
    'cancelled': cancelled,
  };

  factory Order.fromJson(Map<String, dynamic> j) => Order(
    number: j['number'],
    mode: OrderMode.values.byName(j['mode']),
    placedAt: DateTime.parse(j['placedAt']),
    startAt: DateTime.parse(j['startAt']),
    lines: [for (final l in j['lines']) OrderLine.fromJson(l)],
    subtotal: j['subtotal'],
    discount: j['discount'],
    fee: j['fee'],
    name: j['name'],
    phone: j['phone'],
    place: j['place'],
    note: j['note'],
    payment: j['payment'],
    cancelled: j['cancelled'],
  );
}

class Booking {
  Booking({
    required this.code,
    required this.branch,
    required this.when,
    required this.guests,
    required this.name,
    required this.phone,
  });
  final String code;
  final String branch;
  final DateTime when;
  final int guests;
  final String name;
  final String phone;

  Map<String, dynamic> toJson() => {
    'code': code,
    'branch': branch,
    'when': when.toIso8601String(),
    'guests': guests,
    'name': name,
    'phone': phone,
  };
  Booking.fromJson(Map<String, dynamic> j)
    : this(
        code: j['code'],
        branch: j['branch'],
        when: DateTime.parse(j['when']),
        guests: j['guests'],
        name: j['name'],
        phone: j['phone'],
      );
}

class Promo {
  const Promo(
    this.code,
    this.title,
    this.detail, {
    this.percent = 0,
    this.amount = 0,
    this.minimum = 0,
    this.freeDelivery = false,
    this.refusal,
  });
  final String code;
  final String title;
  final String detail;
  final int percent;
  final int amount;
  final int minimum;
  final bool freeDelivery;

  /// A joke code: it never applies, and says this instead.
  final String? refusal;
}
