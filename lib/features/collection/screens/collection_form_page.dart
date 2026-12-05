import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/app_services.dart';
import '../../../core/api/api_error.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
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
    const maxBytes = 5 * 1024 * 1024; // Maks. 5MB sesuai ketentuan form
    if (bytes.lengthInBytes > maxBytes) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.toastWarning,
            content: Text(
              'Ukuran foto maksimal 5MB.',
              style: TextStyle(color: AppColors.toastWarningText),
            ),
          ),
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
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.toastWarning,
          content: Text(
            'Wajib melampirkan foto tanaman!',
            style: TextStyle(color: AppColors.toastWarningText),
          ),
        ),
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
      if (mounted) Navigator.of(context).pop(true);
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

  Widget _buildFieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: AppColors.text,
        ),
      ),
    );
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

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(AppIcons.leaf, size: 30, color: AppColors.text),
          const SizedBox(height: 12),
          const Text(
            'Klik untuk pilih foto dari galeri',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: AppColors.text,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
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
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(AppIcons.arrowLeft, color: AppColors.primary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(isEdit ? 'Edit Postingan' : 'Buat Postingan'),
      ),
      body: _isInitializing
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.border),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header Form seperti Web
                      Text(
                        isEdit
                            ? 'Edit Postingan Tanaman'
                            : 'Buat Postingan Baru',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isEdit ? 'Perbarui informasi koleksi tanamanmu.' : 'Bagikan koleksi atau cerita tanaman hias favoritmu ke komunitas.',
                        style: const TextStyle(
                          fontSize: 13.5,
                          color: AppColors.muted,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // 1. Judul Tanaman
                      _buildFieldLabel('Judul Tanaman'),
                      TextFormField(
                        controller: _titleController,
                        decoration: InputDecoration(
                          hintText: 'Contoh: Monstera Deliciosa Kesayangan',
                          hintStyle: const TextStyle(color: AppColors.muted),
                          filled: true,
                          fillColor: AppColors.inputFill,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 14,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.box),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.box),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.box),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Judul tanaman wajib diisi.';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),

                      // 2. Foto Tanaman (Langsung Galeri)
                      _buildFieldLabel('Foto Tanaman'),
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
                      _buildFieldLabel('Deskripsi'),
                      TextFormField(
                        controller: _descController,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: 'Ceritakan tentang tanaman ini... (maksimal 10 kata)',
                          hintStyle: const TextStyle(color: AppColors.muted),
                          filled: true,
                          fillColor: AppColors.inputFill,
                          contentPadding: const EdgeInsets.all(14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.box),
                            borderSide: BorderSide.none,
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.box),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(AppRadius.box),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.5,
                            ),
                          ),
                        ),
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

                      // 4. Tombol Aksi (Rata kiri seperti Web)
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          OutlinedButton(
                            onPressed: _isLoading
                                ? null
                                : () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.text,
                              side: const BorderSide(color: AppColors.border),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                              ),
                            ),
                            child: const Text(
                              'Batal',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          ElevatedButton(
                            onPressed: _isLoading ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.md,
                                ),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    isEdit
                                        ? 'Simpan Perubahan'
                                        : 'Simpan Postingan',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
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

/// Painter garis putus-putus (dashed border) untuk area upload foto seperti di web.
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
