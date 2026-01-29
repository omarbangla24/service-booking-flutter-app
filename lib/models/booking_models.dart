
class ServiceOption {
  final int id;
  final String name;
  final String value;
  final double priceModifier;
  final int durationModifier; // in minutes

  ServiceOption({
    required this.id,
    required this.name,
    required this.value,
    required this.priceModifier,
    required this.durationModifier,
  });

  factory ServiceOption.fromJson(Map<String, dynamic> json) {
    return ServiceOption(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      name: json['name']?.toString() ?? '',
      value: json['value']?.toString() ?? '',
      priceModifier: double.tryParse(json['price_modifier']?.toString() ?? '0') ?? 0.0,
      durationModifier: int.tryParse(json['duration_modifier']?.toString() ?? '0') ?? 0,
    );
  }
}

class ServiceOptionGroup {
  final String name;
  final List<ServiceOption> values;

  ServiceOptionGroup({
    required this.name,
    required this.values,
  });

  factory ServiceOptionGroup.fromJson(Map<String, dynamic> json) {
    List<ServiceOption> options = [];
    if (json['values'] is List) {
      options = (json['values'] as List)
          .map((v) => ServiceOption.fromJson(v as Map<String, dynamic>))
          .toList();
    }
    return ServiceOptionGroup(
      name: json['name']?.toString() ?? '',
      values: options,
    );
  }
}

class Service {
  final int id;
  final String name;
  final String category;
  final String description;
  final double price;
  final String? photoUrl;
  final String duration; // "HH:MM:SS"
  final List<ServiceOptionGroup> options;

  Service({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.price,
    this.photoUrl,
    required this.duration,
    this.options = const [],
  });

  /// Extract price variants from description (e.g., "Small: €30, Large: €35")
  List<Map<String, dynamic>> extractPriceVariants() {
    final regex = RegExp(r'([A-Za-z0-9/\s]+):\s*[€$£৳]\s*(\d+(?:\.\d{1,2})?)');
    final matches = regex.allMatches(description);
    
    List<Map<String, dynamic>> variants = [];
    for (var match in matches) {
      final name = match.group(1)?.trim() ?? '';
      final priceStr = match.group(2) ?? '0';
      final price = double.tryParse(priceStr) ?? 0.0;
      
      if (name.isNotEmpty) {
        variants.add({'name': name, 'price': price});
      }
    }
    return variants;
  }

  /// Check if service has price variants in description
  bool hasPriceVariants() {
    return extractPriceVariants().isNotEmpty;
  }

  static String? _buildPhotoUrl(String? photo) {
    if (photo == null || photo.isEmpty) return null;
    
    // If already a full URL, return as-is
    if (photo.startsWith('http://') || photo.startsWith('https://')) {
      return photo;
    }
    
    // Use the correct image path as per the server structure
    return 'https://app.checksiteisonline.com/img/DataService/$photo';
  }

  factory Service.fromJson(Map<String, dynamic> json) {
    final photoRaw = json['photo']?.toString() ?? json['image']?.toString() ?? json['image_url']?.toString();
    
    List<ServiceOptionGroup> optionGroups = [];
    if (json['options'] is List) {
      optionGroups = (json['options'] as List)
          .map((o) => ServiceOptionGroup.fromJson(o as Map<String, dynamic>))
          .toList();
    }
    
    return Service(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      name: json['name']?.toString() ?? json['title']?.toString() ?? 'Unknown Service',
      category: json['category']?.toString() ?? 'Uncategorized',
      description: json['description']?.toString() ?? '',
      price: double.tryParse(json['price']?.toString() ?? json['base_price']?.toString() ?? '0') ?? 0.0,
      photoUrl: _buildPhotoUrl(photoRaw),
      duration: json['duration']?.toString() ?? json['base_duration']?.toString() ?? '00:00:00',
      options: optionGroups,
    );
  }
}

/// Payment Response Model
/// Represents the payment details returned from the API
class PaymentResponse {
  final String method; // e.g., "Card", "Cash", "Online"
  final String status; // e.g., "paid", "pending"
  final String transactionId; // e.g., "TXN-2026-001234"
  final double subtotal;
  final double travelFee;
  final double total;
  final String? email; // Payer's email (from PayPal or user input)

  PaymentResponse({
    required this.method,
    required this.status,
    required this.transactionId,
    required this.subtotal,
    required this.travelFee,
    required this.total,
    this.email,
  });

  /// Create PaymentResponse from API response JSON
  factory PaymentResponse.fromJson(Map<String, dynamic> json) {
    // Handle nested payment object or flat structure
    final payment = json['payment'] is Map ? json['payment'] : json;
    
    // Parse amounts with proper fallbacks
    final subtotalValue = payment['subtotal'] ?? payment['sub_total'] ?? 0;
    final travelFeeValue = payment['travel_fee'] ?? payment['travelFee'] ?? 0;
    final totalValue = payment['total'] ?? payment['total_amount'] ?? 0;
    
    return PaymentResponse(
      method: payment['method']?.toString() ?? 'Unknown',
      status: payment['status']?.toString() ?? 'pending',
      transactionId: payment['transaction_id']?.toString() ?? 
                     payment['transactionId']?.toString() ?? 
                     payment['txn_id']?.toString() ?? 
                     '',
      subtotal: double.tryParse(subtotalValue.toString()) ?? 0.0,
      travelFee: double.tryParse(travelFeeValue.toString()) ?? 0.0,
      total: double.tryParse(totalValue.toString()) ?? 0.0,
      email: payment['email']?.toString(),
    );
  }

  /// Convert to JSON
  Map<String, dynamic> toJson() {
    return {
      'payment': {
        'method': method,
        'status': status,
        'transaction_id': transactionId,
        'subtotal': subtotal,
        'travel_fee': travelFee,
        'total': total,
        if (email != null) 'email': email,
      }
    };
  }

  PaymentResponse copyWith({
    String? method,
    String? status,
    String? transactionId,
    double? subtotal,
    double? travelFee,
    double? total,
    String? email,
  }) {
    return PaymentResponse(
      method: method ?? this.method,
      status: status ?? this.status,
      transactionId: transactionId ?? this.transactionId,
      subtotal: subtotal ?? this.subtotal,
      travelFee: travelFee ?? this.travelFee,
      total: total ?? this.total,
      email: email ?? this.email,
    );
  }
}

class BookingDraft {
  List<Service> selectedServices = [];
  Map<int, List<int>> selectedOptions = {}; // serviceId -> List<optionId>
  List<String> servicePhotos = [];
  
  // Location
  String address = '';
  String floorLevel = '';
  String parkingAvailable = 'No'; // "Yes" or "No"

  // Appointment
  DateTime? preferredDate;
  String preferredTimeSlot = ''; // Morning, Mid-day, Evening
  String frequency = 'One-time'; 

  // Customer
  String fullName = '';
  String phone = '';
  String email = '';

  // Online payment (PayPal) payer email
  String paypalEmail = '';

  // Payment
  String paymentMethod = 'Cash'; // Cash, Card, Online
  String? couponCode;
  
  // Additional
  String emergencyLevel = 'Normal';
  String serviceNotes = '';
  
  // Price calculation
  double subtotal = 0;
  double travelFee = 0;
  double totalAmount = 0;
  int estimatedDurationMinutes = 0;
  
  double get totalEstimate {
    return selectedServices.fold(0, (sum, service) => sum + service.price);
  }
}
