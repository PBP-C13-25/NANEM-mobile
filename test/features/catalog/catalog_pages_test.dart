import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nanem_mobile/app/routes.dart';
import 'package:nanem_mobile/core/api/api_exception.dart';
import 'package:nanem_mobile/core/theme/app_theme.dart';
import 'package:nanem_mobile/core/widgets/widgets.dart';
import 'package:nanem_mobile/features/catalog/models/plant.dart';
import 'package:nanem_mobile/features/catalog/screens/catalog_page.dart';
import 'package:nanem_mobile/features/catalog/screens/plant_detail_page.dart';
import 'package:nanem_mobile/features/guide/widgets/guide_section.dart';

import 'catalog_test_support.dart';

import 'package:nanem_mobile/app/app_services.dart';
import 'package:nanem_mobile/features/guide/models/guide.dart';
import 'package:nanem_mobile/features/guide/service/guide_service.dart';

/// Panduan palsu yang langsung menjawab "belum ada panduan", supaya test
/// katalog tidak bergantung pada jeda & sesi login MockGuideService.
class _NoGuideService implements GuideService {
  @override
  Future<GuideResult> fetch(int plantId) async =>
      GuideResult(plantId: plantId, plantName: 'Kangkung');

  @override
  Future<GuideListResult> list({
    String query = '',
    GuideFilter filter = GuideFilter.all,
  }) => throw UnimplementedError();

  @override
  Future<CultivationGuide> create(int plantId, GuideDraft draft) =>
      throw UnimplementedError();

  @override
  Future<CultivationGuide> update(int plantId, GuideDraft draft) =>
      throw UnimplementedError();

  @override
  Future<void> delete(int plantId) => throw UnimplementedError();
}

