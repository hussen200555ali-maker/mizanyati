/// هدف ادخار شرائي.
///
/// المبلغ الموفَّر لا يُخزَّن في هذا الجدول بل يُحسب بجمع مساهمات
/// [GoalContribution] — مصدر حقيقة واحد لا يتعارض.
class Goal {
  final int id;
  final String name;
  final int targetCents;
  final DateTime? targetDate;
  final String icon;
  final int colorValue;
  final String? note;
  final bool isCompleted;
  final DateTime createdAt;

  const Goal({
    required this.id,
    required this.name,
    required this.targetCents,
    this.targetDate,
    required this.icon,
    required this.colorValue,
    this.note,
    required this.isCompleted,
    required this.createdAt,
  });

  factory Goal.fromMap(Map<String, Object?> map) => Goal(
        id: map['id'] as int,
        name: map['name'] as String,
        targetCents: map['targetAmount'] as int,
        targetDate: map['targetDate'] == null
            ? null
            : DateTime.fromMillisecondsSinceEpoch(map['targetDate'] as int),
        icon: map['icon'] as String,
        colorValue: map['color'] as int,
        note: map['note'] as String?,
        isCompleted: (map['isCompleted'] as int) == 1,
        createdAt:
            DateTime.fromMillisecondsSinceEpoch(map['createdAt'] as int),
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'targetAmount': targetCents,
        'targetDate': targetDate?.millisecondsSinceEpoch,
        'icon': icon,
        'color': colorValue,
        'note': note,
        'isCompleted': isCompleted ? 1 : 0,
        'createdAt': createdAt.millisecondsSinceEpoch,
      };

  Goal copyWith({
    int? id,
    String? name,
    int? targetCents,
    DateTime? targetDate,
    String? icon,
    int? colorValue,
    String? note,
    bool? isCompleted,
    DateTime? createdAt,
  }) =>
      Goal(
        id: id ?? this.id,
        name: name ?? this.name,
        targetCents: targetCents ?? this.targetCents,
        targetDate: targetDate ?? this.targetDate,
        icon: icon ?? this.icon,
        colorValue: colorValue ?? this.colorValue,
        note: note ?? this.note,
        isCompleted: isCompleted ?? this.isCompleted,
        createdAt: createdAt ?? this.createdAt,
      );
}

/// مساهمة توفير في هدف.
class GoalContribution {
  final int id;
  final int goalId;
  final int amountCents;
  final DateTime date;
  final String? note;

  const GoalContribution({
    required this.id,
    required this.goalId,
    required this.amountCents,
    required this.date,
    this.note,
  });

  factory GoalContribution.fromMap(Map<String, Object?> map) =>
      GoalContribution(
        id: map['id'] as int,
        goalId: map['goalId'] as int,
        amountCents: map['amount'] as int,
        date: DateTime.fromMillisecondsSinceEpoch(map['date'] as int),
        note: map['note'] as String?,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'goalId': goalId,
        'amount': amountCents,
        'date': date.millisecondsSinceEpoch,
        'note': note,
      };
}
