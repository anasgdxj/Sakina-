import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:sakeenah/core/theme/app_colors.dart';
import 'package:sakeenah/core/theme/app_theme.dart';
import 'package:sakeenah/core/widgets/app_card.dart';
import 'package:sakeenah/core/widgets/primary_button.dart';
import 'package:sakeenah/core/widgets/progress_ring.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('AppTheme', () {
    test('light theme uses Material 3, the bundled Arabic font, and the requested palette', () {
      expect(AppTheme.light.useMaterial3, isTrue);
      expect(AppTheme.light.brightness, Brightness.light);
      expect(AppTheme.light.colorScheme.primary, AppColors.gold);
      expect(AppTheme.light.colorScheme.primaryContainer, AppColors.navy);
      expect(AppTheme.light.scaffoldBackgroundColor, AppColors.ivory);
      expect(AppTheme.light.textTheme.bodyMedium?.fontFamily, 'IBMPlexSansArabic');
    });

    test('dark theme uses Material 3 and the dark palette', () {
      expect(AppTheme.dark.useMaterial3, isTrue);
      expect(AppTheme.dark.brightness, Brightness.dark);
      expect(AppTheme.dark.scaffoldBackgroundColor, AppColors.darkBackground);
      expect(AppTheme.dark.colorScheme.onSurface, AppColors.darkText);
    });
  });

  testWidgets('ProgressRing clamps values to the valid range', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: Center(
            child: ProgressRing(value: 1.5, size: 64),
          ),
        ),
      ),
    );

    expect(find.text('100%'), findsOneWidget);
    final indicator = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(indicator.value, 1.0);
  });

  testWidgets('AppCard renders as a shared Material card', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: AppCard(child: Text('بطاقة مشتركة')),
        ),
      ),
    );

    expect(find.byType(Card), findsOneWidget);
    expect(find.text('بطاقة مشتركة'), findsOneWidget);
  });

  testWidgets('PrimaryButton respects the disabled state', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(
          body: PrimaryButton(
            label: 'متابعة',
            onPressed: null,
          ),
        ),
      ),
    );

    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
  });
}
