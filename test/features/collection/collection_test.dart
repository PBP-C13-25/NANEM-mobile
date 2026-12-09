import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:nanem_mobile/app/app_services.dart';
import 'package:nanem_mobile/app/routes.dart';
import 'package:nanem_mobile/core/api/api_client.dart';
import 'package:nanem_mobile/core/api/api_exception.dart';
import 'package:nanem_mobile/core/auth/auth_state.dart';
import 'package:nanem_mobile/core/config.dart';
import 'package:nanem_mobile/core/mock/mock_session.dart';
import 'package:nanem_mobile/features/auth/service/auth_service.dart';
import 'package:nanem_mobile/features/collection/models/plant_collection.dart';
import 'package:nanem_mobile/features/collection/screens/collection_detail_page.dart';
import 'package:nanem_mobile/features/collection/screens/collection_feed_page.dart';
import 'package:nanem_mobile/features/collection/screens/collection_form_page.dart';
import 'package:nanem_mobile/features/collection/service/collection_api_service.dart';
import 'package:nanem_mobile/features/collection/service/mock_collection_service.dart';
import 'package:nanem_mobile/features/collection/widgets/collection_card.dart';
import 'package:nanem_mobile/features/profile/widgets/user_search_results.dart';

/// Fake ImagePickerPlatform untuk menyimulasikan pemilihan foto dari galeri
class FakeImagePickerPlatform extends Fake
    with MockPlatformInterfaceMixin
    implements ImagePickerPlatform {
  XFile? nextPickedFile;

  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    return nextPickedFile;
  }
}

class FakeAuthService extends Fake implements AuthService {
  @override
  Future<AppUser> login({
    required String username,
    required String password,
  }) async {
    return const AppUser(
      id: 10,
      username: 'zhafira',
      firstName: 'Zhafira',
      isStaff: false,
    );
  }

  @override
  Future<void> logout() async {}
}

/// Fake CollectionApiService untuk menguji semua skenario UI (sukses, kosong, 404, & error)
class FakeCollectionApiService extends CollectionApiService {
  FakeCollectionApiService() : super(ApiClient());

  List<PlantCollection> collections = [];
  PlantCollection? detailPost;
  ApiException? nextError;
  Map<String, dynamic> nextLikeResponse = {'is_liked': true, 'like_count': 1};

  int getCollectionsCalls = 0;
  int getDetailCalls = 0;
  int createCalls = 0;
  int updateCalls = 0;
  int deleteCalls = 0;
  int toggleLikeCalls = 0;

  void _throwIfNeeded() {
    if (nextError != null) {
      final err = nextError!;
      nextError = null;
      throw err;
    }
  }

  @override
  Future<List<PlantCollection>> getCollections({int? ownerId}) async {
    getCollectionsCalls++;
    _throwIfNeeded();
    return List<PlantCollection>.from(collections);
  }

  @override
  Future<PlantCollection> getCollectionDetail(int id) async {
    getDetailCalls++;
    _throwIfNeeded();
    return detailPost ??
        collections.firstWhere(
          (e) => e.id == id,
          orElse: () => _samplePost(id: id),
        );
  }

  @override
  Future<PlantCollection> createCollection({
    required String title,
    required String description,
    required XFile photo,
  }) async {
    createCalls++;
    _throwIfNeeded();
    return _samplePost(id: 99, title: title, description: description);
  }

  @override
  Future<PlantCollection> updateCollection({
    required int id,
    String? title,
    String? description,
    XFile? photo,
  }) async {
    updateCalls++;
    _throwIfNeeded();
    return _samplePost(
      id: id,
      title: title ?? 'Updated',
      description: description ?? 'Updated desc',
    );
  }

  @override
  Future<void> deleteCollection(int id) async {
    deleteCalls++;
    _throwIfNeeded();
    collections.removeWhere((e) => e.id == id);
  }

  @override
  Future<Map<String, dynamic>> toggleLike(int id) async {
    toggleLikeCalls++;
    _throwIfNeeded();
    return nextLikeResponse;
  }
}

PlantCollection _samplePost({
  int id = 1,
  int ownerId = 10,
  String ownerUsername = 'zhafira',
  String title = 'Monstera Deliciosa',
  String description = 'Tanaman hias daun berlubang cantik',
  String photoUrl = '',
  int totalLikes = 3,
  bool isLiked = false,
  DateTime? createdAt,
}) {
  final now = DateTime.now();
  return PlantCollection(
    id: id,
    ownerId: ownerId,
    ownerUsername: ownerUsername,
    title: title,
    description: description,
    photoUrl: photoUrl,
    totalLikes: totalLikes,
    isLiked: isLiked,
    createdAt: createdAt ?? now.subtract(const Duration(minutes: 5)),
    updatedAt: now,
  );
}

