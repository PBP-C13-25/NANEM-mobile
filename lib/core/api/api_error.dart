import 'package:material_ui/material_ui.dart';

import '../auth/auth_state.dart';
import '../widgets/app_alert.dart';
import '../widgets/app_toast.dart';
import 'api_exception.dart';

/// Penanganan error standar untuk semua halaman:
/// - 401 → status login dihapus (halaman khusus user otomatis menampilkan ajakan masuk)
/// - lainnya → toast merah berisi pesan dari server
///
/// ```dart
/// try {
///   ...
/// } on ApiException catch (error) {
///   if (mounted) showApiError(context, error);
/// }
/// ```
void showApiError(BuildContext context, ApiException error) {
  if (error.isUnauthorized) AuthState.instance.handleUnauthorized();
  showToast(context, error.message, type: MessageType.error);
}
