// ignore_for_file: avoid_web_libraries_in_flutter

import 'package:http/http.dart' as http;
import 'http_client_stub.dart'
    if (dart.library.io) 'http_client_io.dart'
    if (dart.library.html) 'http_client_web.dart';

/// Custom HTTP client that handles SSL certificate verification
/// WARNING: Only use certificate bypass in development/testing
class CustomHttpClient {
  static http.Client? _client;

  /// Get or create HTTP client with custom SSL handling
  static http.Client getClient({bool bypassCertificate = false}) {
    _client ??= createClient(bypassCertificate: bypassCertificate);
    return _client!;
  }

  /// Close the client
  static void close() {
    _client?.close();
    _client = null;
  }

  /// Reset client (useful when switching between dev/prod)
  static void reset() {
    close();
  }
}
