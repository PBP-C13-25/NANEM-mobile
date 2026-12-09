import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../app/routes.dart';
import '../../../core/api/api_error.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/auth/auth_state.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../models/guide.dart';
import '../service/guide_service.dart';

/// Bagian Panduan Budidaya di halaman Detail Tanaman — PIC: Nicholas.
/// Dipakai di PlantDetailPage sebagai `GuideSection(plantId: plantId)`.
class GuideSection extends StatefulWidget {
  const GuideSection({super.key, required this.plantId, this.service});

  final int plantId;
  final GuideService? service;

  @override
  State<GuideSection> createState() => _GuideSectionState();
}

class _GuideSectionState extends State<GuideSection> {
  GuideResult? _result;
  ApiException? _error;
  bool _loading = true;

  GuideService get _service => widget.service ?? AppServices.guide;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!_loading) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final result = await _service.fetch(widget.plantId);
      if (!mounted) return;
      setState(() => _result = result);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
      if (error.isUnauthorized) showApiError(context, error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openForm() async {
    await Navigator.of(context)
        .pushNamed(Routes.adminGuideForm, arguments: widget.plantId);
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final error = _error;

    return AppCard(
      title: 'Panduan Budidaya',
      actions: [
        if (result != null && error == null && AuthState.instance.isStaff)
          AppButton(
            label: result.guide == null ? 'Tambah panduan' : 'Edit panduan',
            icon: result.guide == null
                ? AppIcons.clipboardList
                : AppIcons.pencil,
            size: AppButtonSize.sm,
            variant: AppButtonVariant.outline,
            onPressed: _openForm,
          ),
      ],
      child: _buildContent(result, error),
    );
  }

  Widget _buildContent(GuideResult? result, ApiException? error) {
    if (error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppAlert(message: error.message, type: MessageType.error),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: AppButton(
              label: 'Coba lagi',
              size: AppButtonSize.sm,
              variant: AppButtonVariant.outline,
              onPressed: _load,
            ),
          ),
        ],
      );
    }
    if (result == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Center(child: AppSpinner(size: 28)),
      );
    }
    final guide = result.guide;
    if (guide == null) {
      return Text(
        'Panduan belum tersedia untuk ${result.plantName}.',
        style: const TextStyle(
          fontSize: 15,
          color: AppColors.muted,
          height: 1.45,
        ),
      );
    }
    return _GuideBody(guide: guide);
  }
}

class _GuideBody extends StatelessWidget {
  const _GuideBody({required this.guide});

  final CultivationGuide guide;

  @override
  Widget build(BuildContext context) {
    final updatedAt = guide.updatedAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Cara menanam',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < guide.steps.length; i++)
          _StepRow(number: i + 1, text: guide.steps[i]),
        const SizedBox(height: 6),
        _InfoRow(
          icon: AppIcons.droplets,
          title: 'Penyiraman',
          label: guide.wateringLabel,
          note: guide.wateringNote,
        ),
        _InfoRow(
          icon: AppIcons.leaf,
          title: 'Pemupukan',
          label: guide.fertilizingLabel,
          note: guide.fertilizingNote,
        ),
        _InfoRow(
          icon: AppIcons.calendar,
          title: 'Waktu panen',
          label: guide.harvestLabel,
          note: guide.harvestNote,
        ),
        if (updatedAt != null) ...[
          const SizedBox(height: 4),
          Text(
            'Diperbarui ${formatDate(updatedAt)}',
            style: const TextStyle(fontSize: 13, color: AppColors.muted),
          ),
        ],
      ],
    );
  }
}

class _StepRow extends StatelessWidget {
  const _StepRow({required this.number, required this.text});

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(
                text,
                style: const TextStyle(
                  fontSize: 15,
                  height: 1.45,
                  color: AppColors.text,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.label,
    required this.note,
  });

  final IconData icon;
  final String title;
  final String label;
  final String note;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: AppColors.hover,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Icon(icon, size: 20, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.text,
                  ),
                ),
                const SizedBox(height: 6),
                if (label.isNotEmpty) Pill(text: label),
                if (note.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    note,
                    style: const TextStyle(
                      fontSize: 14.4,
                      height: 1.45,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
