import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nanem_mobile/app/app_services.dart';
import 'package:nanem_mobile/app/home_shell.dart';
import 'package:nanem_mobile/app/routes.dart';
import 'package:nanem_mobile/core/auth/auth_state.dart';
import 'package:nanem_mobile/core/config.dart';
import 'package:nanem_mobile/core/mock/mock_session.dart';
import 'package:nanem_mobile/core/theme/app_theme.dart';
import 'package:nanem_mobile/features/catalog/screens/catalog_page.dart';
import 'package:nanem_mobile/features/collection/models/plant_collection.dart';
import 'package:nanem_mobile/features/collection/screens/collection_feed_page.dart';
import 'package:nanem_mobile/features/collection/service/mock_collection_service.dart';
import 'package:nanem_mobile/features/history/screens/history_list_page.dart';
import 'package:nanem_mobile/features/home/screens/home_page.dart';
import 'package:nanem_mobile/features/recommendation/screens/recommendation_form_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _EmptyCollectionService extends MockCollectionService {
  @override
  Future<List<PlantCollection>> getCollections({int? ownerId}) async => [];
}

Widget _app({TransitionBuilder? builder}) => MaterialApp(
  theme: AppTheme.light,
  builder: builder,
  onGenerateRoute: Routes.onGenerateRoute,
  home: const HomeShell(),
);

Finder _homeText(String label) => find.descendant(
  of: find.byType(HomePage),
  matching: find.text(label, findRichText: true),
);

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump();
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MockSession.user = null;
  });

  testWidgets('guest can read the introduction and open recommendations', (
    tester,
  ) async {
    await tester.pumpWidget(_app());
    await tester.pumpAndSettle();

    expect(
      _homeText('Bingung mau\nnanam apa?\nMulai dari tempatmu.'),
      findsOneWidget,
    );
    expect(_homeText('Cara kerja'), findsOneWidget);
    expect(_homeText('Akses cepat'), findsNothing);

    await _tapVisible(tester, _homeText('Temukan tanamanmu'));

    expect(find.byType(RecommendationFormPage).hitTestable(), findsOneWidget);
  });

  testWidgets(
    'home updates with the session and opens the signed-in shortcuts',
    (tester) async {
      final session = AuthState.instance;
      final collectionService = AppServices.collection;
      AppServices.collection = _EmptyCollectionService();
      addTearDown(() async {
        AppServices.collection = collectionService;
        await session.logout();
      });

      await tester.pumpWidget(_app());
      await tester.pumpAndSettle();
      expect(_homeText('Cara kerja'), findsOneWidget);

      MockSession.user = const AppUser(
        id: 3,
        username: 'jihan',
        firstName: 'Jihan',
      );
      await tester.runAsync(session.restoreSession);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(_homeText('Halo, Jihan!'), findsOneWidget);
      expect(_homeText('Cara kerja'), findsNothing);

      await _tapVisible(tester, _homeText('Cari Rekomendasi'));
      expect(find.byType(RecommendationFormPage).hitTestable(), findsOneWidget);

      await _tapVisible(tester, find.text('Beranda'));
      await _tapVisible(tester, _homeText('Katalog Tanaman'));
      expect(find.byType(CatalogPage).hitTestable(), findsOneWidget);

      await _tapVisible(tester, find.text('Beranda'));
      await _tapVisible(tester, _homeText('Koleksi Tanaman'));
      expect(find.byType(CollectionFeedPage).hitTestable(), findsOneWidget);

      await _tapVisible(tester, find.text('Beranda'));
      await _tapVisible(tester, _homeText('Riwayat Rekomendasi'));
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(HistoryListPage).hitTestable(), findsOneWidget);

      await _tapVisible(tester, find.byTooltip('Tutup'));
      await tester.pumpAndSettle();
      await tester.runAsync(session.logout);
      await tester.pumpAndSettle();

      expect(_homeText('Cara kerja'), findsOneWidget);
      expect(_homeText('Halo, Jihan!'), findsNothing);
      await tester.pumpWidget(const SizedBox.shrink());
    },
    skip: !Config.useMock,
  );

  testWidgets('home scrolls on a narrow screen with large text and no motion', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      _app(
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(2), disableAnimations: true),
          child: child!,
        ),
      ),
    );

    final action = _homeText('Rekomendasi');
    await tester.ensureVisible(action);
    await tester.pump();
    expect(action.hitTestable(), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(HomePage),
        matching: find.byWidgetPredicate(
          (widget) => widget is TweenAnimationBuilder<double>,
        ),
      ),
      findsNothing,
    );
    await tester.ensureVisible(_homeText('Kenali dan rawat'));
    await tester.pump();

    expect(_homeText('Kenali dan rawat').hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
