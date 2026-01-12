import 'dart:convert';
import 'package:http/http.dart' as http;
import '../api_config.dart';
import 'auth_storage.dart';

/// Comprehensive API service for Aara Service app
/// Based on Laravel backend API documentation
class ApiService {
  // ==================== AUTHENTICATION APIs ====================

  /// Register a new customer account
  /// POST /api/auth/register
  static Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    required String address,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/auth/register'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'name': name,
        'email': email,
        'password': password,
        'phone': phone,
        'address': address,
      }),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Registration failed: ${response.body}');
    }
  }

  /// Login with email and password
  /// POST /api/auth
  static Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/auth'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
      }),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      // Save token and user data
      await AuthStorage.saveLoginData(
        token: data['token'],
        userId: data['user_id'],
        customerId: data['id_customers'],
        email: email,
      );
      return data;
    } else {
      throw Exception('Login failed: ${response.body}');
    }
  }

  /// Get current authenticated user
  /// GET /api/auth/token
  static Future<Map<String, dynamic>> getCurrentUser() async {
    final headers = await AuthStorage.getAuthHeaders();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/auth/token'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get current user: ${response.body}');
    }
  }

  /// Logout and revoke token
  /// POST /api/auth/logout
  static Future<void> logout() async {
    final headers = await AuthStorage.getAuthHeaders();
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/auth/logout'),
      headers: headers,
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      await AuthStorage.clearAuth();
    } else {
      throw Exception('Logout failed: ${response.body}');
    }
  }

  // ==================== CUSTOMER APIs ====================

  /// Get customer profile with reservation count
  /// GET /api/customers/{id}
  static Future<Map<String, dynamic>> getCustomerProfile(int customerId) async {
    final headers = await AuthStorage.getAuthHeaders();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/customers/$customerId'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to get customer profile: ${response.body}');
    }
  }

  // ==================== SERVICE APIs ====================

  /// Get all services grouped by category
  /// GET /api/services
  static Future<List<dynamic>> getServices() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/services'),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      
      // Handle different response structures
      if (data is List) {
        return data;
      } else if (data is Map) {
        // If it's a map, check if it has a 'data' key
        if (data.containsKey('data') && data['data'] is List) {
          return data['data'];
        }
        // If it's a single service wrapped in a map, wrap it in a list
        return [data];
      }
      
      return [];
    } else {
      throw Exception('Failed to load services: ${response.body}');
    }
  }

  /// Get service by ID with points
  /// GET /api/services/{id}
  static Future<Map<String, dynamic>> getServiceById(int serviceId) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/services/$serviceId'),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load service: ${response.body}');
    }
  }

  // ==================== STAFF APIs ====================

  /// Get available staff for a specific date
  /// GET /api/staff?booking_date=YYYY-MM-DD
  static Future<List<dynamic>> getAvailableStaff({String? bookingDate}) async {
    String url = '${ApiConfig.baseUrl}/api/staff';
    if (bookingDate != null) {
      url += '?booking_date=$bookingDate';
    }

    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load staff: ${response.body}');
    }
  }

  /// Get staff by ID
  /// GET /api/staff/{id}
  static Future<Map<String, dynamic>> getStaffById(int staffId) async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/staff/$staffId'),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load staff: ${response.body}');
    }
  }

  /// Get staff transactions (requires auth)
  /// GET /api/staff/transactions
  static Future<List<dynamic>> getStaffTransactions() async {
    final headers = await AuthStorage.getAuthHeaders();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/staff/transactions'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load staff transactions: ${response.body}');
    }
  }

  // ==================== RESERVATION APIs ====================

  /// Get available time slots for booking
  /// GET /api/reservations/available
  static Future<List<dynamic>> getAvailableTimeSlots({
    required int serviceId,
    required String bookingDate,
    required int staffId,
  }) async {
    final response = await http.get(
      Uri.parse(
        '${ApiConfig.baseUrl}/api/reservations/available?id_layanan=$serviceId&booking_date=$bookingDate&id_staff=$staffId',
      ),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load time slots: ${response.body}');
    }
  }

  /// Get user's active reservations
  /// GET /api/reservations/{user_id}
  static Future<List<dynamic>> getUserReservations(int userId) async {
    final headers = await AuthStorage.getAuthHeaders();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/reservations/$userId'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load reservations: ${response.body}');
    }
  }

  /// Get reservation by ID (ticket details)
  /// GET /api/reservations/ticket/{id}
  static Future<Map<String, dynamic>> getReservationById(int reservationId) async {
    final headers = await AuthStorage.getAuthHeaders();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/reservations/ticket/$reservationId'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load reservation: ${response.body}');
    }
  }

  /// Get reservation history
  /// GET /api/reservations/history/{user_id}
  static Future<List<dynamic>> getReservationHistory(int userId) async {
    final headers = await AuthStorage.getAuthHeaders();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/reservations/history/$userId'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load reservation history: ${response.body}');
    }
  }

  /// Create new reservation (legacy)
  /// POST /api/reservations/store
  static Future<Map<String, dynamic>> createReservation({
    required int serviceId,
    required String bookingDate,
    required String startTime,
    required int staffId,
    required int customerId,
    required String address,
    required String phone,
  }) async {
    final headers = await AuthStorage.getAuthHeaders();
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/reservations/store'),
      headers: headers,
      body: jsonEncode({
        'id_layanan': serviceId,
        'tanggal_pemesanan': bookingDate,
        'jam_mulai': startTime,
        'id_staff': staffId,
        'id_customers': customerId,
        'address': address,
        'phone': phone,
      }),
    );

    if (response.statusCode == 201 || response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to create reservation: ${response.body}');
    }
  }

  /// Cancel reservation
  /// PUT /api/reservations/cancel/{id}
  static Future<Map<String, dynamic>> cancelReservation(int reservationId) async {
    final headers = await AuthStorage.getAuthHeaders();
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/api/reservations/cancel/$reservationId'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to cancel reservation: ${response.body}');
    }
  }

  // ==================== BOOKING APIs (All-in-One) ====================

  /// Get services with customization options
  /// GET /api/booking/services
  static Future<List<dynamic>> getBookingServices() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/booking/services'),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load booking services: ${response.body}');
    }
  }

  /// Calculate booking estimate
  /// POST /api/booking/calculate
  static Future<Map<String, dynamic>> calculateBooking({
    required List<Map<String, dynamic>> services,
    String? floorLevel,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/api/booking/calculate'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'services': services,
        if (floorLevel != null) 'floor_level': floorLevel,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to calculate booking: ${response.body}');
    }
  }

  /// Upload service photos
  /// POST /api/booking/photos
  static Future<Map<String, dynamic>> uploadServicePhotos(List<String> photoPaths) async {
    final headers = await AuthStorage.getAuthHeaders();
    headers.remove('Content-Type'); // multipart/form-data will be set automatically

    final request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConfig.baseUrl}/api/booking/photos'),
    );
    request.headers.addAll(headers);

    for (var path in photoPaths) {
      request.files.add(await http.MultipartFile.fromPath('photos[]', path));
    }

    final streamedResponse = await request.send();
    final response = await http.Response.fromStream(streamedResponse);

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to upload photos: ${response.body}');
    }
  }

  /// Create complete booking
  /// POST /api/booking/create
  static Future<Map<String, dynamic>> createBooking({
    required List<Map<String, dynamic>> services,
    required String bookingDate,
    required String preferredTimeSlot,
    required String address,
    required String phone,
    required String name,
    required String paymentMethod,
    String? email,
    String? floorLevel,
    String? parkingAvailable,
    String? frequency,
    String? emergencyLevel,
    String? serviceNotes,
    int? staffId,
    String? couponCode,
    List<String>? servicePhotos,
  }) async {
    try {
      final headers = await AuthStorage.getAuthHeaders();
      
      final bookingData = {
        'services': services,
        'booking_date': bookingDate,
        'preferred_time_slot': preferredTimeSlot,
        'address': address,
        'phone': phone,
        'name': name,
        'payment_method': paymentMethod,
        if (email != null) 'email': email,
        if (floorLevel != null) 'floor_level': floorLevel,
        if (parkingAvailable != null) 'parking_available': parkingAvailable,
        if (frequency != null) 'frequency': frequency,
        if (emergencyLevel != null) 'emergency_level': emergencyLevel,
        if (serviceNotes != null) 'service_notes': serviceNotes,
        if (staffId != null) 'staff_id': staffId,
        if (couponCode != null) 'coupon_code': couponCode,
        if (servicePhotos != null) 'service_photos': servicePhotos,
      };
      
      print('Booking data: ${jsonEncode(bookingData)}');
      print('Headers: $headers');
      
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/api/booking/create'),
        headers: headers,
        body: jsonEncode(bookingData),
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Request timeout. Please check your internet connection.');
        },
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 201 || response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Server error (${response.statusCode}): ${response.body}');
      }
    } catch (e) {
      print('Error in createBooking: $e');
      if (e.toString().contains('Failed host lookup') || 
          e.toString().contains('Failed to fetch')) {
        throw Exception('Cannot connect to server. Please check your internet connection.');
      }
      rethrow;
    }
  }

  /// Get booking by booking number
  /// GET /api/booking/{bookingNumber}
  static Future<Map<String, dynamic>> getBookingByNumber(String bookingNumber) async {
    final headers = await AuthStorage.getAuthHeaders();
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/booking/$bookingNumber'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load booking: ${response.body}');
    }
  }

  /// Cancel booking by booking number
  /// PUT /api/booking/{bookingNumber}/cancel
  static Future<Map<String, dynamic>> cancelBooking(String bookingNumber) async {
    final headers = await AuthStorage.getAuthHeaders();
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/api/booking/$bookingNumber/cancel'),
      headers: headers,
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to cancel booking: ${response.body}');
    }
  }

  /// Reschedule booking
  /// PUT /api/booking/{bookingNumber}/reschedule
  static Future<Map<String, dynamic>> rescheduleBooking({
    required String bookingNumber,
    required String newBookingDate,
    required String newTimeSlot,
  }) async {
    final headers = await AuthStorage.getAuthHeaders();
    final response = await http.put(
      Uri.parse('${ApiConfig.baseUrl}/api/booking/$bookingNumber/reschedule'),
      headers: headers,
      body: jsonEncode({
        'booking_date': newBookingDate,
        'preferred_time_slot': newTimeSlot,
      }),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to reschedule booking: ${response.body}');
    }
  }

  // ==================== SYSTEM SETTINGS APIs ====================

  /// Get all system settings
  /// GET /api/settings
  static Future<Map<String, dynamic>> getSettings() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/settings'),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load settings: ${response.body}');
    }
  }

  /// Get currency only
  /// GET /api/settings/currency
  static Future<Map<String, dynamic>> getCurrency() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/settings/currency'),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load currency: ${response.body}');
    }
  }

  /// Get business hours
  /// GET /api/settings/business-hours
  static Future<Map<String, dynamic>> getBusinessHours() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/settings/business-hours'),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load business hours: ${response.body}');
    }
  }
}
