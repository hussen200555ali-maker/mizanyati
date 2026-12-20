import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mizanyati/widgets/common.dart';

void main() {
  Widget wrap(Widget child) => MaterialApp(
        theme: ThemeData(useMaterial3: true),
        home: Scaffold(body: child),
      );

  /// يعيد لون شريط التقدم ونسبة عرضه بعد الضخ.
  Future<(Color?, double?)> pumpBar(
      WidgetTester tester, int spent, int limit) async {
    await tester.pumpWidget(wrap(SizedBox(
        width: 200,
        child: BudgetBar(spentCents: spent, limitCents: limit))));
    final fsb =
        tester.widget<FractionallySizedBox>(find.byType(FractionallySizedBox));
    final container = tester.widget<Container>(
      find
          .descendant(
              of: find.byType(FractionallySizedBox),
              matching: find.byType(Container))
          .first,
    );
    return (container.color, fsb.widthFactor);
  }

  group('BudgetBar — ألوان العتبات الموحدة (70/90/100%)', () {
    testWidgets('ضمن الميزانية (<70%): أخضر', (tester) async {
      final (color, width) = await pumpBar(tester, 50, 100);
      expect(color, const Color(0xFF2E9E5B));
      expect(width, 0.5);
    });

    testWidgets('اقتراب (70–90%): أصفر تحذيري', (tester) async {
      final (color, _) = await pumpBar(tester, 80, 100);
      expect(color, const Color(0xFFE8A13C));
    });

    testWidgets('قرب التجاوز (90–100%): برتقالي', (tester) async {
      final (color, _) = await pumpBar(tester, 95, 100);
      expect(color, const Color(0xFFE8722C));
    });

    testWidgets('تجاوز (>100%): أحمر وعرض مقيّد بـ 1.0', (tester) async {
      final (color, width) = await pumpBar(tester, 150, 100);
      expect(color, const Color(0xFFE05C5C));
      expect(width, 1.0); // لا يتجاوز عرض الشريط أبداً
    });

    testWidgets('سقف صفر: لا يُعرض شيء', (tester) async {
      await tester.pumpWidget(
          wrap(const BudgetBar(spentCents: 10, limitCents: 0)));
      expect(find.byType(FractionallySizedBox), findsNothing);
    });
  });

  group('EmptyState', () {
    testWidgets('يعرض العنوان والوصف وزر الإجراء', (tester) async {
      var tapped = false;
      await tester.pumpWidget(wrap(EmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'لا عمليات بعد',
        subtitle: 'سجّل أول مصروف',
        actionLabel: 'إضافة',
        onAction: () => tapped = true,
      )));
      expect(find.text('لا عمليات بعد'), findsOneWidget);
      expect(find.text('سجّل أول مصروف'), findsOneWidget);
      await tester.tap(find.text('إضافة'));
      expect(tapped, isTrue);
    });
  });

  group('SectionHeader', () {
    testWidgets('يعرض العنوان والإجراء الاختياري', (tester) async {
      await tester.pumpWidget(wrap(const SectionHeader(
        title: 'آخر العمليات',
        actionLabel: 'عرض الكل',
      )));
      expect(find.text('آخر العمليات'), findsOneWidget);
      expect(find.text('عرض الكل'), findsOneWidget);
    });
  });

  group('CategoryAvatar', () {
    testWidgets('يعرض الأيقونة الملونة مع اسم معروف وسقوط آمن', (tester) async {
      await tester.pumpWidget(wrap(const CategoryAvatar(
          icon: 'restaurant', colorValue: 0xFFE07C5A)));
      expect(find.byIcon(Icons.restaurant), findsOneWidget);
      // اسم أيقونة غير موجود → أيقونة افتراضية بدل الانهيار
      await tester.pumpWidget(wrap(const CategoryAvatar(
          icon: 'does_not_exist', colorValue: 0xFFE07C5A)));
      expect(find.byIcon(Icons.category), findsOneWidget);
    });
  });
}
