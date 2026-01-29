import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:http/io_client.dart';

/// IO (Mobile/Desktop) implementation with SSL bypass support
http.Client createClient({bool bypassCertificate = false}) {
  if (bypassCertificate) {
    // Create HTTP client that bypasses SSL certificate verification
    // WARNING: Only use this in development!
    final ioClient = HttpClient()
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;

    return IOClient(ioClient);
  } else {
    // Use default HTTP client with proper SSL verification
    return http.Client();
  }
}
