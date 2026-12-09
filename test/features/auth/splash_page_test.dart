import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nanem_mobile/app/app_services.dart';
import 'package:nanem_mobile/app/routes.dart';
import 'package:nanem_mobile/core/auth/auth_state.dart';
import 'package:nanem_mobile/features/auth/screens/splash_page.dart';
import 'package:nanem_mobile/features/auth/service/auth_service.dart';
import 'package:nanem_mobile/features/auth/widgets/splash_logo.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SessionService extends Fake implements AuthService {
  final restoredUser = Completer<AppUser?>();

  @override
  Future<AppUser?> me() => restoredUser.future;
}

Widget _app({bool reduceMotion = false}) => MaterialApp(
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: child!,
  ),
  home: const SplashPage(),
  routes: {Routes.home: (_) => const Scaffold(body: Text('Beranda tes'))},
);

Future<_SessionService> _openSplash(
  WidgetTester tester, {
  bool reduceMotion = false,
}) async {
  SharedPreferences.setMockInitialValues({});
  final original = AppServices.auth;
  final service = _SessionService();
  AppServices.auth = service;
  addTearDown(() {
    AppServices.auth = original;
    AuthState.instance.handleUnauthorized();
  });
  await tester.pumpWidget(_app(reduceMotion: reduceMotion));
  await tester.pump();
  return service;
}

void main() {
  testWidgets(
    'garis logo cepat tergambar dan jeda terjadi setelah lockup lengkap',
    (tester) async {
      final service = await _openSplash(tester);
      service.restoredUser.complete(null);
      final logo = find.byType(SplashLogo);
      final wordmark = find.text('Nanem');
      final fade = find.ancestor(of: wordmark, matching: find.byType(Opacity));
      final initialCenter = tester.getCenter(logo);
      expect(tester.getSize(logo).width, 90);
      expect(tester.widget<SplashLogo>(logo).progress, 0);

      await tester.pump(const Duration(milliseconds: 210));
      expect(tester.getSize(logo).width, greaterThan(90));
      expect(tester.widget<SplashLogo>(logo).progress, closeTo(1 / 3, 0.01));

      await tester.pump(const Duration(milliseconds: 420));
      expect(find.byType(SplashPage), findsOneWidget);
      expect(tester.getSize(logo).width, 168);
      expect(tester.getCenter(logo), initialCenter);
      expect(tester.widget<SplashLogo>(logo).progress, 1);
      expect(tester.widget<Opacity>(fade).opacity, 0);
      expect(find.text('Beranda tes'), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.pump(const Duration(milliseconds: 270));
      expect(tester.getSize(logo).width, lessThan(168));
      expect(tester.getCenter(logo).dx, lessThan(initialCenter.dx));
      expect(tester.widget<Opacity>(fade).opacity, 0);

      await tester.pump(const Duration(milliseconds: 900));
      expect(tester.getSize(logo).width, 64);
      expect(tester.getCenter(logo).dx, lessThan(initialCenter.dx));
      expect(
        tester.getRect(logo).right,
        lessThan(tester.getRect(wordmark).left),
      );
      expect(tester.widget<Opacity>(fade).opacity, 1);
      expect(tester.widget<Text>(wordmark).style?.fontWeight, FontWeight.w800);
      expect(find.text('Beranda tes'), findsNothing);

      await tester.pump(const Duration(milliseconds: 2200));
      expect(tester.getSize(logo).width, 64);
      expect(tester.widget<Opacity>(fade).opacity, 1);
      expect(find.text('Beranda tes'), findsNothing);

      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.text('Beranda tes'), findsOneWidget);
      expect(find.byType(SplashPage), findsNothing);
    },
  );

  testWidgets('menunggu pemulihan sesi tanpa menampilkan spinner', (
    tester,
  ) async {
    final service = await _openSplash(tester);
    await tester.pump(const Duration(milliseconds: 4400));
    expect(find.byType(SplashPage), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    service.restoredUser.complete(
      const AppUser(id: 1, username: 'bobby', firstName: 'Bobby'),
    );
    await tester.pumpAndSettle();
    expect(AuthState.instance.user?.username, 'bobby');
    expect(find.text('Beranda tes'), findsOneWidget);
  });

  testWidgets('Reduce Motion membuka Beranda segera setelah sesi siap', (
    tester,
  ) async {
    final service = await _openSplash(tester, reduceMotion: true);
    expect(find.byType(SplashPage), findsOneWidget);
    service.restoredUser.complete(null);
    await tester.pumpAndSettle();
    expect(find.text('Beranda tes'), findsOneWidget);
  });
}
