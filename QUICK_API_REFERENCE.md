# Quick API Reference

## 🚀 Quick Start

```dart
import 'package:aaraservice/services/api_service.dart';
import 'package:aaraservice/services/auth_storage.dart';
```

## 📋 Common API Calls

### Authentication
```dart
// Register
await ApiService.register(
  name: 'John Doe',
  email: 'john@example.com',
  password: 'password123',
  phone: '01712345678',
  address: 'Dhaka',
);

// Login (token saved automatically)
await ApiService.login(
  email: 'john@example.com',
  password: 'password123',
);

// Check if logged in
bool loggedIn = await AuthStorage.isLoggedIn();

// Logout
await ApiService.logout();
```

### Services
```dart
// Get all services
final services = await ApiService.getServices();

// Get booking services with options
final bookingServices = await ApiService.getBookingServices();

// Get service details
final service = await ApiService.getServiceById(1);
```

### Booking Flow
```dart
// 1. Calculate estimate
final estimate = await ApiService.calculateBooking(
  services: [{'service_id': 1, 'options': [1, 2]}],
  floorLevel: '3rd Floor',
);

// 2. Create booking
final booking = await ApiService.createBooking(
  services: [{'service_id': 1, 'options': [1, 2]}],
  bookingDate: '2026-01-20',
  preferredTimeSlot: 'Morning',
  address: '123 Main St',
  phone: '01712345678',
  name: 'John Doe',
  paymentMethod: 'Cash',
);

// 3. Get booking details
final details = await ApiService.getBookingByNumber(
  booking['booking_number']
);
```

### User Reservations
```dart
// Get active reservations
final userId = await AuthStorage.getUserId();
final reservations = await ApiService.getUserReservations(userId!);

// Get reservation history
final history = await ApiService.getReservationHistory(userId);

// Cancel reservation
await ApiService.cancelReservation(reservationId);
```

### Staff & Time Slots
```dart
// Get available staff
final staff = await ApiService.getAvailableStaff(
  bookingDate: '2026-01-20',
);

// Get available time slots
final slots = await ApiService.getAvailableTimeSlots(
  serviceId: 1,
  bookingDate: '2026-01-20',
  staffId: 1,
);
```

### System Settings
```dart
// Get all settings
final settings = await ApiService.getSettings();

// Get currency
final currency = await ApiService.getCurrency();

// Get business hours
final hours = await ApiService.getBusinessHours();
```

### Customer Profile
```dart
// Get profile
final customerId = await AuthStorage.getCustomerId();
final profile = await ApiService.getCustomerProfile(customerId!);
```

## 🔐 Auth Storage Helpers

```dart
// Get token
String? token = await AuthStorage.getToken();

// Get user data
int? userId = await AuthStorage.getUserId();
int? customerId = await AuthStorage.getCustomerId();
String? email = await AuthStorage.getUserEmail();
String? name = await AuthStorage.getUserName();

// Get auth headers (includes token automatically)
Map<String, String> headers = await AuthStorage.getAuthHeaders();

// Clear all auth data
await AuthStorage.clearAuth();
```

## ⚠️ Error Handling Pattern

Always use try-catch:

```dart
try {
  final result = await ApiService.someMethod();
  // Handle success
} catch (e) {
  // Handle error
  print('Error: $e');
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text('Error: $e')),
  );
}
```

## 🎯 API Endpoints Summary

| Category | Endpoint | Method | Auth Required |
|----------|----------|--------|---------------|
| **Auth** |
| Register | `/api/auth/register` | POST | ❌ |
| Login | `/api/auth` | POST | ❌ |
| Get User | `/api/auth/token` | GET | ✅ |
| Logout | `/api/auth/logout` | POST | ✅ |
| **Services** |
| Get All | `/api/services` | GET | ❌ |
| Get By ID | `/api/services/{id}` | GET | ❌ |
| Booking Services | `/api/booking/services` | GET | ❌ |
| **Staff** |
| Get Available | `/api/staff` | GET | ❌ |
| Get By ID | `/api/staff/{id}` | GET | ❌ |
| **Reservations** |
| Available Slots | `/api/reservations/available` | GET | ❌ |
| User Reservations | `/api/reservations/{userId}` | GET | ✅ |
| History | `/api/reservations/history/{userId}` | GET | ✅ |
| Create | `/api/reservations/store` | POST | ✅ |
| Cancel | `/api/reservations/cancel/{id}` | PUT | ✅ |
| **Booking** |
| Calculate | `/api/booking/calculate` | POST | ❌ |
| Create | `/api/booking/create` | POST | ✅ |
| Get Details | `/api/booking/{number}` | GET | ✅ |
| Cancel | `/api/booking/{number}/cancel` | PUT | ✅ |
| Reschedule | `/api/booking/{number}/reschedule` | PUT | ✅ |
| **Settings** |
| Get All | `/api/settings` | GET | ❌ |
| Currency | `/api/settings/currency` | GET | ❌ |
| Business Hours | `/api/settings/business-hours` | GET | ❌ |
| **Customer** |
| Get Profile | `/api/customers/{id}` | GET | ✅ |

## 📝 Data Models

### Service
```dart
{
  "id": 1,
  "name": "House Cleaning",
  "category": "Cleaning Services",
  "price": 1500,
  "duration": "02:00:00",
  "photo": "cleaning.jpg"
}
```

### Booking
```dart
{
  "booking_number": "BK-ABC12345",
  "booking_date": "2026-01-20",
  "status": "verification",
  "total_amount": 2400,
  "address": "123 Main St",
  "phone": "01712345678"
}
```

### Customer
```dart
{
  "id": 1,
  "name": "John Doe",
  "email": "john@example.com",
  "phone": "01712345678",
  "points": 150,
  "count_reservasi": 5
}
```

## 🔄 Status Values

### Booking Status
- `verification` - Pending verification
- `upcoming` - Confirmed, upcoming
- `processing` - In progress
- `completed` - Finished
- `cancelled` - Cancelled

### Payment Status
- `pending` - Not paid
- `paid` - Payment completed

### Time Slots
- `Morning` - 9:00 AM - 12:00 PM
- `Mid-day` - 12:00 PM - 3:00 PM
- `Evening` - 3:00 PM - 6:00 PM

## 🌐 Base URL

**Production:** `https://app.checksiteisonline.com`

Change in [api_config.dart](lib/api_config.dart)

## 📦 Dependencies

Required in `pubspec.yaml`:
- `http: ^1.2.0` ✅ (already added)
- `shared_preferences: ^2.2.2` ✅ (already added)

## 🎨 Widget Example

```dart
class BookingScreen extends StatefulWidget {
  @override
  State<BookingScreen> createState() => _BookingScreenState();
}

class _BookingScreenState extends State<BookingScreen> {
  bool _isLoading = false;
  List<dynamic> _services = [];

  @override
  void initState() {
    super.initState();
    _loadServices();
  }

  Future<void> _loadServices() async {
    setState(() => _isLoading = true);
    try {
      final services = await ApiService.getBookingServices();
      setState(() {
        _services = services;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error loading services: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Center(child: CircularProgressIndicator());
    }
    
    return ListView.builder(
      itemCount: _services.length,
      itemBuilder: (context, index) {
        final category = _services[index];
        return ExpansionTile(
          title: Text(category['category']),
          children: (category['services'] as List).map((service) {
            return ListTile(
              title: Text(service['name']),
              subtitle: Text('Price: ${service['base_price']}'),
              onTap: () {
                // Handle service selection
              },
            );
          }).toList(),
        );
      },
    );
  }
}
```
