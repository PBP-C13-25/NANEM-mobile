import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../app/routes.dart';
import '../../../core/api/api_error.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../models/guide.dart';

/// Kelola Panduan — PIC: Nicholas.
/// Route: Routes.adminGuides, arguments: int? plantId (opsional, dari Kelola Tanaman) (admin).
/// Dibuka dari menu admin di Profil Saya. Kalau plantId ada (dari Kelola
/// Tanaman), form panduan tanaman itu langsung dibuka, lalu kembali ke
/// Kelola Tanaman setelah form ditutup.
class ManageGuidesPage extends StatefulWidget {
  const ManageGuidesPage({super.key, this.plantId});

  final int? plantId;

  @override
  State<ManageGuidesPage> createState() => _ManageGuidesPageState();
}

class _ManageGuidesPageState extends State<ManageGuidesPage> {
  GuideListResult? _data;
  ApiException? _error;
  String _query = '';
  GuideFilter _filter = GuideFilter.all;
  bool _loading = false;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final plantId = widget.plantId;
      if (plantId != null) {
        _openFormThenClose(plantId);
      } else {
        _load();
      }
    });
  }

  /// Dibuka dari Kelola Tanaman untuk satu tanaman: langsung ke form,
  /// lalu kembali ke Kelola Tanaman (bukan ke daftar semua panduan).
  Future<void> _openFormThenClose(int plantId) async {
    await Navigator.of(context)
        .pushNamed(Routes.adminGuideForm, arguments: plantId);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _load() async {
    final requestId = ++_requestId;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await AppServices.guide.list(query: _query, filter: _filter);
      if (!mounted || requestId != _requestId) return;
      setState(() => _data = data);
    } on ApiException catch (error) {
      if (!mounted || requestId != _requestId) return;
      setState(() => _error = error);
      if (error.isUnauthorized) showApiError(context, error);
    } finally {
      if (mounted && requestId == _requestId) setState(() => _loading = false);
    }
  }

  Future<void> _openForm(int plantId) async {
    await Navigator.of(context)
        .pushNamed(Routes.adminGuideForm, arguments: plantId);
    if (mounted) _load();
  }

  Future<void> _delete(GuideListItem item) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Hapus panduan?',
      message: 'Panduan budidaya untuk tanaman ini akan dihapus permanen:',
      item: item.name,
      confirmLabel: 'Ya, hapus',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    try {
      await AppServices.guide.delete(item.id);
      if (mounted) showToast(context, 'Panduan dihapus.');
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    }
    if (mounted) _load();
  }

  void _changeFilter(GuideFilter filter) {
    if (filter == _filter) return;
    setState(() => _filter = filter);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final summary = _data?.summary;

    return Scaffold(
      appBar: const NanemAppBar(),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Kelola Panduan',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                if (summary != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    '${summary.withGuide} dari ${summary.total} tanaman '
                    'sudah punya panduan',
                    style: const TextStyle(
                      fontSize: 14.4,
                      color: AppColors.muted,
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                SearchField(
                  hintText: 'Cari nama tanaman...',
                  debounce: const Duration(milliseconds: 400),
                  onChanged: (value) {
                    _query = value.trim();
                    _load();
                  },
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final filter in GuideFilter.values)
                      AppButton(
                        label: filter.label,
                        size: AppButtonSize.sm,
                        variant: filter == _filter
                            ? AppButtonVariant.primary
                            : AppButtonVariant.outline,
                        onPressed: () => _changeFilter(filter),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          SizedBox(
            height: 2,
            child: _loading && _data != null
                ? const LinearProgressIndicator()
                : null,
          ),
          Expanded(
            child: RefreshIndicator(
              color: AppColors.primary,
              onRefresh: _load,
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    final data = _data;

    if (data == null) {
      final error = _error;
      if (error != null) {
        return _scrollable(
          EmptyState(
            icon: AppIcons.cloud,
            title: 'Gagal memuat daftar panduan',
            text: error.message,
            actionLabel: 'Coba lagi',
            onAction: _load,
          ),
        );
      }
      return const Center(child: AppSpinner());
    }

    if (data.plants.isEmpty) {
      return _scrollable(
        const EmptyState(
          icon: AppIcons.search,
          title: 'Tanaman tidak ditemukan',
          text: 'Coba kata kunci atau filter lain.',
        ),
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      itemCount: data.plants.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final item = data.plants[index];
        return _GuideRow(
          key: ValueKey(item.id),
          item: item,
          onTap: () => _openForm(item.id),
          onDelete: () => _delete(item),
        );
      },
    );
  }

  Widget _scrollable(Widget child) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(16),
    children: [child],
  );
}

class _GuideRow extends StatelessWidget {
  const _GuideRow({
    super.key,
    required this.item,
    required this.onTap,
    required this.onDelete,
  });

  final GuideListItem item;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final updatedAt = item.guideUpdatedAt;

    return AppCard(
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                if (item.scientificName.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      item.scientificName,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontStyle: FontStyle.italic,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    if (item.categoryLabel.isNotEmpty)
                      Pill(text: item.categoryLabel),
                    if (item.hasGuide)
                      const Pill(
                        text: 'Sudah ada',
                        background: AppColors.primarySoft,
                        foreground: AppColors.primary,
                      )
                    else
                      const Pill(
                        text: 'Belum ada',
                        background: AppColors.messageWarning,
                        foreground: AppColors.toastWarningText,
                      ),
                  ],
                ),
                if (updatedAt != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Diperbarui ${formatDate(updatedAt)}',
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (item.hasGuide)
            IconButton(
              tooltip: 'Hapus panduan',
              icon: const Icon(
                AppIcons.trash,
                size: 20,
                color: AppColors.danger,
              ),
              onPressed: onDelete,
            ),
          const Icon(AppIcons.chevronRight, color: AppColors.muted),
        ],
      ),
    );
  }
}
