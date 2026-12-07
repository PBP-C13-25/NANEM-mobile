import '../core/api/api_client.dart';
import '../core/config.dart';
import '../features/auth/service/auth_service.dart';
import '../features/auth/service/mock_auth_service.dart';
import '../features/history/service/history_service.dart';
import '../features/history/service/mock_history_service.dart';
import '../features/profile/service/mock_profile_service.dart';
import '../features/profile/service/profile_service.dart';
import '../features/recommendation/service/mock_recommendation_service.dart';
import '../features/recommendation/service/recommendation_service.dart';
import '../features/guide/service/guide_service.dart';
import '../features/guide/service/mock_guide_service.dart';
import '../features/collection/service/collection_api_service.dart';
import '../features/collection/service/mock_collection_service.dart';

/// Daftar semua service aplikasi. Halaman memanggil service lewat sini:
///   AppServices.recommendation.generate(input)
///
/// `Config.useMock` menentukan versi yang dipakai: data tiruan atau server sungguhan.
/// Halaman tidak perlu tahu bedanya.
///
/// Anggota lain menambahkan service modulnya di sini dengan pola yang sama,
/// memakai [client] yang sama supaya token login ikut terkirim.

class AppServices {
  AppServices._();

  static final ApiClient client = ApiClient();

  static AuthService auth = Config.useMock
      ? MockAuthService()
      : HttpAuthService(client);

  static final RecommendationService recommendation = Config.useMock
      ? MockRecommendationService()
      : HttpRecommendationService(client);

  static final HistoryService history = Config.useMock
      ? MockHistoryService()
      : HttpHistoryService(client);

  static final ProfileService profile = Config.useMock
      ? MockProfileService()
      : HttpProfileService(client);

  static GuideService guide = Config.useMock
      ? MockGuideService()
      : HttpGuideService(client);

  static CollectionApiService collection = Config.useMock
      ? MockCollectionService()
      : CollectionApiService(client);
}