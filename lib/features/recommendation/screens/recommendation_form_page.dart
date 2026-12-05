import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:geolocator/geolocator.dart';

import '../../../app/app_services.dart';
import '../../../app/routes.dart';
import '../../../core/api/api_error.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/widgets.dart';
import '../models/recommendation.dart';
import 'recommendation_result_page.dart';

/// Form Rekomendasi (tab Rekomendasi) — PIC: Jihan. Sama dengan index.html di web.
/// Guest boleh membuka.
///
/// Isian tetap tersimpan selama aplikasi terbuka (halaman tab tidak dibuang),
/// jadi "Ubah data lahan" di halaman hasil cukup kembali ke sini.
class RecommendationFormPage extends StatefulWidget {
  const RecommendationFormPage({super.key});

  @override
  State<RecommendationFormPage> createState() => _RecommendationFormPageState();
}

class _RecommendationFormPageState extends State<RecommendationFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _landName = TextEditingController();
  final _latitude = TextEditingController();
  final _longitude = TextEditingController();
  final _landArea = TextEditingController();
  String _medium = PlantingMedium.options.first.code;

  bool _submitting = false;
  bool _locating = false;
  ({String text, bool ok})? _locationStatus;
  ApiException? _error;

  static const _fields = [
    'latitude',
    'longitude',
    'land_name',
    'land_area',
    'planting_medium',
  ];

  @override
  void dispose() {
    _landName.dispose();
    _latitude.dispose();
    _longitude.dispose();
    _landArea.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // GPS (sama dengan recommendation-form.js di web)
  // ---------------------------------------------------------------------------

  Future<void> _useMyLocation() async {
    setState(() {
      _locating = true;
      _locationStatus = null;
    });

    String? errorText;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        errorText =
            'Lokasi tidak bisa ditemukan. Pastikan GPS/lokasi HP menyala.';
      } else {
        var permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.denied ||
            permission == LocationPermission.deniedForever) {
          errorText =
              'Izin lokasi ditolak. Aktifkan izin lokasi di pengaturan HP, '
              'atau isi koordinat manual.';
        } else {
          final position = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high, // pakai GPS kalau ada
              timeLimit: Duration(seconds: 10), // maksimal 10 detik
            ),
          );
          if (!mounted) return;
          // 6 angka di belakang koma ≈ ketelitian 10 cm, sudah lebih dari cukup
          _latitude.text = position.latitude.toStringAsFixed(6);
          _longitude.text = position.longitude.toStringAsFixed(6);
          setState(
            () => _locationStatus = (
              text: 'Lokasi terisi (akurasi ± ${position.accuracy.round()} m).',
              ok: true,
            ),
          );
        }
      }
    } on TimeoutException {
      errorText = 'Terlalu lama mencari lokasi. Coba lagi.';
    } catch (_) {
      errorText = 'Gagal mengambil lokasi.';
    } finally {
      if (mounted) {
        setState(() {
          _locating = false;
          if (errorText != null) _locationStatus = (text: errorText, ok: false);
        });
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Kirim
  // ---------------------------------------------------------------------------

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final input = RecommendationInput(
      landName: _landName.text.trim(),
      latitude: parseDecimal(_latitude.text)!,
      longitude: parseDecimal(_longitude.text)!,
      landArea: parseDecimal(_landArea.text)!,
      plantingMedium: _medium,
    );

    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final response = await runWithLoading(
        context,
        () => AppServices.recommendation.generate(input),
        title: 'Mencari tanaman yang cocok…',
        text: 'Mengambil data cuaca dari Open-Meteo. Biasanya cuma beberapa detik.',
      );
      if (!mounted) return;
      final action = await Navigator.of(context)
          .pushNamed(Routes.recommendationResult, arguments: response);
      // "Cari lagi" di halaman hasil → form dikosongkan
      if (!mounted) return;
      if (action == RecommendationResultPage.resetResult) {
        _reset();
      } else if (action == RecommendationResultPage.openHistory) {
        _reset();
        unawaited(Navigator.of(context).pushNamed(Routes.history));
      }
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.fieldErrors.isNotEmpty) {
        setState(() => _error = error); // tampil di bawah kolom masing-masing
      } else {
        showApiError(context, error); // 429, 503, koneksi, dll.
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _reset() {
    _formKey.currentState?.reset();
    setState(() {
      _landName.clear();
      _latitude.clear();
      _longitude.clear();
      _landArea.clear();
      _medium = PlantingMedium.options.first.code;
      _locationStatus = null;
      _error = null;
    });
  }

  // --- Validasi ringan di HP; pesan dari server tetap yang utama ---

  static String? _required(String? value, String label) =>
      (value == null || value.trim().isEmpty) ? '$label wajib diisi.' : null;

  static String? Function(String?) _range(
    String label,
    double min,
    double max,
  ) => (value) {
    final empty = _required(value, label);
    if (empty != null) return empty;
    final number = parseDecimal(value);
    if (number == null) return '$label harus berupa angka.';
    if (number < min || number > max) {
      return '$label harus di antara ${formatNumber(min)} dan ${formatNumber(max)}.';
    }
    return null;
  };

  static String? _validateArea(String? value) {
    final empty = _required(value, 'Luas lahan');
    if (empty != null) return empty;
    final number = parseDecimal(value);
    if (number == null) return 'Luas lahan harus berupa angka.';
    if (number <= 0) return 'Luas lahan harus lebih dari 0.';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;

    return Scaffold(
      appBar: NanemAppBar(
        actions: [
          AppBarAction(
            icon: AppIcons.history,
            label: 'Riwayat',
            onPressed: () => Navigator.of(context).pushNamed(Routes.history),
          ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            children: [
              AppCard(
                title: 'Rekomendasi Tanaman',
                text: 'Tentukan lokasi lahanmu, kami cocokkan dengan kondisi cuaca terkini.',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (error?.formError(_fields) case final message?) ...[
                      AppAlert(message: message, type: MessageType.error),
                      const SizedBox(height: 16),
                    ],
                    _LocationSection(
                      latitude: _latitude,
                      longitude: _longitude,
                      locating: _locating,
                      status: _locationStatus,
                      latitudeError: error?.fieldError('latitude'),
                      longitudeError: error?.fieldError('longitude'),
                      latitudeValidator: _range('Latitude', -90, 90),
                      longitudeValidator: _range('Longitude', -180, 180),
                      onUseMyLocation: _useMyLocation,
                    ),
                    const SizedBox(height: 18),
                    AppTextField(
                      label: 'Nama lahan',
                      controller: _landName,
                      hint: 'Contoh: Kebun belakang',
                      maxLength: 100,
                      textInputAction: TextInputAction.next,
                      errorText: error?.fieldError('land_name'),
                      validator: (value) => _required(value, 'Nama lahan'),
                    ),
                    const SizedBox(height: 6),
                    AppTextField(
                      label: 'Luas lahan (m²)',
                      controller: _landArea,
                      hint: 'Contoh: 20',
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      errorText: error?.fieldError('land_area'),
                      validator: _validateArea,
                    ),
                    const SizedBox(height: 14),
                    _MediumDropdown(
                      value: _medium,
                      errorText: error?.fieldError('planting_medium'),
                      onChanged: (code) => setState(() => _medium = code),
                    ),
                    const SizedBox(height: 22),
                    AppButton(
                      label: 'Cari Rekomendasi',
                      block: true,
                      onPressed: _submitting ? null : _submit,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bagian lokasi (.location): tombol GPS, status, lalu latitude & longitude.
class _LocationSection extends StatelessWidget {
  const _LocationSection({
    required this.latitude,
    required this.longitude,
    required this.locating,
    required this.status,
    required this.latitudeValidator,
    required this.longitudeValidator,
    required this.onUseMyLocation,
    this.latitudeError,
    this.longitudeError,
  });

  final TextEditingController latitude;
  final TextEditingController longitude;
  final bool locating;
  final ({String text, bool ok})? status;
  final FormFieldValidator<String> latitudeValidator;
  final FormFieldValidator<String> longitudeValidator;
  final VoidCallback onUseMyLocation;
  final String? latitudeError;
  final String? longitudeError;

  static const _coordinateKeyboard = TextInputType.numberWithOptions(
    signed: true,
    decimal: true,
  );

  @override
  Widget build(BuildContext context) {
    final current = status;

    final latitudeField = AppTextField(
      label: 'Lintang (latitude)',
      controller: latitude,
      hint: '-6.3628',
      keyboardType: _coordinateKeyboard,
      textInputAction: TextInputAction.next,
      errorText: latitudeError,
      validator: latitudeValidator,
    );
    final longitudeField = AppTextField(
      label: 'Bujur (longitude)',
      controller: longitude,
      hint: '106.8269',
      keyboardType: _coordinateKeyboard,
      textInputAction: TextInputAction.next,
      errorText: longitudeError,
      validator: longitudeValidator,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Lokasi lahan',
          style: TextStyle(
            fontSize: 15.2,
            fontWeight: FontWeight.w600,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 10),
        // Tombol "Pakai lokasi saya sekarang" (.location__gps): pil bergaris hijau
        OutlinedButton.icon(
          onPressed: locating ? null : onUseMyLocation,
          icon: locating
              ? const AppSpinner(size: 16)
              : const Icon(AppIcons.mapPin, size: 16),
          label: Text(
            locating ? 'Mencari lokasi…' : 'Pakai lokasi saya sekarang',
          ),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(0, 40),
            padding: const EdgeInsets.symmetric(horizontal: 16),
            foregroundColor: AppColors.primary,
            side: const BorderSide(color: AppColors.primary),
            shape: const StadiumBorder(),
            textStyle: const TextStyle(
              fontSize: 14.4,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        if (current != null) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: current.ok
                  ? const Color(0xFFEAF4E6)
                  : AppColors.messageError,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            child: Text(
              current.text,
              style: TextStyle(
                fontSize: 13.8,
                height: 1.45,
                color: current.ok ? AppColors.toastSuccess : AppColors.danger,
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        const Text(
          'Atau isi koordinat langsung:',
          style: TextStyle(
            fontSize: 14.4,
            height: 1.45,
            color: AppColors.muted,
          ),
        ),
        const SizedBox(height: 10),
        // Berdampingan; layar sangat kecil (< 380) bertumpuk
        LayoutBuilder(
          builder: (context, constraints) => constraints.maxWidth < 300
              ? Column(
                  children: [
                    latitudeField,
                    const SizedBox(height: 12),
                    longitudeField,
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: latitudeField),
                    const SizedBox(width: 12),
                    Expanded(child: longitudeField),
                  ],
                ),
        ),
      ],
    );
  }
}

/// Pilihan media tanam: kirim kode, tampilkan label.
class _MediumDropdown extends StatelessWidget {
  const _MediumDropdown({
    required this.value,
    required this.onChanged,
    this.errorText,
  });

  final String value;
  final ValueChanged<String> onChanged;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Media tanam',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.text,
          ),
        ),
        const SizedBox(height: 6),
        DropdownButtonFormField<String>(
          initialValue: value,
          borderRadius: BorderRadius.circular(AppRadius.lg),
          decoration: InputDecoration(errorText: errorText),
          items: [
            for (final option in PlantingMedium.options)
              DropdownMenuItem(value: option.code, child: Text(option.label)),
          ],
          onChanged: (code) {
            if (code != null) onChanged(code);
          },
        ),
      ],
    );
  }
}
