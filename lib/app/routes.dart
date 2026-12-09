import 'package:material_ui/material_ui.dart';

import '../core/widgets/widgets.dart';
import '../features/auth/screens/login_page.dart';
import '../features/auth/screens/password_page.dart';
import '../features/auth/screens/register_page.dart';
import '../features/auth/screens/splash_page.dart';
import '../features/catalog/screens/manage_plants_page.dart';
import '../features/catalog/screens/plant_detail_page.dart';
import '../features/catalog/screens/plant_form_page.dart';
import '../features/collection/screens/collection_detail_page.dart';
import '../features/collection/screens/collection_form_page.dart';
import '../features/guide/screens/guide_form_page.dart';
import '../features/guide/screens/manage_guides_page.dart';
import '../dev/components_preview_page.dart';
import '../features/history/screens/history_detail_page.dart';
import '../features/history/screens/history_list_page.dart';
import '../features/profile/screens/edit_profile_page.dart';
import '../features/profile/screens/user_profile_page.dart';
import '../features/profile/screens/user_search_page.dart';
import '../features/recommendation/models/recommendation.dart';
import '../features/recommendation/screens/recommendation_result_page.dart';
import 'access_guard.dart';
import 'home_shell.dart';

/// Nama route yang disepakati tim (PETA_HALAMAN_MOBILE.md bagian 2).
///
/// Pindah halaman SELALU lewat nama di sini:
///   Navigator.of(context).pushNamed(Routes.plantDetail, arguments: 3);
///
/// Bagian `:id` / `:username` di dokumen dikirim lewat `arguments`
/// (tipe tertulis di komentar tiap route). Halaman tab (Beranda, Rekomendasi,
/// Katalog, Koleksi, Profil) dibuka lewat HomeShell.goTo, bukan pushNamed.
class Routes {
  Routes._();

  // Auth & umum — Jihan
  static const String splash = '/';
  static const String home = '/home'; // arguments: AppTab? (tab awal)
  static const String login = '/login';
  static const String register = '/register';
  static const String password = '/password';

  // Rekomendasi & Riwayat — Jihan
  static const String recommendationResult =
      '/recommendation/result'; // arguments: RecommendationResponse
  static const String history = '/history';
  static const String historyDetail = '/history/detail'; // arguments: int id

  // Katalog — Bobby
  static const String plantDetail = '/plants/detail'; // arguments: int plantId
  static const String adminPlants = '/admin/plants';
  static const String adminPlantForm =
      '/admin/plants/form'; // arguments: int? (null = tambah)

  // Panduan — Nicholas
  static const String adminGuides =
      '/admin/guides'; // arguments: int? plantId (opsional)
  static const String adminGuideForm =
      '/admin/guides/form'; // arguments: int plantId

  // Koleksi — Zhafira
  static const String collectionDetail =
      '/collections/detail'; // arguments: int id
  static const String collectionForm =
      '/collections/form'; // arguments: int? (null = buat)

  // Profil — Hafidz
  static const String profileEdit = '/profile/edit';
  static const String profileSearch = '/profile/search';
  static const String profileUser =
      '/profile/user'; // arguments: String username

  // Khusus development: katalog komponen (menu muncul hanya di mode debug)
  static const String devComponents = '/dev/components';

  /// Halaman pertama saat aplikasi dibuka, termasuk setelah refresh di
  /// Chrome: selalu splash, apa pun alamat di browser. Halaman detail butuh
  /// arguments (id, hasil rekomendasi) yang hilang saat refresh.
  static List<Route<dynamic>> onGenerateInitialRoutes(String initialRoute) => [
    onGenerateRoute(const RouteSettings(name: Routes.splash)),
  ];

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final (Widget page, Access access) = _pageFor(settings);
    if (settings.name == home) {
      return PageRouteBuilder<dynamic>(
        settings: settings,
        transitionDuration: const Duration(milliseconds: 380),
        pageBuilder: (_, _, _) => AccessGuard(access: access, child: page),
        transitionsBuilder: (context, animation, _, child) =>
            MediaQuery.disableAnimationsOf(context)
            ? child
            : FadeTransition(
                opacity: animation.drive(
                  CurveTween(curve: Curves.easeInOutCubic),
                ),
                child: child,
              ),
      );
    }
    return MaterialPageRoute<dynamic>(
      settings: settings,
      builder: (_) => AccessGuard(access: access, child: page),
    );
  }

  static (Widget, Access) _pageFor(RouteSettings settings) {
    try {
      return _buildPage(settings);
    } on Error catch (error) {
      // arguments kosong / salah tipe (mis. `args as int` dapat null).
      // Jangan bikin aplikasi crash: tampilkan halaman penjelasan.
      debugPrint('Routes: ${settings.name} gagal dibuka → $error');
      return (
        const _NotFoundPage(
          title: 'Halaman tidak bisa dibuka',
          text: 'Data untuk halaman ini tidak ada. Buka lagi dari halaman sebelumnya.',
        ),
        Access.all,
      );
    }
  }

  static (Widget, Access) _buildPage(RouteSettings settings) {
    final args = settings.arguments;

    return switch (settings.name) {
      Routes.splash => (const SplashPage(), Access.all),
      Routes.home => (
        HomeShell(initialTab: args is AppTab ? args : AppTab.home),
        Access.all,
      ),
      Routes.login => (const LoginPage(), Access.all),
      Routes.register => (const RegisterPage(), Access.all),
      Routes.password => (const PasswordPage(), Access.user),
      Routes.recommendationResult => (
        RecommendationResultPage(response: args as RecommendationResponse),
        Access.all,
      ),
      Routes.history => (const HistoryListPage(), Access.user),
      Routes.historyDetail => (HistoryDetailPage.fromArgs(args), Access.user),
      Routes.plantDetail => (
        PlantDetailPage(plantId: args as int),
        Access.user,
      ),
      Routes.adminPlants => (const ManagePlantsPage(), Access.admin),
      Routes.adminPlantForm => (
        PlantFormPage(plantId: args as int?),
        Access.admin,
      ),
      Routes.adminGuides => (
        ManageGuidesPage(plantId: args as int?),
        Access.admin,
      ),
      Routes.adminGuideForm => (
        GuideFormPage(plantId: args as int),
        Access.admin,
      ),
      Routes.collectionDetail => (
        CollectionDetailPage(postId: args as int),
        Access.user,
      ),
      Routes.collectionForm => (
        CollectionFormPage(postId: args as int?),
        Access.user,
      ),
      Routes.profileEdit => (const EditProfilePage(), Access.user),
      Routes.profileSearch => (const UserSearchPage(), Access.user),
      Routes.profileUser => (
        UserProfilePage(username: args as String),
        Access.user,
      ),
      Routes.devComponents => (const ComponentsPreviewPage(), Access.all),
      _ => (const _NotFoundPage(), Access.all),
    };
  }
}

class _NotFoundPage extends StatelessWidget {
  const _NotFoundPage({
    this.title = 'Halaman tidak ditemukan',
    this.text = 'Nama route belum terdaftar di routes.dart.',
  });

  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const NanemAppBar(),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          EmptyState(
            icon: AppIcons.search,
            title: title,
            text: text,
            actionLabel: 'Ke Beranda',
            onAction: () =>
                Navigator.of(context)
                    .pushNamedAndRemoveUntil(Routes.home, (route) => false),
          ),
        ],
      ),
    );
  }
}
