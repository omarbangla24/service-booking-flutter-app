import 'package:http/http.dart' as http;

/// Web implementation - SSL is handled by the browser
http.Client createClient({bool bypassCertificate = false}) {
  // On web, SSL certificate validation is handled by the browser
  // We cannot bypass it, so we just return a standard client
  return http.Client();
}
