import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:nanem_mobile/app/app_services.dart';
import 'package:nanem_mobile/app/routes.dart';
import 'package:nanem_mobile/core/api/api_client.dart';
import 'package:nanem_mobile/core/api/api_exception.dart';
import 'package:nanem_mobile/core/auth/auth_state.dart';
import 'package:nanem_mobile/core/config.dart';
import 'package:nanem_mobile/core/mock/mock_session.dart';
import 'package:nanem_mobile/core/theme/app_theme.dart';
import 'package:nanem_mobile/features/collection/screens/collection_detail_page.dart';
import 'package:nanem_mobile/features/profile/models/profile.dart';
import 'package:nanem_mobile/features/profile/screens/edit_profile_page.dart';
import 'package:nanem_mobile/features/profile/screens/profile_page.dart';
import 'package:nanem_mobile/features/profile/service/mock_profile_service.dart';
import 'package:nanem_mobile/features/profile/service/profile_service.dart';
import 'package:nanem_mobile/features/profile/widgets/profile_collections.dart';
import 'package:shared_preferences/shared_preferences.dart';

http.Response _json(Object body, int status) => http.Response(
  jsonEncode(body),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    MockSession.user = null;
  });

  group('UserProfile & PublicProfileSummary parsing', () {
    test('parsing profil sesuai skema PWS beserta collections', () {
      final profile = UserProfile.fromJson({
        'username': 'jihan',
        'first_name': 'Jihan',
        'email': 'jihan@nanem.id',
        'name': 'Jihan Nabiilah',
        'photo': 'https://example.com/jihan.png',
        'collections': [
          {
            'id': 10,
            'title': 'Koleksi Pribadi',
            'photo': 'https://example.com/col10.png',
            'created_at': '2026-12-01',
          },
        ],
      });

      expect(profile.username, 'jihan');
      expect(profile.firstName, 'Jihan');
      expect(profile.email, 'jihan@nanem.id');
      expect(profile.name, 'Jihan Nabiilah');
      expect(profile.displayName, 'Jihan');
      expect(profile.photo, 'https://example.com/jihan.png');
      expect(profile.collections.length, 1);
      expect(profile.collections.first.id, 10);
      expect(profile.collections.first.title, 'Koleksi Pribadi');
    });

    test('parsing hasil pencarian publik', () {
      final summary = PublicProfileSummary.fromJson({
        'username': 'hafidz',
        'first_name': 'Hafidz',
        'name': 'Hafidz Muazzam',
        'initial': 'H',
        'photo': '',
      });

      expect(summary.username, 'hafidz');
      expect(summary.displayName, 'Hafidz');
      expect(summary.avatarInitial, 'H');
    });
  });

  group('HttpProfileService dengan MockClient', () {
    test('updateProfile mengirim PATCH ke /api/profile/edit/', () async {
      late http.Request captured;
      final client = ApiClient(
        httpClient: MockClient((request) async {
          captured = request;
          return _json({
            'username': 'jihan_baru',
            'first_name': 'Jihan Baru',
            'email': 'jihan@nanem.id',
            'name': 'Jihan Baru',
            'photo': '',
            'collections': [],
          }, 200);
        }),
      );
      await client.saveToken('tok123');

      final service = HttpProfileService(client);
      final updated = await service.updateProfile(
        firstName: 'Jihan Baru',
        username: 'jihan_baru',
        name: 'Jihan Baru',
      );

      expect(captured.method, 'PATCH');
      expect(captured.url.path, '/api/profile/edit/');
      expect(captured.headers['Authorization'], 'Token tok123');
      expect(jsonDecode(captured.body), {
        'first_name': 'Jihan Baru',
        'username': 'jihan_baru',
        'name': 'Jihan Baru',
      });
      expect(updated.username, 'jihan_baru');
      expect(updated.displayName, 'Jihan Baru');
    });

    test('ganti username saja tidak mengirim field nama', () async {
      late http.Request captured;
      final client = ApiClient(
        httpClient: MockClient((request) async {
          captured = request;
          return _json({
            'username': 'kebun_baru',
            'first_name': 'Nama Depan',
            'name': 'Nama Profil',
          }, 200);
        }),
      );

      final updated = await HttpProfileService(client)
          .updateProfile(username: ' kebun_baru ');

      expect(jsonDecode(captured.body), {'username': 'kebun_baru'});
      expect(updated.firstName, 'Nama Depan');
      expect(updated.name, 'Nama Profil');
    });

    test(
      'upload foto saja tidak mengirim identitas profil dalam multipart',
      () async {
        late http.Request captured;
        final client = ApiClient(
          httpClient: MockClient((request) async {
            captured = request;
            return _json({
              'username': 'kebun',
              'first_name': 'Nama Depan',
              'name': 'Nama Profil',
              'photo': 'https://example.com/barufoto.png',
            }, 200);
          }),
        );

        final updated = await HttpProfileService(client).updateProfile(
          photoBytes: Uint8List.fromList([1, 2, 3]),
          photoFilename: 'avatar.png',
        );

        expect(captured.method, 'PATCH');
        expect(captured.url.path, '/api/profile/edit/');
        expect(captured.body, contains('name="photo"; filename="avatar.png"'));
        expect(captured.body, isNot(contains('name="first_name"')));
        expect(captured.body, isNot(contains('name="name"')));
        expect(captured.body, isNot(contains('name="username"')));
        expect(updated.name, 'Nama Profil');
      },
    );

    test('deleteAccount mengirim DELETE ke /api/profile/delete/', () async {
      late http.Request captured;
      final client = ApiClient(
        httpClient: MockClient((request) async {
          captured = request;
          return _json({'detail': 'Akun dihapus.'}, 200);
        }),
      );

      await HttpProfileService(client).deleteAccount();
      expect(captured.method, 'DELETE');
      expect(captured.url.path, '/api/profile/delete/');
    });

    test('getPublicProfile memanggil GET /api/users/<username>/', () async {
      late http.Request captured;
      final client = ApiClient(
        httpClient: MockClient((request) async {
          captured = request;
          return _json({
            'username': 'hafidz',
            'first_name': 'Hafidz',
            'name': 'Hafidz Muazzam',
            'photo': '',
            'collections': [],
          }, 200);
        }),
      );

      final result = await HttpProfileService(client)
          .getPublicProfile('hafidz');
      expect(captured.method, 'GET');
      expect(captured.url.path, '/api/users/hafidz/');
      expect(result.username, 'hafidz');
    });

    test('searchUsers mengembalikan list kosong jika query kosong dan memanggil ?q= jika terisi', () async {
      var callCount = 0;
      late http.Request lastReq;
      final client = ApiClient(
        httpClient: MockClient((request) async {
          callCount++;
          lastReq = request;
          return _json({
            'query': 'ji',
            'users': [
              {
                'username': 'jihan',
                'first_name': 'Jihan',
                'name': 'Jihan Nabiilah',
                'initial': 'J',
                'photo': '',
              },
            ],
          }, 200);
        }),
      );

      final service = HttpProfileService(client);
      final emptyResult = await service.searchUsers('   ');
      expect(emptyResult, isEmpty);
      expect(callCount, 0);

      final found = await service.searchUsers('ji');
      expect(callCount, 1);
      expect(lastReq.url.path, '/api/profile/search/');
      expect(lastReq.url.queryParameters['q'], 'ji');
      expect(found.length, 1);
      expect(found.first.username, 'jihan');
    });
  });

  testWidgets(
    'ganti username dari form menjaga nama profil dan menyinkronkan sesi',
    (tester) async {
      final auth = AuthState.instance;
      MockSession.user = const AppUser(
        id: 701,
        username: 'kebun_profil_demo',
        firstName: 'Nama Depan',
        isStaff: true,
      );
      addTearDown(auth.logout);
      await tester.runAsync(() async {
        await auth.restoreSession();
        await AppServices.profile.updateProfile(name: 'Nama Profil');
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const EditProfilePage(),
                  ),
                ),
                child: const Text('Buka edit profil'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Buka edit profil'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      final fields = find.byType(TextFormField);
      expect(
        tester.widget<TextFormField>(fields.first).controller?.text,
        'Nama Depan',
      );
      await tester.enterText(fields.at(1), 'kebun_profil_baru');

      final save = find.text('Simpan Perubahan');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      await tester.tap(save);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(find.text('Buka edit profil'), findsOneWidget);
      expect(auth.user?.username, 'kebun_profil_baru');
      expect(auth.user?.id, 701);
      expect(auth.user?.isStaff, isTrue);
      final saved = await tester.runAsync(AppServices.profile.getMyProfile);
      expect(saved?.firstName, 'Nama Depan');
      expect(saved?.name, 'Nama Profil');
    },
    skip: !Config.useMock,
  );

  testWidgets(
    'Profil Saya menampilkan koleksi sekali dan kartunya membuka detail',
    (tester) async {
      final auth = AuthState.instance;
      MockSession.user = const AppUser(
        id: 1,
        username: 'jihan',
        firstName: 'Jihan',
      );
      addTearDown(auth.logout);
      await tester.runAsync(auth.restoreSession);

      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 1900);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: const ProfilePage(),
          onGenerateRoute: Routes.onGenerateRoute,
        ),
      );
      await tester.pump(const Duration(milliseconds: 550));
      await tester.pump(const Duration(milliseconds: 550));
      await tester.pumpAndSettle();

      expect(find.byType(ProfileCollections), findsOneWidget);

      final card = find.text('Monstera Deliciosa Kesayangan');
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 550));
      await tester.pumpAndSettle();

      final detail = find.byType(CollectionDetailPage);
      expect(detail, findsOneWidget);
      expect(tester.widget<CollectionDetailPage>(detail).postId, 1);
    },
    skip: !Config.useMock,
  );

  group('MockProfileService', () {
    test(
      'menolak username duplikat dan melempar 404 untuk user tidak ada',
      () async {
        MockSession.user = const AppUser(
          id: 1,
          username: 'jihan',
          firstName: 'Jihan',
          isStaff: false,
        );
        final service = MockProfileService();

        await expectLater(
          service.updateProfile(
            firstName: 'Jihan',
            username: 'hafidz',
            name: 'Jihan Nabiilah',
          ),
          throwsA(
            isA<ApiException>()
                .having((e) => e.statusCode, '400', 400)
                .having(
                  (e) => e.fieldError('username'),
                  'fieldError',
                  isNotNull,
                ),
          ),
        );

        await expectLater(
          service.getPublicProfile('tidak_ada_user'),
          throwsA(isA<ApiException>().having((e) => e.statusCode, '404', 404)),
        );
      },
    );
  });
}
