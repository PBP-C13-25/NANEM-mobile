import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nanem_mobile/app/app_services.dart';
import 'package:nanem_mobile/app/routes.dart';
import 'package:nanem_mobile/core/auth/auth_state.dart';
import 'package:nanem_mobile/features/auth/screens/splash_page.dart';
import 'package:nanem_mobile/features/auth/service/auth_service.dart';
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
  testWidgets('menahan logo setelah animasi selesai sebelum membuka Beranda', (
    tester,
  ) async {
    final service = await _openSplash(tester);
    service.restoredUser.complete(null);
    await tester.pump(const Duration(milliseconds: 1400));
    expect(find.byType(SplashPage), findsOneWidget);
    expect(find.text('Beranda tes'), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);

    await tester.pump(const Duration(milliseconds: 850));
    expect(find.text('Beranda tes'), findsNothing);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpAndSettle();
    expect(find.text('Beranda tes'), findsOneWidget);
    expect(find.byType(SplashPage), findsNothing);
  });

  testWidgets('menunggu pemulihan sesi tanpa menampilkan spinner', (
    tester,
  ) async {
    final service = await _openSplash(tester);
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pump(const Duration(seconds: 1));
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
