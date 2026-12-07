import '../../../core/api/api_exception.dart';
import '../../../core/auth/app_user.dart';
import '../../../core/mock/mock_session.dart';
import '../models/guide.dart';
import 'guide_service.dart';

class MockGuideService implements GuideService {
  static const List<_MockPlant> _plants = [
    _MockPlant(1, 'Kangkung', 'Ipomoea aquatica', 'Sayur'),
    _MockPlant(2, 'Bayam', 'Amaranthus tricolor', 'Sayur'),
    _MockPlant(3, 'Selada', 'Lactuca sativa', 'Sayur'),
    _MockPlant(4, 'Cabai Rawit', 'Capsicum frutescens', 'Sayur'),
    _MockPlant(5, 'Tomat', 'Solanum lycopersicum', 'Buah'),
    _MockPlant(6, 'Pisang', 'Musa paradisiaca', 'Buah'),
    _MockPlant(7, 'Mint', 'Mentha piperita', 'Herbal'),
    _MockPlant(8, 'Lidah Buaya', 'Aloe vera', 'Herbal'),
    _MockPlant(9, 'Monstera', 'Monstera deliciosa', 'Hias'),
    _MockPlant(11, 'Kemangi', 'Ocimum basilicum', 'Herbal'),
  ];

  static final Map<int, CultivationGuide> _guides = {};
  static int _nextId = 1;
  static bool _seeded = false;

  static void reset() {
    _guides.clear();
    _nextId = 1;
    _seeded = false;
  }

  @override
  Future<GuideResult> fetch(int plantId) async {
    await MockSession.delay();
    _requireUser();
    final plant = _plant(plantId);
    _ensureSeeded();
    return GuideResult(
      plantId: plant.id,
      plantName: plant.name,
      guide: _guides[plantId],
    );
  }

  @override
  Future<GuideListResult> list({
    String query = '',
    GuideFilter filter = GuideFilter.all,
  }) async {
    await MockSession.delay();
    _requireAdmin();
    _ensureSeeded();
    final keyword = query.trim().toLowerCase();
    final plants = [..._plants]..sort((a, b) => a.name.compareTo(b.name));
    final items = plants
        .where(
          (plant) =>
              keyword.isEmpty ||
              plant.name.toLowerCase().contains(keyword) ||
              plant.scientificName.toLowerCase().contains(keyword),
        )
        .where((plant) {
          final has = _guides.containsKey(plant.id);
          return switch (filter) {
            GuideFilter.all => true,
            GuideFilter.exists => has,
            GuideFilter.missing => !has,
          };
        })
        .map(
          (plant) => GuideListItem(
            id: plant.id,
            name: plant.name,
            scientificName: plant.scientificName,
            categoryLabel: plant.categoryLabel,
            hasGuide: _guides.containsKey(plant.id),
            guideUpdatedAt: _guides[plant.id]?.updatedAt,
          ),
        )
        .toList();
    return GuideListResult(
      summary: GuideSummary(
        total: _plants.length,
        withGuide: _guides.length,
        withoutGuide: _plants.length - _guides.length,
      ),
      plants: items,
    );
  }

  @override
  Future<CultivationGuide> create(int plantId, GuideDraft draft) async {
    await MockSession.delay();
    _requireAdmin();
    _plant(plantId);
    _ensureSeeded();
    if (_guides.containsKey(plantId)) {
      throw const ApiException(
        'Panduan untuk tanaman ini sudah ada. Gunakan PATCH untuk mengubahnya.',
        statusCode: 409,
      );
    }
    _validate(draft);
    return _store(plantId, draft);
  }

  @override
  Future<CultivationGuide> update(int plantId, GuideDraft draft) async {
    await MockSession.delay();
    _requireAdmin();
    _plant(plantId);
    _ensureSeeded();
    if (!_guides.containsKey(plantId)) {
      throw const ApiException('Panduan tidak ditemukan.', statusCode: 404);
    }
    _validate(draft);
    return _store(plantId, draft);
  }

  @override
  Future<void> delete(int plantId) async {
    await MockSession.delay();
    _requireAdmin();
    _ensureSeeded();
    if (_guides.remove(plantId) == null) {
      throw const ApiException('Panduan tidak ditemukan.', statusCode: 404);
    }
  }

  static AppUser _requireUser() {
    final user = MockSession.user;
    if (user == null) {
      throw const ApiException(
        'Silakan masuk terlebih dahulu.',
        statusCode: 401,
      );
    }
    return user;
  }

  static void _requireAdmin() {
    final user = _requireUser();
    if (!user.isStaff) {
      throw const ApiException(
        'Anda tidak memiliki izin untuk melakukan tindakan ini.',
        statusCode: 403,
      );
    }
  }

  static _MockPlant _plant(int plantId) {
    for (final plant in _plants) {
      if (plant.id == plantId) return plant;
    }
    throw const ApiException('Tanaman tidak ditemukan.', statusCode: 404);
  }

