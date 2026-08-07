import 'package:http/http.dart' as http;
import 'package:http/io_client.dart' as http_io;

/// An [http.BaseClient] that follows HTTP redirects while preserving the
/// request method and body.
///
/// Google Apps Script answers every `.../macros/s/.../exec` POST with a 302 to
/// `script.googleusercontent.com`. Following the redirect defaults to re-
/// issuing a GET, dropping the body, so `doPost(e)` never receives the
/// payload. This client turns off redirect following on the underlying
/// transport and re-issues each redirect manually, keeping writes working
/// against the real backend.
class RedirectPreservingClient extends http.BaseClient {
  RedirectPreservingClient(this._inner);

  final http.Client _inner;

  static const _maxRedirects = 5;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    var current = request;
    current.followRedirects = false;
    for (var i = 0; i < _maxRedirects; i++) {
      final response = await _inner.send(current);
      final location = response.headers['location'];
      final isRedirect =
          response.statusCode >= 300 &&
          response.statusCode < 400 &&
          location != null;
      if (!isRedirect) {
        return response;
      }
      await response.stream.drain();
      current = _reissue(current, location);
      current.followRedirects = false;
    }
    throw http.ClientException('Too many redirects');
  }

  http.BaseRequest _reissue(http.BaseRequest original, String location) {
    final next = http.Request(original.method, original.url.resolve(location));
    next.headers.addAll(original.headers);
    if (original is http.Request) {
      next.bodyBytes = original.bodyBytes;
    }
    return next;
  }

  @override
  void close() => _inner.close();
}

/// Builds the default HTTP client for the app, wired for Apps Script's
/// redirect behavior.
http.Client buildApiClient() {
  return RedirectPreservingClient(http_io.IOClient());
}
