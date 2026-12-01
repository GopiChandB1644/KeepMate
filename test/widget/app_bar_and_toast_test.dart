import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:keepremind/core/design_system/app_colors.dart';
import 'package:keepremind/core/design_system/app_theme.dart';
import 'package:keepremind/shared/widgets/widgets.dart';

void main() {
  group('KeepRemindAppBar & Toast Widget Tests', () {
    testWidgets('KeepRemindAppBar renders title, subtitle, and action',
        (tester) async {
      var backTapped = false;
      var actionTapped = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: KeepRemindAppBar(
              title: 'Add New Item',
              subtitle: 'Enter details or attach document',
              showBack: true,
              onBack: () => backTapped = true,
              actions: [
                CircleIconButton(
                  icon: Icons.check,
                  tooltip: 'Save',
                  onTap: () => actionTapped = true,
                ),
              ],
            ),
            body: const Center(child: Text('Content')),
          ),
        ),
      );

      expect(find.text('Add New Item'), findsOneWidget);
      expect(find.text('Enter details or attach document'), findsOneWidget);
      expect(find.byType(CircleIconButton),
          findsNWidgets(2)); // Back button + Save action

      await tester.tap(find.byTooltip('Save'));
      expect(actionTapped, isTrue);

      await tester.tap(find.byTooltip('Back'));
      expect(backTapped, isTrue);
    });

    testWidgets('showToast displays floating message at top of screen',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (ctx) => ElevatedButton(
                onPressed: () {
                  showToast(
                    ctx,
                    'Document details extracted successfully!',
                    type: ToastType.success,
                  );
                },
                child: const Text('Show Toast'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Show Toast'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Document details extracted successfully!'),
          findsOneWidget);
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
    });

    testWidgets(
        'AppScaffold wraps AppBar and body in theme gradient in both light and dark modes',
        (tester) async {
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: const AppScaffold(
              appBar: KeepRemindAppBar(
                title: 'Add Official Document',
                subtitle: 'Save IDs & get renewal alerts',
              ),
              body: Center(child: Text('Form Body')),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final scaffoldFinder = find.byType(Scaffold);
        expect(scaffoldFinder, findsOneWidget);

        // The themed gradient Container wraps the entire Scaffold (including AppBar)
        final gradientContainer = tester.widget<Container>(
          find
              .ancestor(
                of: scaffoldFinder,
                matching: find.byType(Container),
              )
              .first,
        );
        final decoration = gradientContainer.decoration as BoxDecoration;
        expect(decoration.gradient, isA<LinearGradient>());

        final isDark = theme.brightness == Brightness.dark;
        final titleText =
            tester.widget<Text>(find.text('Add Official Document'));
        expect(
          titleText.style?.color,
          isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
        );
        expect(AppColors.scaffoldGradient, isNotNull);
      }
    });
  });
}