  static void _validate(GuideDraft draft) {
    final errors = <String, List<String>>{};
    if (draft.steps.every((step) => step.trim().isEmpty)) {
      errors['planting_steps'] = ['Isi minimal satu langkah menanam.'];
    }
    if (!wateringChoices.containsKey(draft.wateringFrequency)) {
      errors['watering_frequency'] = ['Pilih frekuensi penyiraman.'];
    }
    if (!fertilizingChoices.containsKey(draft.fertilizingFrequency)) {
      errors['fertilizing_frequency'] = ['Pilih frekuensi pemupukan.'];
    }
    if (draft.isHarvestable) {
      final min = draft.harvestDaysMin;
      final max = draft.harvestDaysMax;
      if (min != null && min < 1) {
        errors['harvest_days_min'] = [
          'Pastikan nilai ini lebih besar dari atau sama dengan 1.',
        ];
      }
      if (max != null && max < 1) {
        errors['harvest_days_max'] = [
          'Pastikan nilai ini lebih besar dari atau sama dengan 1.',
        ];
      }
      if (min == null && max == null && draft.harvestNote.trim().isEmpty) {
        errors['harvest_days_min'] = [
          'Isi perkiraan hari panen atau tulis catatan panen.',
        ];
      }
      if (min != null && max != null && min > max) {
        errors['harvest_days_max'] = [
          'Hari panen paling lambat tidak boleh lebih kecil dari yang paling cepat.',
        ];
      }
    }
    if (errors.isNotEmpty) {
      throw ApiException(
        errors.values.first.first,
        statusCode: 400,
        fieldErrors: errors,
      );
    }
  }

  static CultivationGuide _store(int plantId, GuideDraft draft) {
    final existing = _guides[plantId];
    final harvestable = draft.isHarvestable;
    final min = harvestable ? draft.harvestDaysMin : null;
    final max = harvestable ? draft.harvestDaysMax : null;
    final guide = CultivationGuide(
      id: existing?.id ?? _nextId++,
      plantId: plantId,
      steps: draft.steps
          .map((step) => step.trim())
          .where((step) => step.isNotEmpty)
          .toList(),
      wateringFrequency: draft.wateringFrequency,
      wateringLabel:
          wateringChoices[draft.wateringFrequency] ?? draft.wateringFrequency,
      wateringNote: draft.wateringNote.trim(),
      fertilizingFrequency: draft.fertilizingFrequency,
      fertilizingLabel:
          fertilizingChoices[draft.fertilizingFrequency] ??
          draft.fertilizingFrequency,
      fertilizingNote: draft.fertilizingNote.trim(),
      isHarvestable: harvestable,
      harvestDaysMin: min,
      harvestDaysMax: max,
      harvestLabel: _harvestLabel(harvestable, min, max),
      harvestNote: draft.harvestNote.trim(),
      updatedAt: DateTime.now(),
    );
    _guides[plantId] = guide;
    return guide;
  }

  static String _harvestLabel(bool harvestable, int? min, int? max) {
    if (!harvestable) return 'Tidak ada waktu panen';
    if (min != null && max != null && min != max) {
      return '$min-$max hari setelah tanam';
    }
    final single = min ?? max;
    if (single != null) return 'Sekitar $single hari setelah tanam';
    return 'Lihat catatan panen';
  }

  static void _ensureSeeded() {
    if (_seeded) return;
    _seeded = true;
    _store(
      1,
      const GuideDraft(
        steps: [
          'Rendam benih kangkung selama 6 jam.',
          'Tebar benih secara merata di media tanam yang gembur.',
          'Tutup tipis dengan media, lalu siram dengan sprayer.',
          'Letakkan di tempat yang terkena sinar matahari langsung.',
        ],
        wateringFrequency: 'daily',
        wateringNote: 'Siram pagi dan sore agar media tetap lembap.',
        fertilizingFrequency: 'biweekly',
        fertilizingNote: 'Pupuk kompos cair secukupnya.',
        isHarvestable: true,
        harvestDaysMin: 21,
        harvestDaysMax: 30,
        harvestNote: 'Panen saat tinggi tanaman sekitar 25 cm.',
      ),
    );
    _store(
      2,
      const GuideDraft(
        steps: [
          'Semai benih bayam di media yang lembap.',
          'Pindahkan bibit saat sudah memiliki 3-4 helai daun.',
          'Beri jarak antar tanaman sekitar 10 cm.',
        ],
        wateringFrequency: 'every_2_3_days',
        fertilizingFrequency: 'monthly',
        isHarvestable: true,
        harvestDaysMin: 25,
        harvestDaysMax: 40,
      ),
    );
    _store(
      4,
      const GuideDraft(
        steps: [
          'Semai biji cabai hingga muncul 4 helai daun.',
          'Pindahkan ke pot berdiameter minimal 30 cm.',
          'Pasang ajir agar batang tidak roboh.',
          'Pangkas tunas air yang tumbuh di ketiak daun.',
        ],
        wateringFrequency: 'when_dry',
        wateringNote: 'Jangan sampai media tergenang.',
        fertilizingFrequency: 'weekly',
        fertilizingNote: 'Gunakan pupuk NPK saat mulai berbunga.',
        isHarvestable: true,
        harvestDaysMin: 90,
        harvestDaysMax: 120,
        harvestNote: 'Petik saat buah berwarna merah penuh.',
      ),
    );
    _store(
      11,
      const GuideDraft(
        steps: [
          'Tanam biji kemangi di media yang kaya humus.',
          'Letakkan di tempat dengan sinar matahari 6 jam sehari.',
          'Pangkas pucuk agar tumbuh bercabang.',
        ],
        wateringFrequency: 'every_2_3_days',
        fertilizingFrequency: 'as_needed',
        isHarvestable: true,
        harvestDaysMin: 30,
        harvestDaysMax: 45,
      ),
    );
  }
}

class _MockPlant {
  const _MockPlant(this.id, this.name, this.scientificName, this.categoryLabel);

  final int id;
  final String name;
  final String scientificName;
  final String categoryLabel;
}
