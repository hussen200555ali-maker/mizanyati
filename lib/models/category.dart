/// فئة مصروف أو دخل.
///
/// الفئات الافتراضية تحمل [nameKey] لتُترجم تلقائياً مع لغة التطبيق،
/// بينما الفئات المخصصة تعرض [name] كما أدخلها المستخدم.
class AppCategory {
  final int id;
  final String name;
  final String? nameKey;
  final String icon;
  final int colorValue;
  final String type; // expense | income
  final bool isCustom;
  final bool isArchived;
  final int sortOrder;
  final DateTime createdAt;

  const AppCategory({
    required this.id,
    required this.name,
    this.nameKey,
    required this.icon,
    required this.colorValue,
    required this.type,
    required this.isCustom,
    required this.isArchived,
    required this.sortOrder,
    required this.createdAt,
  });

  factory AppCategory.fromMap(Map<String, Object?> map) => AppCategory(
        id: map['id'] as int,
        name: map['name'] as String,
        nameKey: map['nameKey'] as String?,
        icon: map['icon'] as String,
        colorValue: map['color'] as int,
        type: map['type'] as String,
        isCustom: (map['isCustom'] as int) == 1,
        isArchived: (map['isArchived'] as int) == 1,
        sortOrder: map['sortOrder'] as int,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'nameKey': nameKey,
        'icon': icon,
        'color': colorValue,
        'type': type,
        'isCustom': isCustom ? 1 : 0,
        'isArchived': isArchived ? 1 : 0,
        'sortOrder': sortOrder,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  AppCategory copyWith({
    int? id,
    String? name,
    String? nameKey,
    String? icon,
    int? colorValue,
    String? type,
    bool? isCustom,
    bool? isArchived,
    int? sortOrder,
    DateTime? createdAt,
  }) =>
      AppCategory(
        id: id ?? this.id,
        name: name ?? this.name,
        nameKey: nameKey ?? this.nameKey,
        icon: icon ?? this.icon,
        colorValue: colorValue ?? this.colorValue,
        type: type ?? this.type,
        isCustom: isCustom ?? this.isCustom,
        isArchived: isArchived ?? this.isArchived,
        sortOrder: sortOrder ?? this.sortOrder,
        createdAt: createdAt ?? this.createdAt,
      );
}
