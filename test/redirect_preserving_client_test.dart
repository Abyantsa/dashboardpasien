import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:dashboard_pasien/services/redirect_preserving_client.dart';

import 'helpers/mock_client.dart';

void main() {
  group('RedirectPreservingClient', () {
    test('re-POSTs the body to the redirect target', () async {
      final seen = <http.BaseRequest>[];
      final inner = MockClient((request) {
        seen.add(request);
        if (request.url.path == '/exec') {
          return {
            'statusCode': 302,
            'headers': {'location': 'https://usercontent.example/result'},
          };
        }
        return {
          'data': {'ok': true},
        };
      });
      final client = RedirectPreservingClient(inner);

      final response = await client.post(
        Uri.parse('https://script.example.com/exec'),
        headers: {'Content-Type': 'application/json'},
        body: '{"name":"Budi"}',
      );

      expect(response.statusCode, equals(200));
      expect(seen, hasLength(2));
      final redirected = seen[1] as http.Request;
      expect(redirected.url.host, equals('usercontent.example'));
      expect(redirected.url.path, equals('/result'));
      expect(redirected.method, equals('POST'));
      expect(redirected.body, equals('{"name":"Budi"}'));
    });

    test('returns non-redirect responses untouched', () async {
      final inner = MockClient((request) {
        return {
          'data': {'ok': true},
        };
      });
      final client = RedirectPreservingClient(inner);

      final response = await client.get(Uri.parse('https://example.com/api'));

      expect(response.statusCode, equals(200));
      expect(response.body, isNotEmpty);
    });

    test('throws when redirects never terminate', () async {
      final inner = MockClient((request) {
        return {
          'statusCode': 302,
          'headers': {'location': 'https://example.com/loop'},
        };
      });
      final client = RedirectPreservingClient(inner);

      await expectLater(
        client.get(Uri.parse('https://example.com/start')),
        throwsA(isA<http.ClientException>()),
      );
    });
  });
}
