import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nanem_mobile/core/api/api_exception.dart';
import 'package:nanem_mobile/core/widgets/widgets.dart';
import 'package:nanem_mobile/features/guide/models/guide.dart';
import 'package:nanem_mobile/features/guide/service/guide_service.dart';
import 'package:nanem_mobile/features/guide/widgets/guide_section.dart';

class _FakeGuideService implements GuideService {
  _FakeGuideService(this.onFetch);

  final Future<GuideResult> Function() onFetch;

  @override
  Future<GuideResult> fetch(int plantId) => onFetch();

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

const _noGuide = GuideResult(plantId: 1, plantName: 'Selada');

GuideResult _withGuide() => GuideResult(
  plantId: 1,
  plantName: 'Kangkung',
  guide: CultivationGuide.fromJson({
    'id': 5,
    'plant_id': 1,
    'planting_steps': ['Rendam benih', 'Tebar benih'],
    'watering_frequency': 'daily',
    'watering_frequency_label': 'Setiap hari',
    'watering_note': 'Pagi hari',
    'fertilizing_frequency': 'monthly',
    'fertilizing_frequency_label': 'Sebulan sekali',
    'is_harvestable': true,
    'harvest_days_min': 25,
    'harvest_days_max': 30,
    'harvest_label': '25-30 hari setelah tanam',
  }),
);

Widget _host(GuideService service) => MaterialApp(
  home: Scaffold(
    body: SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: GuideSection(plantId: 1, service: service),
      ),
    ),
  ),
);

void main() {
  testWidgets('menampilkan spinner saat memuat', (tester) async {
    final completer = Completer<GuideResult>();

    await tester.pumpWidget(_host(_FakeGuideService(() => completer.future)));
    await tester.pump();

    expect(find.text('Panduan Budidaya'), findsOneWidget);
    expect(find.byType(AppSpinner), findsOneWidget);

    completer.complete(_noGuide);
    await tester.pumpAndSettle();

    expect(find.byType(AppSpinner), findsNothing);
  });

  testWidgets('tanaman tanpa panduan menampilkan teks kosong', (tester) async {
    await tester.pumpWidget(_host(_FakeGuideService(() async => _noGuide)));
    await tester.pumpAndSettle();

    expect(find.text('Panduan belum tersedia untuk Selada.'), findsOneWidget);
    expect(find.text('Tambah panduan'), findsNothing);
  });

  testWidgets('menampilkan isi panduan', (tester) async {
    await tester.pumpWidget(_host(_FakeGuideService(() async => _withGuide())));
    await tester.pumpAndSettle();

    expect(find.text('Cara menanam'), findsOneWidget);
    expect(find.text('Rendam benih'), findsOneWidget);
    expect(find.text('Tebar benih'), findsOneWidget);
    expect(find.text('Setiap hari'), findsOneWidget);
    expect(find.text('Pagi hari'), findsOneWidget);
    expect(find.text('Sebulan sekali'), findsOneWidget);
    expect(find.text('25-30 hari setelah tanam'), findsOneWidget);
    expect(find.text('Edit panduan'), findsNothing);
  });

  testWidgets('error menampilkan pesan dan bisa dicoba lagi', (tester) async {
    var calls = 0;
    final service = _FakeGuideService(() {
      calls++;
      if (calls == 1) {
        return Future<GuideResult>.error(
          const ApiException(ApiException.networkMessage),
        );
      }
      return Future<GuideResult>.value(_noGuide);
    });

    await tester.pumpWidget(_host(service));
    await tester.pumpAndSettle();

    expect(find.text(ApiException.networkMessage), findsOneWidget);
    expect(find.text('Coba lagi'), findsOneWidget);

    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();

    expect(find.text(ApiException.networkMessage), findsNothing);
    expect(find.text('Panduan belum tersedia untuk Selada.'), findsOneWidget);
    expect(calls, 2);
  });
}
