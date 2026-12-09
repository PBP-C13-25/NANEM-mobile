import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../core/api/api_error.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/widgets/widgets.dart';
import '../models/guide.dart';

/// Form Panduan — PIC: Nicholas.
/// Route: Routes.adminGuideForm, arguments: int plantId (admin).
class GuideFormPage extends StatefulWidget {
  const GuideFormPage({super.key, required this.plantId});

  final int plantId;

  @override
  State<GuideFormPage> createState() => _GuideFormPageState();
}

class _GuideFormPageState extends State<GuideFormPage> {
  static const List<String> _fields = [
    'planting_steps',
    'watering_frequency',
    'watering_note',
    'fertilizing_frequency',
    'fertilizing_note',
    'is_harvestable',
    'harvest_days_min',
    'harvest_days_max',
    'harvest_note',
  ];

  final _formKey = GlobalKey<FormState>();
  final _steps = TextEditingController();
  final _wateringNote = TextEditingController();
  final _fertilizingNote = TextEditingController();
  final _daysMin = TextEditingController();
  final _daysMax = TextEditingController();
  final _harvestNote = TextEditingController();

  GuideResult? _result;
  ApiException? _loadError;
  ApiException? _saveError;
  String _watering = 'when_dry';
  String _fertilizing = 'as_needed';
  bool _harvestable = true;
  bool _saving = false;
  bool _deleting = false;

