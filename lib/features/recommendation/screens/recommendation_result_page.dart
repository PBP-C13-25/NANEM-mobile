import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../app/routes.dart';
import '../../../core/api/api_error.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/widgets/widgets.dart';
import '../../history/screens/history_detail_page.dart';
import '../models/recommendation.dart';
import '../widgets/detail_header.dart';
import '../widgets/land_analysis_card.dart';
import '../widgets/plant_list_section.dart';
import '../widgets/rec_style.dart';

/// Hasil Rekomendasi — PIC: Jihan. Sama dengan result.html di web.
/// Menyimpan riwayat memakai `result_token` (berlaku 1 hari) dari respons.
/// Route: Routes.recommendationResult, arguments: RecommendationResponse (semua).
///
/// Kembali ke form dengan hasil:
/// - null           → "Ubah data lahan" / ✕ / back: isian form tetap
/// - [resetResult]  → "Cari lagi": form dikosongkan
/// - [openHistory]  → "Semua riwayat" dari detail: form dikosongkan, lalu
///                    Daftar Riwayat dibuka
class RecommendationResultPage extends StatefulWidget {
  const RecommendationResultPage({super.key, required this.response});

  final RecommendationResponse response;

  static const String resetResult = 'reset';
  static const String openHistory = 'open-history';

  @override
  State<RecommendationResultPage> createState() =>
      _RecommendationResultPageState();
}

class _RecommendationResultPageState extends State<RecommendationResultPage> {
  bool _saving = false;
  int? _savedId;

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      // Alur guest → masuk → simpan: result_token dari respons rekomendasi
      // tetap dipegang halaman ini, jadi bisa disimpan setelah login.
      final saved = await AppServices.history.save(widget.response.resultToken);
      if (!mounted) return;
      setState(() => _savedId = saved.id);
      if (saved.created) showToast(context, 'Rekomendasi disimpan ke riwayat.');
      await _openHistory(saved.id);
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Buka riwayat yang baru disimpan. Kalau di sana dihapus, tombol
  /// kembali jadi "Simpan ke riwayat" (hasil masih bisa disimpan lagi).
  Future<void> _openHistory(int id) async {
    final result = await HistoryDetailPage.open(context, id);
    if (!mounted) return;
    if (result == HistoryDetailPage.allHistory) {
      Navigator.of(context).pop(RecommendationResultPage.openHistory);
    } else if (HistoryDetailPage.isRemoved(result)) {
      setState(() => _savedId = null);
    }
  }

  void _openPlant(PlantRecommendation plant) {
    Navigator.of(context)
        .pushNamed(Routes.plantDetail, arguments: plant.plantId);
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.response.result;

    return Scaffold(
      appBar: const NanemAppBar(showClose: false),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          ListenableBuilder(
            listenable: AuthState.instance,
            builder: (context, _) {
              final loggedIn = AuthState.instance.isLoggedIn;
              // can_save di server = sudah login; ikut status login terbaru
              // supaya tombol Simpan langsung muncul setelah guest masuk.
              final canSave = loggedIn;
              return DetailHeader(
                backLabel: 'Ubah data lahan',
                onBack: () => Navigator.of(context).pop(),
                title: 'Hasil untuk "${result.landName}"',
                topPlant: result.plants.isEmpty ? null : result.plants.first,
                actions: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ..._saveActions(canSave: canSave, loggedIn: loggedIn),
                    AppButton(
                      label: 'Cari lagi',
                      icon: AppIcons.search,
                      variant: AppButtonVariant.outline,
                      size: AppButtonSize.sm,
                      block: true,
                      onPressed: () =>
                          Navigator.of(context)
                              .pop(RecommendationResultPage.resetResult),
                    ),
                  ],
                ),
                note: loggedIn ? null : _guestNote(),
              );
            },
          ),
          const SizedBox(height: 20),
          LandAnalysisCard(
            environment: result.environment,
            latitude: result.latitude,
            longitude: result.longitude,
            landArea: result.landArea,
            mediumLabel: result.plantingMediumLabel,
          ),
          const SizedBox(height: 20),
          PlantListSection(
            plants: result.plants,
            onPlantTap: _openPlant,
            onEmptyAction: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  /// Simpan / Tersimpan + Lihat di riwayat / Masuk untuk menyimpan.
  List<Widget> _saveActions({required bool canSave, required bool loggedIn}) {
    final savedId = _savedId;
    if (canSave && savedId != null) {
      return [
        const _SavedLabel(),
        const SizedBox(height: 8),
        AppButton(
          label: 'Lihat di riwayat',
          variant: AppButtonVariant.outline,
          size: AppButtonSize.sm,
          block: true,
          onPressed: () => _openHistory(savedId),
        ),
        const SizedBox(height: 8),
      ];
    }
    if (canSave) {
      return [
        AppButton(
          label: 'Simpan ke riwayat',
          icon: AppIcons.bookmark,
          size: AppButtonSize.sm,
          block: true,
          loading: _saving,
          onPressed: _save,
        ),
        const SizedBox(height: 8),
      ];
    }
    if (!loggedIn) {
      return [
        AppButton(
          label: 'Masuk untuk menyimpan',
          icon: AppIcons.bookmark,
          size: AppButtonSize.sm,
          block: true,
          onPressed: () => Navigator.of(context).pushNamed(Routes.login),
        ),
        const SizedBox(height: 8),
      ];
    }
    return const [];
  }

  /// "Belum punya akun? Daftar gratis supaya hasil ini bisa disimpan ke riwayat."
  Widget _guestNote() {
    return Text.rich(
      TextSpan(
        text: 'Belum punya akun? ',
        children: [
          TextSpan(
            text: 'Daftar gratis',
            style: const TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.underline,
            ),
            recognizer: TapGestureRecognizer()
              ..onTap = () => Navigator.of(context).pushNamed(Routes.register),
          ),
          const TextSpan(text: ' supaya hasil ini bisa disimpan ke riwayat.'),
        ],
      ),
    );
  }
}

/// Label "Tersimpan" (.result__saved).
class _SavedLabel extends StatelessWidget {
  const _SavedLabel();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      decoration: const ShapeDecoration(
        color: RecStyle.highSoft,
        shape: StadiumBorder(),
      ),
      child: const Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(AppIcons.check, size: 16, color: RecStyle.highColor),
          SizedBox(width: 6),
          Text(
            'Tersimpan',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: RecStyle.highColor,
            ),
          ),
        ],
      ),
    );
  }
}
