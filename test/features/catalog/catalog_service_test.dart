import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nanem_mobile/core/api/api_client.dart';
import 'package:nanem_mobile/core/api/api_exception.dart';
import 'package:nanem_mobile/features/catalog/service/catalog_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late ApiClient client;
  late CatalogService service;
  late Future<http.Response> Function(http.Request) handler;
  final plant = <String, dynamic>{
    'id': 7,
    'name': 'Kangkung',
    'category': 'sayur',
    'space_needed': 'small',
    'supports_soil': true,
    'supports_hydroponic': false,
    'sunlight': ['full_sun'],
  };

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final transport = MockClient((request) => handler(request));
    addTearDown(transport.close);
    client = ApiClient(httpClient: transport);
    service = CatalogService(client);
    await client.saveToken('test-token');
  });

  test('List sends filters, page and the shared login token', () async {
    handler = (request) async {
      expect(request.method, 'GET');
      expect(request.url.path, '/api/plants/');
      expect(request.url.queryParameters, {
        'q': 'daun bawang',
        'category': 'sayur',
        'page': '2',
      });
      expect(request.headers['Authorization'], 'Token test-token');
      return jsonResponse({
        'count': 7,
        'next': null,
        'previous': '?page=1',
        'results': [plant],
      }, 200);
    };
    final page = await service.fetchPlants(
      filters: {'q': ' daun bawang ', 'category': 'sayur', 'space': ' '},
      page: 2,
    );
    expect(page.results.single.id, 7);
  });

  test(
    'Create, patch, detail and bodyless delete follow the API contract',
    () async {
      final seen = <String>[];
      handler = (request) async {
        seen.add('${request.method} ${request.url.path}');
        expect(request.headers['Authorization'], 'Token test-token');
        if (request.method == 'POST' || request.method == 'PATCH') {
          final body = jsonDecode(request.body) as Map<String, dynamic>;
          expect(body, {'indoor': null, 'supports_hydroponic': false});
        }
        if (request.method == 'DELETE') return http.Response('', 204);
        return jsonResponse(plant, request.method == 'POST' ? 201 : 200);
      };
      final body = {'indoor': null, 'supports_hydroponic': false};
      await service.savePlant(body);
      await service.savePlant(body, id: 7);
      expect((await service.fetchPlant(7)).id, 7);
      await service.deletePlant(7);
      expect(seen, [
        'POST /api/plants/',
        'PATCH /api/plants/7/',
        'GET /api/plants/7/',
        'DELETE /api/plants/7/',
      ]);
    },
  );

  test('Validation errors reach the form through ApiException', () async {
    handler = (request) async => jsonResponse({
      'errors': {
        'name': ['Nama sudah digunakan.'],
        '__all__': ['Pilih media tanam.'],
      },
    }, 400);

    await expectLater(
      service.savePlant({}),
      throwsA(
        apiError(400)
            .having(
              (error) => error.fieldError('name'),
              'name error',
              'Nama sudah digunakan.',
            )
            .having(
              (error) => error.formError(['name']),
              'form error',
              'Pilih media tanam.',
            ),
      ),
    );
  });

  test('401 lets the shared client clear the login token', () async {
    var notified = false;
    client.onUnauthorized = () => notified = true;
    handler = (request) async =>
        jsonResponse({'detail': 'Sesi tidak berlaku.'}, 401);
    await expectLater(service.fetchPlants(), throwsA(apiError(401)));
    expect(client.hasToken, isFalse);
    expect(notified, isTrue);
  });

  test('403, 404 and 500 are reported instead of empty pages', () async {
    for (final code in [403, 404, 500]) {
      handler = (request) async => jsonResponse({'detail': 'Rejected'}, code);
      await expectLater(service.fetchPlants(), throwsA(apiError(code)));
    }
    expect(client.hasToken, isTrue);
  });

  test('An HTML success response produces a readable error', () async {
    handler = (request) async =>
        http.Response('<html>Unexpected page</html>', 200);
    await expectLater(
      service.fetchPlants(),
      throwsA(
        isA<ApiException>().having(
          (error) => error.message,
          'message',
          'Respons server tidak dapat dibaca.',
        ),
      ),
    );
  });
}