void main() {
  late FakeCatalogService service;
  setUp(() {
    service = FakeCatalogService();
    AppServices.guide = _NoGuideService();
  });

  Future<void> open(
    WidgetTester tester,
    Widget page, {
    double width = 390,
    double scale = 1,
    RouteFactory? onGenerateRoute,
  }) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: page,
        onGenerateRoute: onGenerateRoute,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    );
  }

  testWidgets('Loading becomes a plant card with image fallback', (
    tester,
  ) async {
    final pending = Completer<PlantPage>();
    service.onList = (_, _) => pending.future;
    await open(tester, CatalogPage(service: service));
    expect(find.byType(AppSpinner), findsOneWidget);
    pending.complete(const PlantPage(count: 1, results: [testPlant]));
    await tester.pumpAndSettle();
    expect(find.text('Kangkung'), findsOneWidget);
    expect(find.text('Gambar belum tersedia'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Search is debounced and category remains in the request', (
    tester,
  ) async {
    await open(tester, CatalogPage(service: service));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Sayur'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '  kangkung  ');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    expect(service.lists.last.$1['q'], 'kangkung');
    expect(service.lists.last.$1['category'], 'sayur');
    expect(service.lists.last.$2, 1);
  });

  testWidgets('Enter sends a pending search once and skips the same query', (
    tester,
  ) async {
    await open(tester, CatalogPage(service: service));
    await tester.pumpAndSettle();
    final search = find.byType(TextField);

    await tester.enterText(search, 'kangkung');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pump();
    expect(service.lists.length, 2);
    expect(service.lists.last.$1['q'], 'kangkung');

    await tester.pump(const Duration(milliseconds: 450));
    expect(service.lists.length, 2);

    await tester.enterText(search, ' kangkung ');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(service.lists.length, 2);

    await tester.enterText(search, 'bayam');
    await tester.pump(const Duration(milliseconds: 450));
    expect(service.lists.length, 3);
    expect(service.lists.last.$1['q'], 'bayam');
  });

  testWidgets('Returning from detail keeps the catalog scroll and results', (
    tester,
  ) async {
    service.onList = (_, _) async => PlantPage(
      count: 4,
      results: [
        for (var id = 1; id <= 4; id++)
          Plant(
            id: id,
            name: 'Tanaman $id',
            category: 'sayur',
            spaceNeeded: 'small',
          ),
      ],
    );
    await open(
      tester,
      CatalogPage(service: service),
      onGenerateRoute: (settings) {
        expect(settings.name, Routes.plantDetail);
        expect(settings.arguments, 3);
        return MaterialPageRoute<void>(
          settings: settings,
          builder: (_) =>
              Scaffold(appBar: AppBar(title: const Text('Detail uji'))),
        );
      },
    );
    await tester.pumpAndSettle();
    final catalogScroll = find.byType(Scrollable).first;
    final detailButton = find.text('Lihat tanaman').at(2);
    await tester.scrollUntilVisible(
      detailButton,
      350,
      scrollable: catalogScroll,
    );
    await tester.pumpAndSettle();
    final position = tester.state<ScrollableState>(catalogScroll).position;
    final offset = position.pixels;
    expect(offset, greaterThan(0));

    await tester.tap(detailButton);
    await tester.pumpAndSettle();
    expect(find.text('Detail uji'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(service.lists, hasLength(1));
    expect(position.pixels, offset);
    expect(detailButton.hitTestable(), findsOneWidget);
  });

  testWidgets('Bottom sheet applies media filter with existing category', (
    tester,
  ) async {
    await open(tester, CatalogPage(service: service));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, 'Sayur'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Filter & urutan'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hidroponik').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Terapkan filter'));
    await tester.pumpAndSettle();
    expect(service.lists.last.$1['medium'], 'hydroponic');
    expect(service.lists.last.$1['category'], 'sayur');
  });

  testWidgets('Pagination sends the next page and search parameters', (
    tester,
  ) async {
    service.onList = (_, page) async => PlantPage(
      count: 7,
      results: const [testPlant],
      next: page == 1 ? '?page=2' : null,
      previous: page == 2 ? '?page=1' : null,
    );
    await open(tester, CatalogPage(service: service));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'kangkung');
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Berikutnya'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Berikutnya'));
    await tester.pumpAndSettle();
    expect(service.lists.last.$2, 2);
    expect(service.lists.last.$1['q'], 'kangkung');
    expect(find.text('Halaman 2'), findsOneWidget);
  });

  testWidgets('Empty results and failed requests have different states', (
    tester,
  ) async {
    service.onList = (_, _) async => const PlantPage(count: 0, results: []);
    await open(tester, CatalogPage(service: service));
    await tester.pumpAndSettle();
    expect(find.text('Tanaman tidak ditemukan'), findsOneWidget);
    service.onList = (_, _) async =>
        throw const ApiException('Koneksi terputus.');
    await tester.tap(find.text('Atur ulang'));
    await tester.pumpAndSettle();
    expect(find.text('Data belum bisa dimuat'), findsOneWidget);
    service.onList = null;
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(find.text('Kangkung'), findsOneWidget);
  });

  testWidgets('Detail passes the actual plant ID into Nicholas guide section', (
    tester,
  ) async {
    await open(tester, PlantDetailPage(plantId: 7, service: service));
    await tester.pumpAndSettle();
    expect(find.text('Kangkung'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byType(GuideSection),
      400,
      scrollable: find.byType(Scrollable).first,
    );
    expect(tester.widget<GuideSection>(find.byType(GuideSection)).plantId, 7);
    expect(tester.takeException(), isNull);
  });

  testWidgets('A deleted plant shows a clear 404 instead of a blank detail', (
    tester,
  ) async {
    service.onDetail = (_) async =>
        throw const ApiException('Missing', statusCode: 404);
    await open(tester, PlantDetailPage(plantId: 7, service: service));
    await tester.pumpAndSettle();
    expect(find.text('Tanaman tidak ditemukan'), findsOneWidget);
    expect(find.byType(GuideSection), findsNothing);
  });

  testWidgets('Narrow catalog with larger text does not overflow', (
    tester,
  ) async {
    await open(tester, CatalogPage(service: service), width: 320, scale: 1.5);
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Berikutnya'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
