/// عملية متكررة (فاتورة، راتب، اشتراك...).
///
/// منطق حساب الموعد التالي [nextAfter] مُثبَّت على [startDate] (وليس
/// خطوةً خطوة) لتجنّب انزلاق أيام نهاية الشهر: العملية المحددة يوم 31
/// تُنفَّذ في 28/29 فبراير ثم تعود إلى 31 مارس — بلا انجراف.
class Recurring {
  final int id;
  final String type; // expense | income
  final int amountCents;
  final int categoryId;
  final int accountId;
  final String frequency; // daily | weekly | monthly | yearly
  final int intervalN; // كل X فترات
  final DateTime startDate;
  final DateTime? endDate;
  final DateTime nextDate;
  final bool autoRecord;
  final bool isActive;
  final String? note;
  final DateTime createdAt;

  const Recurring({
    required this.id,
    required this.type,
    required this.amountCents,
    required this.categoryId,
    required this.accountId,
    required this.frequency,
    required this.intervalN,
    required this.startDate,
    required this.endDate,
    required this.nextDate,
    required this.autoRecord,
    required this.isActive,
    required this.note,
    required this.createdAt,
  });

  factory Recurring.fromMap(Map<String, Object?> map) => Recurring(
        id: map['id'] as int,
        type: map['type'] as String,
        amountCents: map['amount'] as int,
        categoryId: map['categoryId'] as int,
        accountId: map['accountId'] as int,
        frequency: map['frequency'] as String,
        intervalN: map['intervalN'] as int,
        startDate:
            DateTime.fromMillisecondsSinceEpoch(map['startDate'] as int),
        endDate: map['endDate'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(map['endDate'] as int),
        nextDate:
            DateTime.fromMillisecondsSinceEpoch(map['nextDate'] as int),
        autoRecord: (map['autoRecord'] as int) == 1,
        isActive: (map['isActive'] as int) == 1,
        note: map['note'] as String?,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'type': type,
        'amount': amountCents,
        'categoryId': categoryId,
        'accountId': accountId,
        'frequency': frequency,
        'intervalN': intervalN,
        'startDate': startDate.millisecondsSinceEpoch,
        'endDate': endDate?.millisecondsSinceEpoch,
        'nextDate': nextDate.millisecondsSinceEpoch,
        'autoRecord': autoRecord ? 1 : 0,
        'isActive': isActive ? 1 : 0,
        'note': note,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  Recurring copyWith({
    int? id,
    String? type,
    int? amountCents,
    int? categoryId,
    int? accountId,
    String? frequency,
    int? intervalN,
    DateTime? startDate,
    DateTime? endDate,
    DateTime? nextDate,
    bool? autoRecord,
    bool? isActive,
    String? note,
    DateTime? createdAt,
  }) =>
      Recurring(
        id: id ?? this.id,
        type: type ?? this.type,
        amountCents: amountCents ?? this.amountCents,
        categoryId: categoryId ?? this.categoryId,
        accountId: accountId ?? this.accountId,
        frequency: frequency ?? this.frequency,
        intervalN: intervalN ?? this.intervalN,
        startDate: startDate ?? this.startDate,
        endDate: endDate ?? this.endDate,
        nextDate: nextDate ?? this.nextDate,
        autoRecord: autoRecord ?? this.autoRecord,
        isActive: isActive ?? this.isActive,
        note: note ?? this.note,
        createdAt: createdAt ?? this.createdAt,
      );

  /// أول موعد بعد اللحظة [from].
  DateTime nextAfter(DateTime from) {
    var d = startDate;
    int guard = 0;
    while (!d.isAfter(from) && guard < 5000) {
      d = step(d);
      guard++;
    }
    return d;
  }

  /// الخطوة التالية في السلسلة، مثبّتة على تاريخ البداية.
  DateTime step(DateTime d) {
    switch (frequency) {
      case 'daily':
        return _sameTime(d.add(Duration(days: intervalN)));
      case 'weekly':
        return _sameTime(d.add(Duration(days: 7 * intervalN)));
      case 'monthly':
        return addMonthsClamped(startDate,
            monthsBetween(startDate, d) + intervalN, d);
      case 'yearly':
        return addMonthsClamped(startDate,
            monthsBetween(startDate, d) + 12 * intervalN, d);
      default:
        return _sameTime(d.add(const Duration(days: 30)));
    }
  }

  DateTime _sameTime(DateTime d) =>
      DateTime(d.year, d.month, d.day, startDate.hour, startDate.minute);
}

/// عدد الأشهر الكاملة بين تاريخين (للمحور الشهري).
int monthsBetween(DateTime a, DateTime b) =>
    (b.year - a.year) * 12 + (b.month - a.month);

/// إضافة أشهر مع تثبيت اليوم عند طرف الشهر:
/// 31 يناير + شهر = 28/29 فبراير، ثم + شهر = 31 مارس.
DateTime addMonthsClamped(DateTime anchor, int months, DateTime timeSource) {
  final total = (anchor.year * 12 + anchor.month - 1) + months;
  final y = total ~/ 12;
  final m = total % 12 + 1;
  final lastDay = DateTime(y, m + 1, 0).day;
  final day = anchor.day > lastDay ? lastDay : anchor.day;
  return DateTime(
      y, m, day, timeSource.hour, timeSource.minute, timeSource.second);
}
