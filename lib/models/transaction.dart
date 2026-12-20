/// عملية مالية: مصروف / دخل / تحويل بين حسابين.
///
/// المبلغ موجب دائماً ويُخزَّن بالسنت (int) لتجنب أخطاء الفاصلة العائمة.
/// التحويل: [accountId] = الحساب المصدر و[toAccountId] = الحساب الهدف،
/// ولا يُحسب ضمن الدخل ولا المصروف.
class AppTransaction {
  final int id;
  final String type; // expense | income | transfer
  final int amountCents;
  final int? categoryId;
  final int? accountId;
  final int? toAccountId;
  final DateTime date;
  final String? note;
  final bool isEssential;
  final int? recurringId;
  final DateTime createdAt;

  const AppTransaction({
    required this.id,
    required this.type,
    required this.amountCents,
    this.categoryId,
    this.accountId,
    this.toAccountId,
    required this.date,
    this.note,
    required this.isEssential,
    this.recurringId,
    required this.createdAt,
  });

  factory AppTransaction.fromMap(Map<String, Object?> map) => AppTransaction(
        id: map['id'] as int,
        type: map['type'] as String,
        amountCents: map['amount'] as int,
        categoryId: map['categoryId'] as int?,
        accountId: map['accountId'] as int?,
        toAccountId: map['toAccountId'] as int?,
        date: DateTime.fromMillisecondsSinceEpoch(map['date'] as int),
        note: map['note'] as String?,
        isEssential: (map['isEssential'] as int) == 1,
        recurringId: map['recurringId'] as int?,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'type': type,
        'amount': amountCents,
        'categoryId': categoryId,
        'accountId': accountId,
        'toAccountId': toAccountId,
        'date': date.millisecondsSinceEpoch,
        'note': note,
        'isEssential': isEssential ? 1 : 0,
        'recurringId': recurringId,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  AppTransaction copyWith({
    int? id,
    String? type,
    int? amountCents,
    int? categoryId,
    int? accountId,
    int? toAccountId,
    DateTime? date,
    String? note,
    bool? isEssential,
    int? recurringId,
    DateTime? createdAt,
  }) =>
      AppTransaction(
        id: id ?? this.id,
        type: type ?? this.type,
        amountCents: amountCents ?? this.amountCents,
        categoryId: categoryId ?? this.categoryId,
        accountId: accountId ?? this.accountId,
        toAccountId: toAccountId ?? this.toAccountId,
        date: date ?? this.date,
        note: note ?? this.note,
        isEssential: isEssential ?? this.isEssential,
        recurringId: recurringId ?? this.recurringId,
        createdAt: createdAt ?? this.createdAt,
      );
}
