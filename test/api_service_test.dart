import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:teman_memasak/services/api_service.dart';

void main() {
  test('Login menyimpan token, resep memakai token, logout menghapus sesi', () async {
    final api = ApiService(baseUrl: 'http://example.test', client: MockClient((request) async {
      switch (request.url.path) {
        case '/api/login':
          expect(jsonDecode(request.body), {'username': 'chef', 'password': 'masak123'});
          return http.Response('{"token":"demo-token","user":{"username":"chef"}}', 200);
        case '/api/recipes':
          expect(request.headers['Authorization'], 'Bearer demo-token');
          return http.Response('{"recipes":[]}', 200);
        case '/api/logout':
          expect(request.headers['Authorization'], 'Bearer demo-token');
          return http.Response('{}', 200);
        default:
          return http.Response('{}', 404);
      }
    }));
    await api.login('chef', 'masak123');
    expect(api.username, 'chef');
    expect(await api.recipes(), isEmpty);
    await api.logout();
    expect(api.username, isNull);
    api.close();
  });

  test('Password salah menampilkan pesan dari server', () async {
    final api = ApiService(client: MockClient((_) async =>
      http.Response('{"error":"Username atau password salah."}', 401)));
    await expectLater(api.login('chef', 'wrong'), throwsA(isA<ApiException>().having(
      (e) => e.message, 'message', 'Username atau password salah.')));
    expect(api.username, isNull);
    api.close();
  });

  test('Kegagalan koneksi dan respons rusak memiliki pesan yang jelas', () async {
    final disconnected = ApiService(client: MockClient((_) async => throw http.ClientException('offline')));
    await expectLater(disconnected.login('chef', 'x'), throwsA(isA<ApiException>()));
    disconnected.close();
    final invalid = ApiService(client: MockClient((_) async => http.Response('not json', 200)));
    await expectLater(invalid.login('chef', 'x'), throwsA(isA<ApiException>()));
    invalid.close();
  });
}
