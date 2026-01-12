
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
