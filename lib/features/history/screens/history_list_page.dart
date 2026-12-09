import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../app/home_shell.dart';
import '../../../core/api/api_error.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../models/history.dart';
import 'history_detail_page.dart';

/// Daftar Riwayat — PIC: Jihan. Sama dengan history_list.html di web.
/// Route: Routes.history (user).
/// Dibuka dari tombol "Riwayat" di AppBar halaman Rekomendasi.
///
/// Sama dengan history.js di web:
/// - cari dengan jeda 300 ms
/// - ubah nama & hapus langsung dari daftar, layar berubah SEKETIKA (optimistic);
///   kalau server gagal, dikembalikan seperti semula + toast error
class HistoryListPage extends StatefulWidget {
  const HistoryListPage({super.key});

  @override
  State<HistoryListPage> createState() => _HistoryListPageState();
}

class _HistoryListPageState extends State<HistoryListPage> {
  final _search = TextEditingController();
  List<HistorySummary>? _items;
  ApiException? _error;
  String _query = '';

  /// Apakah pengguna punya riwayat sama sekali. Dipakai untuk menampilkan
  /// kolom cari, supaya kolom tidak hilang-muncul saat hasil cari kosong.
  bool _hasHistory = false;

  /// Menandai request terbaru, supaya hasil pencarian lama yang telat datang diabaikan.
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _search.clear();
    _query = '';
    _load();
  }

  /// Kunci untuk animasi: berganti hanya saat jenis tampilan berubah
  /// (memuat, error, kosong, tidak ditemukan, daftar), bukan setiap ketikan.
  String get _bodyState {
    final items = _items;
    if (items == null) return _error == null ? 'loading' : 'error';
    if (items.isEmpty) return _query.isEmpty ? 'empty' : 'not-found';
    return 'list';
  }

  void _newRecommendation() => HomeShell.goTo(context, AppTab.recommendation);

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() => _error = null);
    try {
      final items = await AppServices.history.list(query: _query);
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _items = items;
        if (_query.isEmpty) {
          _hasHistory = items.isNotEmpty;
        } else if (items.isNotEmpty) {
          _hasHistory = true;
        }
      });
    } on ApiException catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _error = error);
      if (error.isUnauthorized) showApiError(context, error);
    }
  }

  Future<void> _open(HistorySummary item) async {
    await HistoryDetailPage.open(context, item.id, fromList: true);
    if (mounted) _load(); // nama bisa berubah / riwayat bisa dihapus
  }

  Future<void> _rename(HistorySummary item) async {
    final newName = await showRenameDialog(
      context,
      initialValue: item.landName,
    );
    if (newName == null || newName == item.landName || !mounted) return;

    _replace(item.id, item.copyWith(landName: newName)); // langsung tampil
    try {
      final savedName = await AppServices.history.rename(item.id, newName);
      if (!mounted) return;
      _replace(item.id, item.copyWith(landName: savedName));
      showToast(context, 'Nama lahan diubah.');
    } on ApiException catch (error) {
      if (!mounted) return;
      _replace(item.id, item); // kembalikan
      showApiError(context, error);
    }
  }

  Future<void> _delete(HistorySummary item) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Hapus riwayat?',
      message: 'Riwayat ini akan dihapus permanen:',
      item: item.landName,
      confirmLabel: 'Ya, hapus',
      danger: true,
    );
    final items = _items;
    if (!confirmed || !mounted || items == null) return;

    final index = items.indexWhere((entry) => entry.id == item.id);
    if (index < 0) return;
    setState(() => items.removeAt(index)); // langsung hilang
    try {
      await AppServices.history.delete(item.id);
      if (mounted) showToast(context, 'Riwayat dihapus.');
    } on ApiException catch (error) {
      if (!mounted) return;
      if (!error.isNotFound) {
        setState(
          () =>
              items.insert(index <= items.length ? index : items.length, item),
        ); // kembalikan
      }
      showApiError(context, error);
    }
  }

  void _replace(int id, HistorySummary updated) {
    final items = _items;
    if (items == null) return;
    final index = items.indexWhere((entry) => entry.id == id);
    if (index >= 0) setState(() => items[index] = updated);
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;
    final count = items?.length;
    final hasAny = _hasHistory || _query.isNotEmpty;
    final String? subtitle;
    if (_query.isNotEmpty && count != null) {
      subtitle = '$count lahan cocok dengan "$_query"';
    } else if ((count ?? 0) > 0) {
      subtitle = '$count lahan tersimpan';
    } else {
      subtitle = null;
    }

    return Scaffold(
      appBar: const NanemAppBar(),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _load,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.end,
                    spacing: 16,
                    runSpacing: 12,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'Riwayat Rekomendasi',
                            style: TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.w700,
                              color: AppColors.text,
                            ),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              style: const TextStyle(
                                fontSize: 14.4,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ],
                      ),
                      if (hasAny)
                        AppButton(
                          label: '+ Rekomendasi Baru',
                          size: AppButtonSize.sm,
                          onPressed: _newRecommendation,
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  // Pencarian disembunyikan kalau memang belum punya riwayat
                  if (hasAny) ...[
                    SearchField(
                      controller: _search,
                      hintText: 'Cari nama lahan...',
                      debounce: const Duration(milliseconds: 300),
                      onChanged: (value) {
                        _query = value.trim();
                        _load();
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: KeyedSubtree(
                  key: ValueKey(_bodyState),
                  child: _buildBody(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    final items = _items;

    if (items == null) {
      final error = _error;
      if (error != null) {
        return _scrollable(
          EmptyState(
            icon: AppIcons.cloud,
            title: 'Gagal memuat riwayat',
            text: error.message,
            actionLabel: 'Coba lagi',
            onAction: _load,
          ),
        );
      }
      return const Center(child: AppSpinner());
    }

    if (items.isEmpty) {
      if (_query.isNotEmpty) {
        return _scrollable(
          EmptyState(
            icon: AppIcons.search,
            title: 'Lahan tidak ditemukan',
            text: 'Coba kata kunci lain, atau tampilkan semua riwayat.',
            actionLabel: 'Tampilkan semua',
            onAction: _clearSearch,
          ),
        );
      }
      return _scrollable(
        EmptyState(
          icon: AppIcons.history,
          title: 'Belum ada riwayat',
          text: 'Hasil rekomendasi yang kamu simpan bakal muncul di sini.',
          actionLabel: 'Cari Rekomendasi',
          onAction: _newRecommendation,
        ),
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = items[index];
        return _HistoryRow(
          key: ValueKey(item.id),
          item: item,
          onTap: () => _open(item),
          onRename: () => _rename(item),
          onDelete: () => _delete(item),
        );
      },
    );
  }

  /// RefreshIndicator butuh isi yang bisa di-scroll.
  Widget _scrollable(Widget child) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(16),
    children: [child],
  );
}

/// Satu baris riwayat (.history-row): garis hijau di kiri, tanggal, nama + pensil,
/// tanaman teratas, tombol hapus di kanan.
class _HistoryRow extends StatelessWidget {
  const _HistoryRow({
    super.key,
    required this.item,
    required this.onTap,
    required this.onRename,
    required this.onDelete,
  });

  final HistorySummary item;
  final VoidCallback onTap;
  final VoidCallback onRename;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: radius,
        border: Border.all(color: AppColors.border),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              children: [
                const Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 4,
                  child: ColoredBox(color: AppColors.primary),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 8, 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(child: _content()),
                      const SizedBox(width: 8),
                      _IconAction(
                        icon: AppIcons.trash,
                        tooltip: 'Hapus ${item.landName}',
                        danger: true,
                        onPressed: onDelete,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _content() {
    final topPlant = item.topPlant;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          formatDateTime(item.createdAt).toUpperCase(),
          style: const TextStyle(
            fontSize: 11.8,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            Flexible(
              child: Text(
                item.landName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 18.4,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                  color: AppColors.text,
                ),
              ),
            ),
            const SizedBox(width: 2),
            _IconAction(
              icon: AppIcons.pencil,
              tooltip: 'Ubah nama lahan',
              small: true,
              onPressed: onRename,
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (topPlant == null)
          const Text(
            'Belum ada tanaman yang cocok saat itu.',
            style: TextStyle(
              fontSize: 14,
              fontStyle: FontStyle.italic,
              color: AppColors.muted,
            ),
          )
        else
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 4,
            children: [
              Text.rich(
                TextSpan(
                  text: 'Paling cocok: ',
                  children: [
                    TextSpan(
                      text: topPlant,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.text,
                      ),
                    ),
                  ],
                ),
                style: const TextStyle(
                  fontSize: 14,
                  height: 1.3,
                  color: AppColors.muted,
                ),
              ),
              if (item.topMatchPercentage != null)
                Pill(
                  text:
                      '${formatNumber(item.topMatchPercentage!, decimals: 0)}%',
                  background: AppColors.primarySoft,
                  foreground: AppColors.primary,
                ),
            ],
          ),
      ],
    );
  }
}

/// Tombol ikon kecil (.history-row__icon-btn): abu-abu, hijau/merah saat ditekan.
class _IconAction extends StatelessWidget {
  const _IconAction({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.danger = false,
    this.small = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;
  final bool danger;
  final bool small;

  @override
  Widget build(BuildContext context) {
    final size = small ? 28.0 : 36.0;
    return SizedBox(
      width: size,
      height: size,
      child: IconButton(
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        iconSize: small ? 15 : 20,
        color: AppColors.muted,
        highlightColor: danger ? AppColors.dangerSoft : AppColors.hover,
        style: IconButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(small ? 8 : 10),
          ),
        ),
        onPressed: onPressed,
        icon: Icon(icon),
      ),
    );
  }
}
