/// مصدر دخل متوقع (راتب، عمل حر، بدلة...).
///
/// المصدر يمثل «المتوقع»؛ وعند الاستلام الفعلي يُنشأ دخل في جدول
/// العمليات — فقد يختلف المبلغ المستلم عن المتوقع.
class IncomeSource {
  final int id;
  final String name;
  final int amountCents;
  final String frequency; // monthly | weekly | yearly | once
  final int? accountId;
  final String? note;
  final bool isActive;
  final DateTime createdAt;

  const IncomeSource({
    required this.id,
    required this.name,
    required this.amountCents,
    required this.frequency,
    this.accountId,
    this.note,
    required this.isActive,
    required this.createdAt,
  });

  factory IncomeSource.fromMap(Map<String, Object?> map) => IncomeSource(
        id: map['id'] as int,
        name: map['name'] as String,
        amountCents: map['amount'] as int,
        frequency: map['frequency'] as String,
        accountId: map['accountId'] as int?,
        note: map['note'] as String?,
        isActive: (map['isActive'] as int) == 1,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'amount': amountCents,
        'frequency': frequency,
        'accountId': accountId,
        'note': note,
        'isActive': isActive ? 1 : 0,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  IncomeSource copyWith({
    int? id,
    String? name,
    int? amountCents,
    String? frequency,
    int? accountId,
    String? note,
    bool? isActive,
    DateTime? createdAt,
  }) =>
      IncomeSource(
        id: id ?? this.id,
        name: name ?? this.name,
        amountCents: amountCents ?? this.amountCents,
        frequency: frequency ?? this.frequency,
        accountId: accountId ?? this.accountId,
        note: note ?? this.note,
        isActive: isActive ?? this.isActive,
        createdAt: createdAt ?? this.createdAt,
      );
}
