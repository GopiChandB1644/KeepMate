import 'dart:convert';
import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:keepremind/app/router/app_routes.dart';
import 'package:keepremind/core/design_system/app_theme.dart';
import 'package:keepremind/core/localization/app_languages.dart';
import 'package:keepremind/core/localization/app_strings.dart';
import 'package:keepremind/features/splash/pages/splash_page.dart';

class _TestMemoryAssetLoader extends AssetLoader {
  final Map<String, Map<String, dynamic>> translations;

  const _TestMemoryAssetLoader(this.translations);

  @override
  Future<Map<String, dynamic>> load(String path, Locale locale) async {
    return Map<String, dynamic>.from(
      translations[locale.languageCode] ?? const {},
    );
  }
}

void main() {
  late Map<String, Map<String, dynamic>> translations;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    translations = {};
    for (final lang in AppLanguages.supportedLanguages) {
      final raw = File('assets/translations/${lang.languageCode}.json')
          .readAsStringSync();
      translations[lang.languageCode] =
          json.decode(raw) as Map<String, dynamic>;
    }
  });

  group('3D SplashScreen Widget & Multi-Locale Tests', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
          'SplashPage renders cleanly without overflow across animation frames ($brightness)',
          (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final errors = <FlutterErrorDetails>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          errors.add(details);
        };
        addTearDown(() => FlutterError.onError = prevOnError);

        bool completed = false;
        await tester.pumpWidget(
          MaterialApp(
            theme: brightness == Brightness.dark
                ? AppTheme.darkTheme
                : AppTheme.lightTheme,
            home: SplashPage(
              displayDuration: const Duration(milliseconds: 1200),
              onCompleted: () => completed = true,
            ),
          ),
        );

        // Advance through intro 3D reveal, check stroke, sheen sweep, and orbital hover
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pump(const Duration(milliseconds: 500));

        expect(find.textContaining('KeepRemind'), findsOneWidget);
        expect(find.text(AppStrings.appTagline), findsOneWidget);

        // Wait through hold duration & exit transition
        await tester.pump(const Duration(milliseconds: 600));
        expect(completed, isTrue);
        expect(errors, isEmpty,
            reason: errors.map((e) => e.exceptionAsString()).join('\n'));
      });
    }

    testWidgets('SplashPage navigates via GoRouter to AppRoutes.home when done',
        (tester) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final router = GoRouter(
        initialLocation: AppRoutes.splash,
        routes: [
          GoRoute(
            path: AppRoutes.splash,
            builder: (context, state) => const SplashPage(
              displayDuration: Duration(milliseconds: 600),
            ),
          ),
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) => const Scaffold(
              body: Center(child: Text('Home Arrived')),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: router,
        ),
      );

      await tester.pump(const Duration(milliseconds: 650));
      await tester.pump(const Duration(milliseconds: 450));
      await tester.pump(const Duration(milliseconds: 450));

      expect(find.text('Home Arrived'), findsOneWidget);
    });

    for (final lang in AppLanguages.supportedLanguages) {
      testWidgets(
          'SplashPage localized tagline renders without overflow in ${lang.languageCode}',
          (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final errors = <FlutterErrorDetails>[];
        final prevOnError = FlutterError.onError;
        FlutterError.onError = (details) {
          errors.add(details);
        };
        addTearDown(() => FlutterError.onError = prevOnError);

        await tester.pumpWidget(
          EasyLocalization(
            key: ValueKey('splash_loc_${lang.languageCode}'),
            supportedLocales: AppLanguages.supportedLocales,
            path: 'assets/translations',
            fallbackLocale: const Locale('en'),
            startLocale: lang.locale,
            saveLocale: false,
            useOnlyLangCode: true,
            assetLoader: _TestMemoryAssetLoader(translations),
            child: Builder(
              builder: (locContext) {
                return MaterialApp(
                  theme: AppTheme.lightTheme,
                  localizationsDelegates: locContext.localizationDelegates,
                  supportedLocales: locContext.supportedLocales,
                  locale: locContext.locale,
                  home: SplashPage(
                    displayDuration: const Duration(milliseconds: 2000),
                    onCompleted: () {},
                  ),
                );
              },
            ),
          ),
        );

        await tester.pump();
        await tester.pump(const Duration(milliseconds: 1400));

        final expectedTagline =
            translations[lang.languageCode]![AppStrings.appTagline] as String;
        expect(find.text(expectedTagline), findsOneWidget);
        expect(errors, isEmpty,
            reason: errors.map((e) => e.exceptionAsString()).join('\n'));
      });
    }
  });
}
