import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// Configurable mock HTTP client for tests.
///
/// The handler returns a map that can contain:
/// - `statusCode`: int (default 200)
/// - `data`: value encoded as JSON body
/// - `body`: raw string body (overrides data)
/// - `headers`: extra response headers (e.g. `location`)
/// - `throw`: an Object to throw (simulates network failure)
/// - `delay`: a [Duration] to wait before responding
class MockClient extends http.BaseClient {
  final Map<String, dynamic> Function(http.BaseRequest) handler;

  MockClient(this.handler);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    final responseData = handler(request);
    if (responseData.containsKey('throw')) {
      throw responseData['throw'] as Object;
    }
    final delay = responseData['delay'] as Duration?;
    if (delay != null) {
      await Future<void>.delayed(delay);
    }
    final statusCode = responseData['statusCode'] as int? ?? 200;
    final body =
        responseData['body'] as String? ?? jsonEncode(responseData['data']);
    final extraHeaders = responseData['headers'] as Map<String, String>? ?? {};
    return http.StreamedResponse(
      Stream.fromIterable([utf8.encode(body)]),
      statusCode,
      headers: {'content-type': 'application/json', ...extraHeaders},
    );
  }
}
