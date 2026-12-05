import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_icons.dart';
import '../models/plant_collection.dart';
import '../service/collection_api_service.dart';

/// Form Postingan (buat/edit) — PIC: Zhafira.
/// Route: Routes.collectionForm, arguments: int? postId (null = buat) (user, edit: pemilik).
class CollectionFormPage extends StatefulWidget {
  const CollectionFormPage({super.key, this.postId});

  final int? postId;

  @override
  State<CollectionFormPage> createState() => _CollectionFormPageState();
}

class _CollectionFormPageState extends State<CollectionFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _apiService = CollectionApiService();
  final _picker = ImagePicker();

  final _titleController = TextEditingController();
  final _descController = TextEditingController();

  XFile? _selectedFile;
  Uint8List? _selectedImageBytes;

  String? _existingPhotoUrl;
  bool _isLoading = false;
  bool _isFetchingInitial = false;

  final String _token = '';

  bool get isEdit => widget.postId != null;

  @override
  void initState() {
    super.initState();
    if (isEdit) _loadExistingPost();
  }

  Future<void> _loadExistingPost() async {
    setState(() => _isFetchingInitial = true);
    try {
      final PlantCollection post = await _apiService.getCollectionDetail(
        token: _token,
        id: widget.postId!,
      );
      _titleController.text = post.title;
      _descController.text = post.description;
      _existingPhotoUrl = post.photoUrl;
    } finally {
      if (mounted) setState(() => _isFetchingInitial = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 85);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _selectedFile = picked;
        _selectedImageBytes = bytes;
      });
    }
  }

  void _showImageSourceSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.barrier,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.card),
        ),
      ),
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(AppIcons.sprout, color: AppColors.primary),
              title: const Text('Pilih dari Galeri'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(AppIcons.calendar, color: AppColors.primary),
              title: const Text('Ambil Foto dari Kamera'),
              onTap: () {
                Navigator.pop(context);
                _pickImage(ImageSource.camera);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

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
          token: _token,
          id: widget.postId!,
          title: _titleController.text.trim(),
          description: _descController.text.trim(),
          photo: _selectedFile, // Boleh null saat edit jika foto tidak diganti
        );
      } else {
        await _apiService.createCollection(
          token: _token,
          title: _titleController.text.trim(),
          description: _descController.text.trim(),
          photo: _selectedFile!, // Gunakan tanda seru (!) karena wajib ada saat buat baru
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.toastError,
            content: Text(e.toString().replaceFirst('Exception: ', '')),
          ),
        );
      }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(AppIcons.arrowLeft, color: AppColors.primary),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(isEdit ? 'Edit Postingan' : 'Buat Postingan'),
      ),
      body: _isFetchingInitial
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
                      Text(
                        isEdit
                            ? 'Edit Postingan Tanaman'
                            : 'Buat Postingan Baru',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        isEdit ? 'Perbarui informasi koleksi tanamanmu.' : 'Bagikan koleksi atau cerita tanaman hias favoritmu ke komunitas.',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 20),

                      // Input Judul
                      const Text(
                        'Judul Tanaman',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _titleController,
                        decoration: const InputDecoration(
                          hintText: 'Contoh: Monstera Deliciosa Kesayangan',
                        ),
                        validator: (val) => (val == null || val.trim().isEmpty)
                            ? 'Judul tanaman wajib diisi!'
                            : null,
                      ),
                      const SizedBox(height: 16),

                      // Zona Upload
                      const Text(
                        'Foto Tanaman',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      GestureDetector(
                        onTap: _showImageSourceSheet,
                        child: Container(
                          height: 190,
                          decoration: BoxDecoration(
                            color: AppColors.inputFill,
                            borderRadius: BorderRadius.circular(AppRadius.box),
                            border: Border.all(
                              color: AppColors.sage,
                              width: 1.5,
                            ),
                          ),
                          child: _selectedImageBytes != null
                              ? Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(
                                        AppRadius.box - 1,
                                      ),
                                      child: Image.memory(
                                        _selectedImageBytes!,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    Positioned(
                                      top: 10,
                                      right: 10,
                                      child: GestureDetector(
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
                                          child: const Icon(
                                            AppIcons.x,
                                            color: Colors.white,
                                            size: 16,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                )
                              : (_existingPhotoUrl != null &&
                                    _existingPhotoUrl!.isNotEmpty)
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                    AppRadius.box - 1,
                                  ),
                                  child: Image.network(
                                    _existingPhotoUrl!,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      AppIcons.sprout,
                                      size: 32,
                                      color: AppColors.primary,
                                    ),
                                    SizedBox(height: 8),
                                    Text(
                                      'Ketuk untuk pilih foto',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.text,
                                      ),
                                    ),
                                    SizedBox(height: 4),
                                    Text(
                                      'Format JPG, PNG, atau WEBP (Maks. 5MB)',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Input Deskripsi (mengikuti AppTheme.light.inputDecorationTheme)
                      const Text(
                        'Deskripsi',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _descController,
                        maxLines: 4,
                        decoration: const InputDecoration(
                          hintText: 'Ceritakan tentang tanaman ini... (maksimal 10 kata)',
                        ),
                        validator: (val) {
                          if (val == null || val.trim().isEmpty) {
                            return 'Deskripsi tanaman wajib diisi!';
                          }
                          final words = val.trim().split(RegExp(r'\s+')).length;
                          if (words > 10) {
                            return 'Deskripsi maksimal terdiri dari 10 kata (saat ini $words kata).';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),

                      // Tombol Aksi (.form-actions)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          OutlinedButton(
                            onPressed: _isLoading
                                ? null
                                : () => Navigator.of(context).pop(),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              side: const BorderSide(color: AppColors.primary),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.lg,
                                ),
                              ),
                            ),
                            child: const Text('Batal'),
                          ),
                          const SizedBox(width: 10),
                          ElevatedButton(
                            onPressed: _isLoading ? null : _submit,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 18,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppRadius.lg,
                                ),
                              ),
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    height: 18,
                                    width: 18,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    isEdit
                                        ? 'Simpan Perubahan'
                                        : 'Simpan Postingan',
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
