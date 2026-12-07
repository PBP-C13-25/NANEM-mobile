import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../core/api/api_error.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../../../core/widgets/app_alert.dart';
import '../../../core/widgets/app_button.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/app_spinner.dart';
import '../../../core/widgets/app_text_field.dart';
import '../../../core/widgets/nanem_app_bar.dart';
import '../../../core/widgets/app_toast.dart';
import '../service/collection_api_service.dart';
import '../widgets/platform_network_image.dart';

/// Form Tambah / Edit Postingan Koleksi — PIC: Zhafira.
/// Route: Routes.collectionForm, arguments: int? postId (null = buat baru).
class CollectionFormPage extends StatefulWidget {
  const CollectionFormPage({super.key, this.postId});

  final int? postId;

  @override
  State<CollectionFormPage> createState() => _CollectionFormPageState();
}

class _CollectionFormPageState extends State<CollectionFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _picker = ImagePicker();

  CollectionApiService get _apiService => AppServices.collection;

  XFile? _selectedFile;
  Uint8List? _selectedImageBytes;
  String? _existingPhotoUrl;
  bool _isLoading = false;
  bool _isInitializing = false;

  bool get isEdit => widget.postId != null;

  @override
  void initState() {
    super.initState();
    if (isEdit) {
      _loadExistingPost();
    }
  }

  Future<void> _loadExistingPost() async {
    setState(() => _isInitializing = true);
    try {
      final post = await _apiService.getCollectionDetail(widget.postId!);
      if (mounted) {
        setState(() {
          _titleController.text = post.title;
          _descController.text = post.description;
          _existingPhotoUrl = post.photoUrl;
        });
      }
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } finally {
      if (mounted) {
        setState(() => _isInitializing = false);
      }
    }
  }

  Future<void> _pickImageFromGallery() async {
    final picked = await _picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1280,
      maxHeight: 1280,
      imageQuality: 80,
    );
    if (picked == null) return;

    final bytes = await picked.readAsBytes();
    const maxBytes = 5 * 1024 * 1024;
    if (bytes.lengthInBytes > maxBytes) {
      if (mounted) {
        showToast(
          context,
          'Ukuran foto maksimal 5MB.',
          type: MessageType.warning,
        );
      }
      return;
    }

    if (mounted) {
      setState(() {
        _selectedFile = picked;
        _selectedImageBytes = bytes;
      });
    }
  }

  int _countWords(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 0;
    return trimmed.split(RegExp(r'\s+')).length;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (!isEdit && _selectedFile == null) {
      showToast(
        context,
        'Wajib melampirkan foto tanaman!',
        type: MessageType.warning,
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      if (isEdit) {
        await _apiService.updateCollection(
          id: widget.postId!,
          title: _titleController.text.trim(),
          description: _descController.text.trim(),
          photo: _selectedFile,
        );
      } else {
        await _apiService.createCollection(
          title: _titleController.text.trim(),
          description: _descController.text.trim(),
          photo: _selectedFile!,
        );
      }
      if (mounted) {
        showToast(
          context,
          isEdit
              ? 'Postingan berhasil diperbarui.'
              : 'Postingan berhasil dibuat.',
        );
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (error) {
      if (mounted) showApiError(context, error);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Widget _buildPhotoPickerZone(bool hasExistingPhoto) {
    if (_selectedImageBytes != null) {
      return Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.box - 1),
            child: Image.memory(_selectedImageBytes!, fit: BoxFit.cover),
          ),
          Positioned(
            top: 10,
            right: 10,
            child: GestureDetector(
              key: const Key('remove_photo_button'),
              onTap: () => setState(() {
                _selectedFile = null;
                _selectedImageBytes = null;
              }),
              child: Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: AppColors.barrier,
                  shape: BoxShape.circle,
                ),
                child: const Icon(AppIcons.x, color: Colors.white, size: 16),
              ),
            ),
          ),
        ],
      );
    }

    if (hasExistingPhoto) {
      return Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.box - 1),
            child: PlatformNetworkImage(
              imageUrl: _existingPhotoUrl!,
              fallback: Container(
                color: AppColors.hover,
                child: const Icon(
                  AppIcons.leaf,
                  size: 36,
                  color: AppColors.muted,
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 10,
            right: 10,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.barrier,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.image_outlined, color: Colors.white, size: 14),
                  SizedBox(width: 6),
                  Text(
                    'Ganti Foto',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(AppIcons.leaf, size: 30, color: AppColors.text),
          SizedBox(height: 12),
          Text(
            'Klik untuk pilih foto dari galeri',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Format JPG, PNG, atau WEBP (Maks. 5MB)',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: AppColors.muted),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasExistingPhoto =
        _existingPhotoUrl != null && _existingPhotoUrl!.isNotEmpty;

    return Scaffold(
      appBar: const NanemAppBar(),
      body: _isInitializing
          ? const Center(child: AppSpinner())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: AppCard(
                title: isEdit
                    ? 'Edit Postingan Tanaman'
                    : 'Buat Postingan Baru',
                text: isEdit ? 'Perbarui informasi koleksi tanamanmu.' : 'Bagikan koleksi atau cerita tanaman hias favoritmu ke komunitas.',
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 1. Judul Tanaman
                      AppTextField(
                        label: 'Judul Tanaman',
                        controller: _titleController,
                        hint: 'Contoh: Monstera Deliciosa Kesayangan',
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Judul tanaman wajib diisi.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // 2. Foto Tanaman (Langsung Galeri)
                      const Text(
                        'Foto Tanaman',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        key: const Key('photo_picker_zone'),
                        behavior: HitTestBehavior.opaque,
                        onTap: _pickImageFromGallery,
                        child: CustomPaint(
                          painter: _DashedBorderPainter(
                            color: AppColors.border,
                            radius: AppRadius.box,
                          ),
                          child: Container(
                            height: 190,
                            decoration: BoxDecoration(
                              color: AppColors.inputFill.withValues(
                                alpha: 0.55,
                              ),
                              borderRadius: BorderRadius.circular(
                                AppRadius.box,
                              ),
                            ),
                            child: _buildPhotoPickerZone(hasExistingPhoto),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // 3. Deskripsi
                      AppTextField(
                        label: 'Deskripsi',
                        controller: _descController,
                        maxLines: 4,
                        hint: 'Ceritakan tentang tanaman ini... (maksimal 10 kata)',
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Deskripsi wajib diisi.';
                          }
                          if (_countWords(value) > 10) {
                            return 'Deskripsi maksimal 10 kata.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 22),

                      // 4. Tombol Aksi
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          AppButton(
                            label: 'Batal',
                            variant: AppButtonVariant.outline,
                            onPressed: _isLoading
                                ? null
                                : () => Navigator.of(context).pop(),
                          ),
                          AppButton(
                            label: isEdit
                                ? 'Simpan Perubahan'
                                : 'Simpan Postingan',
                            loading: _isLoading,
                            onPressed: _submit,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const dashWidth = 6.0;
    const dashSpace = 4.0;
    for (final metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.radius != radius;
  }
}
