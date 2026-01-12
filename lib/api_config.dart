/// API Configuration for Aara Service App
/// Base URL for all API endpoints
class ApiConfig {
  /// Production base URL
  static const String baseUrl = 'https://app.checksiteisonline.com';
  
  /// API timeout duration
  static const Duration timeout = Duration(seconds: 30);
  
  /// API version (if needed for future versioning)
  static const String apiVersion = 'v1';
  
  /// Helper method to build full API URL
  static String getApiUrl(String endpoint) {
    return '$baseUrl$endpoint';
  }
}
