/// حساب أو محفظة (نقدي / بنكي / محفظة إلكترونية / بطاقة).
///
/// الرصيد الحالي لا يُخزَّن بل يُحسب من العمليات (initialBalance + الدخل
/// − المصروف ± التحويلات) لضمان عدم تعارض البيانات أبداً.
class Account {
  final int id;
  final String name;
  final String type; // cash | bank | wallet | card
  final int initialBalanceCents;
  final int colorValue;
  final String icon;
  final bool isArchived;
  final DateTime createdAt;

  const Account({
    required this.id,
    required this.name,
    required this.type,
    required this.initialBalanceCents,
    required this.colorValue,
    required this.icon,
    required this.isArchived,
    required this.createdAt,
  });

  factory Account.fromMap(Map<String, Object?> map) => Account(
        id: map['id'] as int,
        name: map['name'] as String,
        type: map['type'] as String,
        initialBalanceCents: map['initialBalance'] as int,
        colorValue: map['color'] as int,
        icon: map['icon'] as String,
        isArchived: (map['isArchived'] as int) == 1,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'type': type,
        'initialBalance': initialBalanceCents,
        'color': colorValue,
        'icon': icon,
        'isArchived': isArchived ? 1 : 0,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  Account copyWith({
    int? id,
    String? name,
    String? type,
    int? initialBalanceCents,
    int? colorValue,
    String? icon,
    bool? isArchived,
    DateTime? createdAt,
  }) =>
      Account(
        id: id ?? this.id,
        name: name ?? this.name,
        type: type ?? this.type,
        initialBalanceCents: initialBalanceCents ?? this.initialBalanceCents,
        colorValue: colorValue ?? this.colorValue,
        icon: icon ?? this.icon,
        isArchived: isArchived ?? this.isArchived,
        createdAt: createdAt ?? this.createdAt,
      );
}