  bool get _exists => _result?.guide != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  @override
  void dispose() {
    _steps.dispose();
    _wateringNote.dispose();
    _fertilizingNote.dispose();
    _daysMin.dispose();
    _daysMax.dispose();
    _harvestNote.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final result = await AppServices.guide.fetch(widget.plantId);
      if (!mounted) return;
      _fill(result.guide);
      setState(() => _result = result);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _loadError = error);
      if (error.isUnauthorized) showApiError(context, error);
    }
  }

  void _fill(CultivationGuide? guide) {
    if (guide == null) return;
    _steps.text = guide.steps.join('\n');
    _wateringNote.text = guide.wateringNote;
    _fertilizingNote.text = guide.fertilizingNote;
    _harvestNote.text = guide.harvestNote;
    _daysMin.text = guide.harvestDaysMin?.toString() ?? '';
    _daysMax.text = guide.harvestDaysMax?.toString() ?? '';
    _harvestable = guide.isHarvestable;
    if (wateringChoices.containsKey(guide.wateringFrequency)) {
      _watering = guide.wateringFrequency;
    }
    if (fertilizingChoices.containsKey(guide.fertilizingFrequency)) {
      _fertilizing = guide.fertilizingFrequency;
    }
  }

  List<String> _stepLines() => _steps.text
      .split('\n')
      .map((line) => line.trim())
      .where((line) => line.isNotEmpty)
      .toList();

  GuideDraft _draft() => GuideDraft(
    steps: _stepLines(),
    wateringFrequency: _watering,
    wateringNote: _wateringNote.text.trim(),
    fertilizingFrequency: _fertilizing,
    fertilizingNote: _fertilizingNote.text.trim(),
    isHarvestable: _harvestable,
    harvestDaysMin: _harvestable ? int.tryParse(_daysMin.text.trim()) : null,
    harvestDaysMax: _harvestable ? int.tryParse(_daysMax.text.trim()) : null,
    harvestNote: _harvestable ? _harvestNote.text.trim() : '',
  );

  String? _validateSteps(String? value) =>
      _stepLines().isEmpty ? 'Isi minimal satu langkah menanam.' : null;

  String? _validateDays(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final number = int.tryParse(text);
    if (number == null || number < 1) return 'Isi angka bulat minimal 1.';
    if (number > 32767) return 'Angka terlalu besar.';
    return null;
  }

  String? _validateDaysMin(String? value) {
    if (!_harvestable) return null;
    final basic = _validateDays(value);
    if (basic != null) return basic;
    final empty =
        _daysMin.text.trim().isEmpty &&
        _daysMax.text.trim().isEmpty &&
        _harvestNote.text.trim().isEmpty;
    return empty ? 'Isi perkiraan hari panen atau tulis catatan panen.' : null;
  }

  String? _validateDaysMax(String? value) {
    if (!_harvestable) return null;
    final basic = _validateDays(value);
    if (basic != null) return basic;
    final min = int.tryParse(_daysMin.text.trim());
    final max = int.tryParse(value?.trim() ?? '');
    if (min != null && max != null && min > max) {
      return 'Hari panen paling lambat tidak boleh lebih kecil '
          'dari yang paling cepat.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_saving) return;
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final wasExisting = _exists;
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      if (wasExisting) {
        await AppServices.guide.update(widget.plantId, _draft());
      } else {
        await AppServices.guide.create(widget.plantId, _draft());
      }
      if (!mounted) return;
      showToast(
        context,
        wasExisting ? 'Panduan diperbarui.' : 'Panduan ditambahkan.',
      );
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      setState(() => _saveError = error);
      if (error.isUnauthorized) showApiError(context, error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _delete() async {
    if (_saving) return;
    final confirmed = await showConfirmDialog(
      context,
      title: 'Hapus panduan?',
      message: 'Panduan budidaya untuk tanaman ini akan dihapus permanen:',
      item: _result?.plantName,
      confirmLabel: 'Ya, hapus',
      danger: true,
    );
    if (!confirmed || !mounted) return;
    setState(() {
      _saving = true;
      _deleting = true;
      _saveError = null;
    });
    try {
      await AppServices.guide.delete(widget.plantId);
      if (!mounted) return;
      showToast(context, 'Panduan dihapus.');
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      showApiError(context, error);
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _deleting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const NanemAppBar(),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    final loadError = _loadError;
    if (loadError != null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          EmptyState(
            icon: AppIcons.cloud,
            title: loadError.isNotFound
                ? 'Tanaman tidak ditemukan'
                : 'Gagal memuat panduan',
            text: loadError.message,
            actionLabel: loadError.isNotFound ? null : 'Coba lagi',
            onAction: loadError.isNotFound ? null : _load,
          ),
        ],
      );
    }

    final result = _result;
    if (result == null) return const Center(child: AppSpinner());

    final saveError = _saveError;
    final generalMessage = saveError?.formError(_fields);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
      children: [
        Text(
          _exists ? 'Edit Panduan' : 'Tambah Panduan',
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          result.plantName,
          style: const TextStyle(fontSize: 15, color: AppColors.muted),
        ),
        const SizedBox(height: 20),
        AppCard(
          actions: [
            if (_exists)
              AppButton(
                label: 'Hapus',
                icon: AppIcons.trash,
                variant: AppButtonVariant.danger,
                loading: _deleting,
                onPressed: _saving ? null : _delete,
              ),
            AppButton(
              label: 'Simpan',
              loading: _saving && !_deleting,
              onPressed: _submit,
            ),
          ],
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (generalMessage != null) ...[
                  AppAlert(message: generalMessage, type: MessageType.error),
                  const SizedBox(height: 16),
                ],
                AppTextField(
                  label: 'Cara menanam',
                  controller: _steps,
                  maxLines: 6,
                  enabled: !_saving,
                  hint: 'Rendam benih selama 6 jam\nTebar benih di media tanam',
                  helperText: 'Tulis satu langkah per baris.',
                  errorText: saveError?.fieldError('planting_steps'),
                  validator: _validateSteps,
                ),
                const SizedBox(height: 14),
                _ChoiceDropdown(
                  label: 'Frekuensi penyiraman',
                  value: _watering,
                  choices: wateringChoices,
                  errorText: saveError?.fieldError('watering_frequency'),
                  onChanged: (value) => setState(() => _watering = value),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Catatan penyiraman (opsional)',
                  controller: _wateringNote,
                  maxLines: 2,
                  enabled: !_saving,
                  errorText: saveError?.fieldError('watering_note'),
                ),
                const SizedBox(height: 14),
                _ChoiceDropdown(
                  label: 'Frekuensi pemupukan',
                  value: _fertilizing,
                  choices: fertilizingChoices,
                  errorText: saveError?.fieldError('fertilizing_frequency'),
                  onChanged: (value) => setState(() => _fertilizing = value),
                ),
                const SizedBox(height: 14),
                AppTextField(
                  label: 'Jenis dan catatan pupuk (opsional)',
                  controller: _fertilizingNote,
                  maxLines: 2,
                  enabled: !_saving,
                  errorText: saveError?.fieldError('fertilizing_note'),
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Tanaman ini dipanen',
                    style: TextStyle(fontSize: 15, color: AppColors.text),
                  ),
                  value: _harvestable,
                  onChanged: _saving
                      ? null
                      : (value) => setState(() => _harvestable = value),
                ),
                if (_harvestable) ...[
                  const SizedBox(height: 6),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: AppTextField(
                          label: 'Panen paling cepat',
                          controller: _daysMin,
                          enabled: !_saving,
                          suffixText: 'hari',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          errorText: saveError?.fieldError('harvest_days_min'),
                          validator: _validateDaysMin,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: AppTextField(
                          label: 'Panen paling lambat',
                          controller: _daysMax,
                          enabled: !_saving,
                          suffixText: 'hari',
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          errorText: saveError?.fieldError('harvest_days_max'),
                          validator: _validateDaysMax,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  AppTextField(
                    label: 'Catatan panen (opsional)',
                    controller: _harvestNote,
                    maxLines: 2,
                    enabled: !_saving,
                    errorText: saveError?.fieldError('harvest_note'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ChoiceDropdown extends StatelessWidget {
  const _ChoiceDropdown({
    required this.label,
    required this.value,
    required this.choices,
    required this.onChanged,
    this.errorText,
  });

  final String label;
  final String value;
  final Map<String, String> choices;
  final ValueChanged<String> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          decoration: InputDecoration(errorText: errorText),
          items: [
            for (final entry in choices.entries)
              DropdownMenuItem(value: entry.key, child: Text(entry.value)),
          ],
          onChanged: (code) {
            if (code != null) onChanged(code);
          },
        ),
      ],
    );
  }
}
