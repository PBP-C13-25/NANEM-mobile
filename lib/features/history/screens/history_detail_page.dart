import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../app/routes.dart';
import '../../../core/api/api_error.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../../recommendation/models/plant_recommendation.dart';
import '../../recommendation/widgets/detail_header.dart';
import '../../recommendation/widgets/land_analysis_card.dart';
import '../../recommendation/widgets/plant_list_section.dart';
import '../models/history.dart';

/// Detail Riwayat — PIC: Jihan. Sama dengan history_detail.html di web.
/// Route: Routes.historyDetail, arguments: int id, atau (int id, bool fromList) (user).
/// Hasil saat halaman ditutup: [deleted] (dihapus di sini) atau [gone]
/// (sudah tidak ada, 404). Toast-nya dimunculkan oleh halaman tujuan, bukan
/// di sini, supaya toast tidak ikut "pindah halaman" di tengah animasi.
/// Pakai [HistoryDetailPage.open] untuk membuka halaman ini.
class HistoryDetailPage extends StatefulWidget {
  const HistoryDetailPage({
    super.key,
    required this.historyId,
    this.fromList = false,
  });

  /// Dari arguments route: `int id` atau `(int id, bool fromList)`.
  factory HistoryDetailPage.fromArgs(Object? args) => switch (args) {
    (final int id, final bool fromList) => HistoryDetailPage(
      historyId: id,
      fromList: fromList,
    ),
    final int id => HistoryDetailPage(historyId: id),
    _ => throw ArgumentError(
      'Routes.historyDetail butuh id riwayat, dapat: $args',
    ),
  };

  final int historyId;

  /// Dibuka dari Daftar Riwayat? Kalau tidak (mis. dari halaman hasil setelah
  /// disimpan), "Semua riwayat" membuka Daftar Riwayat, bukan sekadar kembali.
  final bool fromList;

  static const String deleted = 'deleted';
  static const String gone = 'gone';

  /// "Semua riwayat" ditekan di detail yang TIDAK dibuka dari Daftar Riwayat.
  /// Halaman pembuka yang memutuskan cara membuka Daftar Riwayat.
  static const String allHistory = 'all-history';

  static bool isRemoved(String? result) => result == deleted || result == gone;

  /// Buka detail riwayat, lalu tampilkan toast kalau riwayatnya dihapus /
  /// sudah tidak ada. Mengembalikan [deleted], [gone], [allHistory], atau null.
  static Future<String?> open(
    BuildContext context,
    int historyId, {
    bool fromList = false,
  }) async {
    final popped = await Navigator.of(context)
        .pushNamed(Routes.historyDetail, arguments: (historyId, fromList));
    final result = popped is String ? popped : null;
    if (!isRemoved(result)) return result;
    if (!context.mounted) return result;

    // Future push selesai begitu pop dipanggil, saat animasi tutup halaman
    // detail masih berjalan. Toast baru dimunculkan setelah animasinya selesai.
    await _waitForTransition(context);
    if (!context.mounted) return result;
    if (result == deleted) {
      showToast(context, 'Riwayat dihapus.');
    } else {
      showToast(
        context,
        'Riwayat ini sudah tidak ada.',
        type: MessageType.warning,
      );
    }
    return result;
  }

  static Future<void> _waitForTransition(BuildContext context) async {
    final animation = ModalRoute.of(context)?.secondaryAnimation;
    if (animation == null || animation.status == AnimationStatus.dismissed) {
      return;
    }
    final done = Completer<void>();
    void listener(AnimationStatus status) {
      if (status == AnimationStatus.dismissed && !done.isCompleted) {
        done.complete();
      }
    }

    animation.addStatusListener(listener);
    try {
      await done.future.timeout(const Duration(seconds: 1), onTimeout: () {});
    } finally {
      animation.removeStatusListener(listener);
    }
  }

  @override
  State<HistoryDetailPage> createState() => _HistoryDetailPageState();
}

class _HistoryDetailPageState extends State<HistoryDetailPage> {
  HistoryDetail? _item;
  ApiException? _error;
  bool _busy = false;

  /// Sudah menutup halaman ini? Mencegah pop dua kali dan setState setelahnya.
  bool _leaving = false;

  void _leave(String result) {
    if (!mounted) return;
    if (_leaving) return;
    _leaving = true;
    Navigator.of(context).pop(result);
  }

