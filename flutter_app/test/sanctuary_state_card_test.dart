import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sakeenah/ui/widgets/sanctuary_state_card.dart';

void main() {
  testWidgets(
    'technical details expand over the card surface without hiding Material ink',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: SanctuaryStateCard.error(
                title: 'مواقيت الصلاة غير متاحة',
                message: 'تعذر حساب المواقيت.',
                diagnostic: 'Native prayer schedule is incomplete.',
                isArabic: true,
                surfaceColor: const Color(0xFFFCFAF5),
                borderColor: const Color(0xFFDDCCB5),
                inkColor: const Color(0xFF332A24),
                mutedInkColor: const Color(0xFF685A50),
                subtleInkColor: const Color(0xFF77675B),
                accentColor: const Color(0xFF8C4E38),
              ),
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      final details = find.text('التفاصيل التقنية (للدعم)');
      expect(details, findsOneWidget);

      await tester.tap(details);
      await tester.pumpAndSettle();

      expect(find.text('Native prayer schedule is incomplete.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
