/// سقف ميزانية لشهر معين.
///
/// [categoryId] = 0 يعني السقف الإجمالي للشهر (بدل NULL حتى يعمل
/// القيد الفريد في SQLite الذي يعتبر كل NULL مختلفاً عن الأخرى).
class Budget {
  final int id;
  final int categoryId; // 0 = إجمالي
  final int month; // 1..12
  final int year;
  final int limitCents;
  final DateTime createdAt;

  const Budget({
    required this.id,
    required this.categoryId,
    required this.month,
    required this.year,
    required this.limitCents,
    required this.createdAt,
  });

  factory Budget.fromMap(Map<String, Object?> map) => Budget(
        id: map['id'] as int,
        categoryId: map['categoryId'] as int,
        month: map['month'] as int,
        year: map['year'] as int,
        limitCents: map['limitAmount'] as int,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'categoryId': categoryId,
        'month': month,
        'year': year,
        'limitAmount': limitCents,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };
}