  void _openAllHistory() {
    if (widget.fromList) {
      Navigator.of(context).pop();
    } else {
      // Dari halaman hasil: detail & hasil ditutup, lalu form rekomendasi
      // yang membuka Daftar Riwayat. Jadi ✕ di Daftar Riwayat kembali ke
      // tab Rekomendasi, bukan ke hasil analisis.
      _leave(HistoryDetailPage.allHistory);
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    if (!mounted) return;
    if (_leaving) return;
    setState(() => _error = null);
    try {
      final item = await AppServices.history.detail(widget.historyId);
      if (mounted && !_leaving) setState(() => _item = item);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (_leaving) return;
      if (_handleGone(error)) return;
      if (error.isUnauthorized) showApiError(context, error);
      setState(() => _error = error);
    }
  }

  /// 404: sudah dihapus (mis. dari perangkat lain) → beri tahu & kembali ke daftar.
  bool _handleGone(ApiException error) {
    if (!error.isNotFound) return false;
    _leave(HistoryDetailPage.gone);
    return true;
  }

  Future<void> _rename() async {
    final item = _item;
    if (item == null) return;
    final newName = await showRenameDialog(
      context,
      initialValue: item.landName,
    );
    if (newName == null || newName == item.landName || !mounted) return;
    if (_leaving) return;

    setState(() => _busy = true);
    try {
      final savedName = await AppServices.history.rename(item.id, newName);
      if (!mounted) return;
      if (_leaving) return;
      setState(() => _item = item.copyWith(landName: savedName));
      showToast(context, 'Nama lahan diubah.');
    } on ApiException catch (error) {
      if (mounted && !_leaving && !_handleGone(error)) {
        showApiError(context, error);
      }
    } finally {
      if (mounted && !_leaving) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final item = _item;
    if (item == null) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Hapus riwayat?',
      message: 'Riwayat ini akan dihapus permanen:',
      item: item.landName,
      confirmLabel: 'Ya, hapus',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    if (_leaving) return;

    setState(() => _busy = true);
    try {
      await AppServices.history.delete(item.id);
      _leave(HistoryDetailPage.deleted);
    } on ApiException catch (error) {
      if (mounted && !_leaving && !_handleGone(error)) {
        showApiError(context, error);
      }
    } finally {
      if (mounted && !_leaving) setState(() => _busy = false);
    }
  }

  void _openPlant(PlantRecommendation plant) {
    Navigator.of(context)
        .pushNamed(Routes.plantDetail, arguments: plant.plantId);
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    return Scaffold(
      appBar: NanemAppBar(showClose: item == null),
      body: item == null ? _buildPlaceholder() : _buildContent(item),
    );
  }

  Widget _buildPlaceholder() {
    final error = _error;
    if (error == null) return const Center(child: AppSpinner());
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        EmptyState(
          icon: AppIcons.cloud,
          title: 'Gagal memuat riwayat',
          text: error.message,
          actionLabel: 'Coba lagi',
          onAction: _load,
        ),
      ],
    );
  }

  Widget _buildContent(HistoryDetail item) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          DetailHeader(
            backLabel: 'Semua riwayat',
            onBack: _openAllHistory,
            title: item.landName,
            meta: [
              DetailMeta(
                AppIcons.calendar,
                'Disimpan ${formatDateTime(item.createdAt)}',
              ),
            ],
            topPlant: item.plants.isEmpty ? null : item.plants.first,
            actions: Row(
              children: [
                AppButton(
                  label: 'Ubah nama',
                  icon: AppIcons.pencil,
                  variant: AppButtonVariant.outline,
                  size: AppButtonSize.sm,
                  onPressed: _busy ? null : _rename,
                ),
                const SizedBox(width: 8),
                // Di HP tombol hapus cukup ikon (seperti web)
                _DeleteIconButton(onPressed: _busy ? null : _delete),
              ],
            ),
          ),
          const SizedBox(height: 20),
          LandAnalysisCard(
            environment: item.environment,
            latitude: item.latitude,
            longitude: item.longitude,
            landArea: item.landArea,
            mediumLabel: item.plantingMediumLabel,
            periodStart: item.periodStart,
            periodEnd: item.createdAt,
          ),
          const SizedBox(height: 20),
          PlantListSection(plants: item.plants, onPlantTap: _openPlant),
        ],
      ),
    );
  }
}

/// Tombol hapus kotak berisi ikon tempat sampah merah (.detail__btn--danger).
class _DeleteIconButton extends StatelessWidget {
  const _DeleteIconButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: AppButtonSize.sm.height,
      child: OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.zero,
          foregroundColor: AppColors.danger,
          backgroundColor: AppColors.surface,
          side: const BorderSide(color: AppColors.border),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
        ),
        child: const Icon(
          AppIcons.trash,
          size: 18,
          semanticLabel: 'Hapus riwayat',
        ),
      ),
    );
  }
}
