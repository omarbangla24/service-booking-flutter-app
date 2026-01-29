import 'package:shared_preferences/shared_preferences.dart';

/// Service for managing authentication tokens and user data
class AuthStorage {
  static const String _tokenKey = 'auth_token';
  static const String _userIdKey = 'user_id';
  static const String _customerIdKey = 'id_customers';
  static const String _userEmailKey = 'user_email';
  static const String _userNameKey = 'user_name';
  static const String _userPhoneKey = 'user_phone';
  static const String _userAddressKey = 'user_address';
  static const String _languageKey = 'app_locale';
  static const String _loginTimestampKey = 'login_timestamp';
  static const String _paymentMethodKey = 'preferred_payment_method';
  static const String _rememberMeKey = 'remember_me';
  static const String _savedEmailKey = 'saved_email';
  static const String _savedPasswordKey = 'saved_password';
  static const String _paypalEmailKey = 'paypal_email';
  
  // Login validity period: 1 year in milliseconds
  static const int _loginValidityDuration = 365 * 24 * 60 * 60 * 1000;



  /// Save authentication token
  static Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tokenKey, token);
  }

  /// Get authentication token
  static Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_tokenKey);
  }

  /// Save user ID
  static Future<void> saveUserId(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_userIdKey, userId);
  }

  /// Get user ID
  static Future<int?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_userIdKey);
  }

  /// Save customer ID
  static Future<void> saveCustomerId(int customerId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_customerIdKey, customerId);
  }

  /// Get customer ID
  static Future<int?> getCustomerId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_customerIdKey);
  }

  /// Save user email
  static Future<void> saveUserEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userEmailKey, email);
  }

  /// Get user email
  static Future<String?> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userEmailKey);
  }

  /// Save user name
  static Future<void> saveUserName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userNameKey, name);
  }

  /// Get user name
  static Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey);
  }

  /// Save user phone
  static Future<void> saveUserPhone(String phone) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userPhoneKey, phone);
  }

  /// Get user phone
  static Future<String?> getUserPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userPhoneKey);
  }

  /// Save user address
  static Future<void> saveUserAddress(String address) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_userAddressKey, address);
  }

  /// Get user address
  static Future<String?> getUserAddress() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userAddressKey);
  }

  /// Save complete login response
  static Future<void> saveLoginData({
    required String token,
    required int userId,
    required int customerId,
    String? email,
    String? name,
    String? phone,
    String? address,
  }) async {
    await saveToken(token);
    await saveUserId(userId);
    await saveCustomerId(customerId);
    if (email != null) await saveUserEmail(email);
    if (name != null) await saveUserName(name);
    if (phone != null) await saveUserPhone(phone);
    if (address != null) await saveUserAddress(address);
    
    // Save login timestamp for 1-year persistence
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_loginTimestampKey, DateTime.now().millisecondsSinceEpoch);
  }

  /// Check if user is logged in and session is still valid (within 1 year)
  static Future<bool> isLoggedIn() async {
    final token = await getToken();
    if (token == null || token.isEmpty) return false;
    
    // Check if login has expired (1 year)
    final prefs = await SharedPreferences.getInstance();
    final loginTimestamp = prefs.getInt(_loginTimestampKey);
    
    if (loginTimestamp == null) {
      // Old login without timestamp, consider it valid but save current timestamp
      await prefs.setInt(_loginTimestampKey, DateTime.now().millisecondsSinceEpoch);
      return true;
    }
    
    final currentTime = DateTime.now().millisecondsSinceEpoch;
    final timeDifference = currentTime - loginTimestamp;
    
    // If more than 1 year has passed, auto-logout
    if (timeDifference > _loginValidityDuration) {
      await clearAuth();
      return false;
    }
    
    return true;
  }

  /// Clear all authentication data (logout)
  static Future<void> clearAuth() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_tokenKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_customerIdKey);
    await prefs.remove(_userEmailKey);
    await prefs.remove(_userNameKey);
    await prefs.remove(_userPhoneKey);
    await prefs.remove(_userAddressKey);
    await prefs.remove(_loginTimestampKey);
    // Note: We keep payment method saved even after logout
  }

  /// Get authorization header
  static Future<Map<String, String>> getAuthHeaders({
    bool includeContentType = false,
  }) async {
    final token = await getToken();
    final prefs = await SharedPreferences.getInstance();
    final locale = prefs.getString(_languageKey) ?? 'en';
    return {
      if (includeContentType) 'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
      'Accept-Language': locale,
    };
  }

  /// Save selected app locale (eg. 'en' or 'de')
  static Future<void> saveLocale(String locale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_languageKey, locale);
  }

  static Future<String?> getSavedLocale() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_languageKey);
  }

  /// Save preferred payment method (Cash, PayPal, etc.)
  static Future<void> savePaymentMethod(String paymentMethod) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_paymentMethodKey, paymentMethod);
  }

  /// Get saved payment method
  static Future<String?> getSavedPaymentMethod() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_paymentMethodKey);
  }

  /// Clear saved payment method
  static Future<void> clearPaymentMethod() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_paymentMethodKey);
  }

  // ============ Remember Me Functionality ============

  /// Save Remember Me preference
  static Future<void> saveRememberMe(bool remember) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_rememberMeKey, remember);
  }

  /// Get Remember Me preference
  static Future<bool> getRememberMe() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_rememberMeKey) ?? false;
  }

  /// Save login credentials (only if Remember Me is checked)
  static Future<void> saveCredentials({
    required String email,
    required String password,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_savedEmailKey, email);
    await prefs.setString(_savedPasswordKey, password);
  }

  /// Get saved email
  static Future<String?> getSavedEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_savedEmailKey);
  }

  /// Get saved password
  static Future<String?> getSavedPassword() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_savedPasswordKey);
  }

  /// Clear saved credentials
  static Future<void> clearCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_savedEmailKey);
    await prefs.remove(_savedPasswordKey);
    await prefs.remove(_rememberMeKey);
  }

  // ============ PayPal Email Storage ============

  /// Save PayPal email for future payments
  static Future<void> savePayPalEmail(String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_paypalEmailKey, email);
  }

  /// Get saved PayPal email
  static Future<String?> getPayPalEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_paypalEmailKey);
  }

  /// Clear PayPal email
  static Future<void> clearPayPalEmail() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_paypalEmailKey);
  }
}