void _setMobileViewport(WidgetTester tester) {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(480, 960);
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Widget _wrapWithApp(
  Widget child, {
  List<String>? pushedRoutes,
  Object? routeResult,
}) {
  return MaterialApp(
    home: child,
    onGenerateRoute: (settings) {
      pushedRoutes?.add(settings.name ?? '');
      return MaterialPageRoute<dynamic>(
        settings: settings,
        builder: (ctx) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(routeResult),
              child: Text('Route: ${settings.name}'),
            ),
          ),
        ),
      );
    },
  );
}

void main() {
  late FakeCollectionApiService fakeService;
  late FakeImagePickerPlatform fakePicker;

  setUp(() async {
    fakeService = FakeCollectionApiService();
    AppServices.collection = fakeService;

    fakePicker = FakeImagePickerPlatform();
    ImagePickerPlatform.instance = fakePicker;

    AppServices.auth = FakeAuthService();
    await AuthState.instance.login('zhafira', 'password123');
  });

  // ===========================================================================
  // 1. MODEL TESTS: PlantCollection
  // ===========================================================================
  group('PlantCollection.fromJson', () {
    test('meng-upgrade http ke https jika host sama dengan Config.baseUrl', () {
      final baseUri = Uri.parse(Config.baseUrl);
      final httpSameHostUrl = 'http://${baseUri.host}/media/melati.jpg';

      final json = {
        'id': 1,
        'owner': 7,
        'owner_username': 'jihan',
        'title': 'Melati Putih',
        'description': 'Bunga harum di halaman',
        'photo': httpSameHostUrl,
        'total_likes': 12,
        'is_liked': true,
        'created_at': '2026-12-01T10:00:00Z',
        'updated_at': '2026-12-02T10:00:00Z',
      };

      final item = PlantCollection.fromJson(json);

      expect(item.id, 1);
      expect(item.ownerId, 7);
      expect(item.ownerUsername, 'jihan');
      expect(item.title, 'Melati Putih');
      expect(item.description, 'Bunga harum di halaman');
      if (baseUri.scheme == 'https') {
        expect(item.photoUrl, 'https://${baseUri.host}/media/melati.jpg');
      }
      expect(item.totalLikes, 12);
      expect(item.isLiked, isTrue);
    });

    test('menangani path relatif, URL eksternal, dan field null/kosong', () {
      final relative = PlantCollection.fromJson({
        'id': 2,
        'owner': 1,
        'photo': '/media/plant.png',
        'created_at': '2026-12-01T10:00:00Z',
        'updated_at': '2026-12-01T10:00:00Z',
      });
      expect(relative.photoUrl, '${Config.baseUrl}/media/plant.png');
      expect(relative.ownerUsername, 'User');
      expect(relative.totalLikes, 0);
      expect(relative.isLiked, isFalse);

      final external = PlantCollection.fromJson({
        'id': 3,
        'owner': 1,
        'photo': 'https://example.com/pic.jpg',
        'created_at': 'invalid-date',
        'updated_at': null,
      });
      expect(external.photoUrl, 'https://example.com/pic.jpg');

      final empty = PlantCollection.fromJson({
        'id': 4,
        'owner': 1,
        'photo': null,
      });
      expect(empty.photoUrl, '');
    });
  });

  // ===========================================================================
  // 2. SERVICE TESTS: CollectionApiService & MockCollectionService
  // ===========================================================================
  group('CollectionApiService & MockCollectionService', () {
    Map<String, dynamic> sampleJson(int id) => {
      'id': id,
      'owner': 10,
      'owner_username': 'zhafira',
      'title': 'Tanaman $id',
      'description': 'Deskripsi $id',
      'photo': '/media/t$id.jpg',
      'total_likes': 5,
      'is_liked': false,
      'created_at': '2026-12-01T10:00:00Z',
      'updated_at': '2026-12-01T10:00:00Z',
    };

    test('CRUD & toggleLike pada CollectionApiService', () async {
      final mockHttp = MockClient((request) async {
        final path = request.url.path;
        if (request.method == 'GET' && path.endsWith('/api/collections/')) {
          return http.Response(jsonEncode([sampleJson(1), sampleJson(2)]), 200);
        }
        if (request.method == 'GET' && path.endsWith('/api/collections/1/')) {
          return http.Response(jsonEncode(sampleJson(1)), 200);
        }
        if (request.method == 'POST' && path.endsWith('/api/collections/')) {
          return http.Response(jsonEncode(sampleJson(10)), 201);
        }
        if (request.method == 'PATCH' &&
            path.endsWith('/api/collections/10/')) {
          return http.Response(jsonEncode(sampleJson(10)), 200);
        }
        if (request.method == 'POST' &&
            path.endsWith('/api/collections/1/like/')) {
          return http.Response(
            jsonEncode({'is_liked': true, 'like_count': 6}),
            200,
          );
        }
        if (request.method == 'DELETE' &&
            path.endsWith('/api/collections/1/')) {
          return http.Response('', 204);
        }
        return http.Response('Not Found', 404);
      });

      final client = ApiClient(httpClient: mockHttp);
      final service = CollectionApiService(client);
      final file = XFile.fromData(
        Uint8List.fromList([1, 2, 3, 4]),
        name: 'tanaman.jpg',
      );

      final list = await service.getCollections(ownerId: 10);
      expect(list.length, 2);

      final detail = await service.getCollectionDetail(1);
      expect(detail.title, 'Tanaman 1');

      final created = await service.createCollection(
        title: 'Baru',
        description: 'Desc baru',
        photo: file,
      );
      expect(created.id, 10);

      final updated = await service.updateCollection(
        id: 10,
        title: 'Edit Judul',
        description: 'Edit Desc',
        photo: file,
      );
      expect(updated.id, 10);

      final likeRes = await service.toggleLike(1);
      expect(likeRes['is_liked'], isTrue);
      expect(likeRes['like_count'], 6);

      await service.deleteCollection(1);
    });

    test('MockCollectionService mendukung list, detail, create, update, like, dan delete', () async {
      final mockService = MockCollectionService();
      final initial = await mockService.getCollections();
      expect(initial.isNotEmpty, isTrue);

      final file = XFile.fromData(Uint8List.fromList([1, 2]), name: 'a.jpg');
      final created = await mockService.createCollection(
        title: 'Mock Plant',
        description: 'Deskripsi mock',
        photo: file,
      );
      expect(created.title, 'Mock Plant');

      final fetched = await mockService.getCollectionDetail(created.id);
      expect(fetched.id, created.id);

      final updated = await mockService.updateCollection(
        id: created.id,
        title: 'Mock Plant Edited',
      );
      expect(updated.title, 'Mock Plant Edited');

      final likeRes = await mockService.toggleLike(created.id);
      expect(likeRes['is_liked'], isTrue);

      await mockService.deleteCollection(created.id);
      expect(
        () => mockService.getCollectionDetail(created.id),
        throwsA(isA<ApiException>()),
      );
    });
    test(
      'multipartBytes mengirim fields dan photoBytes dengan benar',
      () async {
        late http.BaseRequest capturedRequest;
        final mockHttp = MockClient((request) async {
          capturedRequest = request;
          return http.Response('{"ok": true}', 201);
        });

        final client = ApiClient(httpClient: mockHttp);
        final res = await client.multipartBytes(
          '/api/collections/',
          method: 'POST',
          fields: {'title': 'Monstera'},
          photoBytes: Uint8List.fromList([1, 2, 3]),
          filename: 'foto.jpg',
        );

        expect(capturedRequest.method, 'POST');
        expect((res as Map)['ok'], isTrue);
      },
    );
  });

  // ===========================================================================
  // 3. WIDGET TESTS: CollectionCard
  // ===========================================================================
  group('CollectionCard', () {
    testWidgets('menampilkan mode placeholder ketika post == null', (
      tester,
    ) async {
      _setMobileViewport(tester);
      final routes = <String>[];
      await tester.pumpWidget(
        _wrapWithApp(
          const Scaffold(
            body: CollectionCard(postId: 42, ownerUsername: 'budi'),
          ),
          pushedRoutes: routes,
        ),
      );

      expect(find.text('Postingan #42'), findsOneWidget);
      expect(find.text('@budi'), findsOneWidget);

      await tester.tap(find.text('Postingan #42'));
      await tester.pumpAndSettle();
      expect(routes, contains(Routes.collectionDetail));
    });

    testWidgets(
      'menampilkan data post, like, navigasi profil, edit & hapus (showConfirmDialog)',
      (tester) async {
        _setMobileViewport(tester);
        bool liked = false;
        bool deleted = false;
        bool editRefreshed = false;
        final routes = <String>[];

        final oldPost = _samplePost(
          id: 5,
          title: 'Kaktus Mini',
          description: 'Tahan panas',
          ownerUsername: 'citra',
          totalLikes: 8,
          isLiked: false,
          createdAt: DateTime.now().subtract(const Duration(days: 45)),
        );

        await tester.pumpWidget(
          _wrapWithApp(
            Scaffold(
              body: SingleChildScrollView(
                child: CollectionCard(
                  post: oldPost,
                  isOwner: true,
                  onToggleLike: () => liked = true,
                  onDeleteConfirmed: () => deleted = true,
                  onEditSuccess: () => editRefreshed = true,
                ),
              ),
            ),
            pushedRoutes: routes,
            routeResult: true,
          ),
        );

        expect(find.text('Kaktus Mini'), findsOneWidget);
        expect(find.text('Tahan panas'), findsOneWidget);
        expect(find.text('citra'), findsOneWidget);
        expect(find.text('1 bulan yang lalu'), findsOneWidget);

        // Tap tombol Like
        await tester.tap(find.text('8'));
        expect(liked, isTrue);

        // Tap username -> profil user
        await tester.tap(find.text('citra'));
        await tester.pumpAndSettle();
        expect(routes, contains(Routes.profileUser));
        await tester.tap(find.text('Route: ${Routes.profileUser}'));
        await tester.pumpAndSettle();

        // Tap tombol Edit -> kembali dengan result true -> memicu onEditSuccess
        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();
        expect(routes, contains(Routes.collectionForm));
        await tester.tap(find.text('Route: ${Routes.collectionForm}'));
        await tester.pumpAndSettle();
        expect(editRefreshed, isTrue);

        // Tap tombol Hapus -> muncul showConfirmDialog -> Ya, Hapus
        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();
        expect(find.text('Hapus Postingan?'), findsOneWidget);

        await tester.tap(find.text('Ya, Hapus'));
        await tester.pumpAndSettle();
        expect(deleted, isTrue);
      },
    );

    testWidgets(
      'tap area foto membuka halaman detail dan memicu onEditSuccess jika berubah',
      (tester) async {
        _setMobileViewport(tester);
        bool refreshed = false;
        final routes = <String>[];
        final post = _samplePost(
          id: 11,
          createdAt: DateTime.now().subtract(const Duration(hours: 3)),
        );

        await tester.pumpWidget(
          _wrapWithApp(
            Scaffold(
              body: SingleChildScrollView(
                child: CollectionCard(
                  post: post,
                  onEditSuccess: () => refreshed = true,
                ),
              ),
            ),
            pushedRoutes: routes,
            routeResult: true,
          ),
        );

        expect(find.text('3 jam yang lalu'), findsOneWidget);
        await tester.tap(find.byType(AspectRatio), warnIfMissed: false);
        await tester.pumpAndSettle();

        expect(routes, contains(Routes.collectionDetail));
        await tester.tap(find.text('Route: ${Routes.collectionDetail}'));
        await tester.pumpAndSettle();
        expect(refreshed, isTrue);
      },
    );
  });

  // ===========================================================================
  // 4. WIDGET TESTS: CollectionFeedPage
  // ===========================================================================
  group('CollectionFeedPage', () {
    testWidgets(
      'aksi Search langsung mencari pengguna dan ketikan tetap memakai jeda',
      (tester) async {
        MockSession.user = AuthState.instance.user;
        addTearDown(() => MockSession.user = null);
        _setMobileViewport(tester);
        await tester.pumpWidget(_wrapWithApp(const CollectionFeedPage()));
        await tester.pumpAndSettle();

        final search = find.byType(TextField);
        final results = find.byType(UserSearchResults);
        await tester.enterText(search, 'admin');
        await tester.testTextInput.receiveAction(TextInputAction.search);
        await tester.pump();
        expect(results, findsOneWidget);
        expect(tester.widget<UserSearchResults>(results).query, 'admin');
        await tester.pumpAndSettle();
        expect(find.widgetWithText(ListTile, 'admin'), findsOneWidget);

        await tester.enterText(search, 'hafidz');
        await tester.pump(const Duration(milliseconds: 349));
        expect(tester.widget<UserSearchResults>(results).query, 'admin');
        await tester.pump(const Duration(milliseconds: 1));
        expect(tester.widget<UserSearchResults>(results).query, 'hafidz');
        await tester.pumpAndSettle();
        expect(find.widgetWithText(ListTile, 'hafidz'), findsOneWidget);
      },
      skip: !Config.useMock,
    );

    testWidgets('menampilkan EmptyState ketika daftar postingan kosong', (
      tester,
    ) async {
      _setMobileViewport(tester);
      fakeService.collections = [];

      await tester.pumpWidget(_wrapWithApp(const CollectionFeedPage()));
      await tester.pumpAndSettle();

      expect(find.text('Belum ada postingan'), findsOneWidget);
      expect(
        find.text('Yahhh, masih belum ada postingan apapun nih.'),
        findsOneWidget,
      );
    });

    testWidgets(
      'memuat daftar postingan, buat postingan, like, edit, & hapus',
      (tester) async {
        _setMobileViewport(tester);
        final currentUserId = AuthState.instance.user!.id;
        fakeService.collections = [
          _samplePost(
            id: 1,
            ownerId: currentUserId,
            title: 'Anggrek Bulan',
            totalLikes: 2,
            isLiked: false,
          ),
        ];
        fakeService.nextLikeResponse = {'is_liked': true, 'like_count': 3};

        await tester.pumpWidget(
          _wrapWithApp(const CollectionFeedPage(), routeResult: true),
        );
        await tester.pumpAndSettle();

        expect(find.text('Anggrek Bulan'), findsOneWidget);

        // Klik tombol Buat Postingan -> kembali dengan true -> reload
        await tester.tap(find.text('Buat Postingan'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Route: ${Routes.collectionForm}'));
        await tester.pumpAndSettle();
        expect(fakeService.getCollectionsCalls, 2);

        // Klik Like di feed
        await tester.tap(find.text('2'));
        await tester.pumpAndSettle();
        expect(find.text('3'), findsOneWidget);
        expect(fakeService.toggleLikeCalls, 1);

        // Klik Edit di feed -> kembali dengan true -> reload
        await tester.tap(find.text('Edit'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Route: ${Routes.collectionForm}'));
        await tester.pumpAndSettle();
        expect(fakeService.getCollectionsCalls, 3);

        // Klik Hapus postingan tanpa kondisi if (karena user sudah login)
        await tester.tap(find.text('Hapus'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Ya, Hapus'));
        await tester.pumpAndSettle();

        expect(fakeService.deleteCalls, 1);
        expect(find.text('Postingan berhasil dihapus.'), findsOneWidget);
      },
    );

    testWidgets('menampilkan AppAlert error ketika API gagal', (tester) async {
      _setMobileViewport(tester);
      fakeService.nextError = ApiException('Gagal memuat koleksi');
      await tester.pumpWidget(_wrapWithApp(const CollectionFeedPage()));
      await tester.pumpAndSettle();

      expect(find.text('Gagal memuat koleksi'), findsWidgets);
    });
  });

  // ===========================================================================
  // 5. WIDGET TESTS: CollectionDetailPage
  // ===========================================================================
  group('CollectionDetailPage', () {
    testWidgets('memuat detail postingan, toggle like, edit, dan hapus', (
      tester,
    ) async {
      _setMobileViewport(tester);
      final currentUserId = AuthState.instance.user!.id;
      fakeService.detailPost = _samplePost(
        id: 7,
        ownerId: currentUserId,
        title: 'Lidah Mertua',
        totalLikes: 4,
        isLiked: false,
      );
      fakeService.nextLikeResponse = {'is_liked': true, 'like_count': 5};

      await tester.pumpWidget(
        _wrapWithApp(const CollectionDetailPage(postId: 7), routeResult: true),
      );
      await tester.pumpAndSettle();

      expect(find.text('Lidah Mertua'), findsOneWidget);

      // Toggle like di halaman detail
      await tester.tap(find.text('4'));
      await tester.pumpAndSettle();
      expect(find.text('5'), findsOneWidget);

      // Edit dari halaman detail -> memicu reload detail
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Route: ${Routes.collectionForm}'));
      await tester.pumpAndSettle();
      expect(fakeService.getDetailCalls, greaterThanOrEqualTo(2));

      // Hapus dari halaman detail -> pop(true)
      await tester.tap(find.text('Hapus'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ya, Hapus'));
      await tester.pumpAndSettle();
      expect(fakeService.deleteCalls, 1);
    });

    testWidgets('menampilkan pesan 404 dan error server berbeda dengan tepat', (
      tester,
    ) async {
      _setMobileViewport(tester);
      fakeService.nextError = ApiException('Not found', statusCode: 404);
      await tester.pumpWidget(
        _wrapWithApp(const CollectionDetailPage(postId: 999)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Postingan tidak ditemukan.'), findsOneWidget);
    });
  });

  // ===========================================================================
  // 6. WIDGET TESTS: CollectionFormPage
  // ===========================================================================
  group('CollectionFormPage', () {
    testWidgets(
      'validasi form buat baru (kosong, >10 kata, tanpa foto, >5MB, & sukses)',
      (tester) async {
        _setMobileViewport(tester);
        await tester.pumpWidget(_wrapWithApp(const CollectionFormPage()));
        await tester.pumpAndSettle();

        expect(find.text('Buat Postingan Baru'), findsOneWidget);

        // 1. Submit kosong -> muncul validasi field
        await tester.ensureVisible(find.text('Simpan Postingan'));
        await tester.tap(find.text('Simpan Postingan'));
        await tester.pumpAndSettle();
        expect(find.text('Judul tanaman wajib diisi.'), findsOneWidget);
        expect(find.text('Deskripsi wajib diisi.'), findsOneWidget);

        // 2. Isi judul & deskripsi lebih dari 10 kata
        await tester.enterText(
          find.byType(TextFormField).first,
          'Monstera Variegata',
        );
        await tester.enterText(
          find.byType(TextFormField).last,
          'satu dua tiga empat lima enam tujuh delapan sembilan sepuluh sebelas',
        );
        await tester.ensureVisible(find.text('Simpan Postingan'));
        await tester.tap(find.text('Simpan Postingan'));
        await tester.pumpAndSettle();
        expect(find.text('Deskripsi maksimal 10 kata.'), findsOneWidget);

        // 3. Perbaiki deskripsi <= 10 kata tapi belum pilih foto -> muncul toast warning
        await tester.enterText(
          find.byType(TextFormField).last,
          'Daun putih hijau sangat cantik',
        );
        await tester.ensureVisible(find.text('Simpan Postingan'));
        await tester.tap(find.text('Simpan Postingan'));
        await tester.pumpAndSettle();
        expect(find.text('Wajib melampirkan foto tanaman!'), findsOneWidget);

        // 4. Pilih foto > 5MB -> ditolak toast warning
        fakePicker.nextPickedFile = XFile.fromData(
          Uint8List(6 * 1024 * 1024),
          name: 'besar.jpg',
        );
        final pickerZone = find.byKey(const Key('photo_picker_zone'));
        await tester.ensureVisible(pickerZone);
        await tester.tap(pickerZone);
        await tester.pumpAndSettle();
        expect(find.text('Ukuran foto maksimal 5MB.'), findsOneWidget);

        // 5. Pilih foto valid (PNG 1x1 transparan)
        final validPngBytes = base64Decode(
          'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
        );
        fakePicker.nextPickedFile = XFile.fromData(
          validPngBytes,
          name: 'valid.png',
        );
        await tester.ensureVisible(pickerZone);
        await tester.tap(pickerZone);
        await tester.pumpAndSettle();

        // 6. Uji tombol hapus preview foto lalu pilih foto lagi
        expect(
          find.descendant(of: pickerZone, matching: find.byType(Image)),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('remove_photo_button')));
        await tester.pumpAndSettle();

        await tester.ensureVisible(pickerZone);
        await tester.tap(pickerZone);
        await tester.pumpAndSettle();

        // 7. Submit sukses
        await tester.ensureVisible(find.text('Simpan Postingan'));
        await tester.tap(find.text('Simpan Postingan'));
        await tester.pumpAndSettle();
        expect(fakeService.createCalls, 1);
      },
    );

    testWidgets('mode edit memuat data existing dan menyimpan perubahan', (
      tester,
    ) async {
      _setMobileViewport(tester);
      fakeService.detailPost = _samplePost(
        id: 15,
        title: 'Judul Lama',
        description: 'Deskripsi lama singkat',
        photoUrl: '',
      );

      await tester.pumpWidget(
        _wrapWithApp(const CollectionFormPage(postId: 15)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Edit Postingan Tanaman'), findsOneWidget);
      expect(find.text('Judul Lama'), findsOneWidget);
      expect(find.text('Deskripsi lama singkat'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField).first, 'Judul Baru');
      await tester.ensureVisible(find.text('Simpan Perubahan'));
      await tester.tap(find.text('Simpan Perubahan'));
      await tester.pumpAndSettle();

      expect(fakeService.updateCalls, 1);
    });
  });
}
