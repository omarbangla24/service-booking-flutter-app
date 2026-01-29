import 'package:http/http.dart' as http;

/// Stub implementation - should not be used
http.Client createClient({bool bypassCertificate = false}) {
  throw UnsupportedError('Cannot create HTTP client without dart:io or dart:html');
}
