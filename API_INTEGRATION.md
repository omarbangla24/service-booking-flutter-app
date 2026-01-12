# API Integration Guide

## Overview
This Flutter app is now fully integrated with the Laravel backend API. All endpoints from the comprehensive API documentation have been implemented.

## Files Created/Updated

### 1. **lib/services/api_service.dart**
Comprehensive API service class containing all API endpoints:
- Authentication APIs (register, login, logout, getCurrentUser)
- Customer APIs (getCustomerProfile)
- Service APIs (getServices, getServiceById)
- Staff APIs (getAvailableStaff, getStaffById, getStaffTransactions)
- Reservation APIs (getAvailableTimeSlots, getUserReservations, createReservation, cancelReservation)
- Booking APIs (getBookingServices, calculateBooking, uploadServicePhotos, createBooking, getBookingByNumber, cancelBooking, rescheduleBooking)
- System Settings APIs (getSettings, getCurrency, getBusinessHours)

### 2. **lib/services/auth_storage.dart**
Handles secure token and user data storage using SharedPreferences:
- Token management (save, get, clear)
- User data storage (userId, customerId, email, name)
- Helper methods (isLoggedIn, getAuthHeaders)

### 3. **lib/api_config.dart**
Enhanced configuration with:
- Base URL: `https://app.checksiteisonline.com`
- Timeout configuration
- Helper methods

## Usage Examples

### Authentication

```dart
// Register
try {
  final result = await ApiService.register(
    name: 'John Doe',
    email: 'john@example.com',
    password: 'password123',
    phone: '01712345678',
    address: 'Dhaka',
  );
  print('User ID: ${result['user_id']}');
} catch (e) {
  print('Registration failed: $e');
}

// Login
try {
  final result = await ApiService.login(
    email: 'john@example.com',
    password: 'password123',
  );
  // Token is automatically saved
  print('Token: ${result['token']}');
} catch (e) {
  print('Login failed: $e');
}

// Logout
await ApiService.logout();

// Check if logged in
bool isLoggedIn = await AuthStorage.isLoggedIn();
```

### Services

```dart
// Get all services (grouped by category)
try {
  final services = await ApiService.getServices();
  for (var category in services) {
    print('Category: ${category['category']}');
    for (var service in category['services']) {
      print('  - ${service['name']}: ${service['price']}');
    }
  }
} catch (e) {
  print('Error: $e');
}

// Get service by ID
final service = await ApiService.getServiceById(1);
print('Service: ${service['name']}, Points: ${service['points']}');

// Get booking services with options
final bookingServices = await ApiService.getBookingServices();
```

### Staff

```dart
// Get available staff for a date
final staff = await ApiService.getAvailableStaff(
  bookingDate: '2026-01-20',
);

// Get staff by ID
final staffMember = await ApiService.getStaffById(1);
```

### Reservations

```dart
// Get available time slots
final slots = await ApiService.getAvailableTimeSlots(
  serviceId: 1,
  bookingDate: '2026-01-20',
  staffId: 1,
);

for (var slot in slots) {
  print('${slot['start_time']} - ${slot['end_time']}');
}

// Get user reservations
final userId = await AuthStorage.getUserId();
final reservations = await ApiService.getUserReservations(userId!);

// Cancel reservation
await ApiService.cancelReservation(reservationId);
```

### Booking (All-in-One Flow)

```dart
// Calculate booking estimate
final estimate = await ApiService.calculateBooking(
  services: [
    {'service_id': 1, 'options': [1, 2]},
    {'service_id': 2, 'options': []},
  ],
  floorLevel: '3rd Floor',
);
print('Total: ${estimate['total_amount']}');
print('Duration: ${estimate['estimated_duration_formatted']}');

// Create booking
final booking = await ApiService.createBooking(
  services: [
    {'service_id': 1, 'options': [1, 2]},
  ],
  bookingDate: '2026-01-20',
  preferredTimeSlot: 'Morning',
  address: '123 Main Street, Dhaka',
  phone: '01712345678',
  name: 'John Doe',
  paymentMethod: 'Cash',
  email: 'john@example.com',
  floorLevel: 'Ground Floor',
  serviceNotes: 'Please call before arriving',
);
print('Booking Number: ${booking['booking_number']}');

// Get booking by number
final bookingDetails = await ApiService.getBookingByNumber('BK-ABC12345');

// Cancel booking
await ApiService.cancelBooking('BK-ABC12345');

// Reschedule booking
await ApiService.rescheduleBooking(
  bookingNumber: 'BK-ABC12345',
  newBookingDate: '2026-01-25',
  newTimeSlot: 'Evening',
);
```

### Settings

```dart
// Get all settings
final settings = await ApiService.getSettings();
print('Currency: ${settings['currency']}');
print('Opening: ${settings['opening_time']}');
print('Closing: ${settings['closing_time']}');

// Get currency only
final currency = await ApiService.getCurrency();
print('Symbol: ${currency['currency_symbol']}');

// Get business hours
final hours = await ApiService.getBusinessHours();
```

### Customer Profile

```dart
// Get customer profile
final customerId = await AuthStorage.getCustomerId();
final profile = await ApiService.getCustomerProfile(customerId!);
print('Name: ${profile['name']}');
print('Points: ${profile['points']}');
print('Active Reservations: ${profile['count_reservasi']}');
```

## Error Handling

All API methods throw exceptions on failure. Always wrap API calls in try-catch blocks:

```dart
try {
  final result = await ApiService.someMethod();
  // Handle success
} catch (e) {
  print('Error: $e');
  // Show error message to user
}
```

## Authentication Flow

1. User registers → User IDs saved automatically
2. User logs in → Token saved automatically
3. All authenticated requests → Token added to headers automatically
4. User logs out → All auth data cleared

## Token Management

The AuthStorage service automatically:
- Saves tokens on login
- Includes tokens in authenticated requests
- Clears tokens on logout
- Provides `isLoggedIn()` check

## Updated Screens

### Login Screen
- Changed from phone to email input
- Uses `ApiService.login()`
- Automatically saves token and user data

### Register Screen  
- Uses `ApiService.register()`
- Includes all required fields (name, email, password, phone, address)
- Returns to login screen after successful registration

### Main App (Service List)
- Uses `ApiService.getServices()`
- Handles grouped category data

## Next Steps

To complete the integration in other parts of your app:

1. **Booking Wizard** - Update to use `ApiService.createBooking()`
2. **Profile Screen** - Use `ApiService.getCustomerProfile()`
3. **Bookings List** - Use `ApiService.getUserReservations()`
4. **Settings** - Fetch and display currency from `ApiService.getSettings()`

## API Base URL

Currently set to: `https://app.checksiteisonline.com`

To change, edit `lib/api_config.dart`:

```dart
static const String baseUrl = 'https://your-new-domain.com';
```

## Testing

Test the API integration:

```dart
// In a debug screen or test file
Future<void> testApi() async {
  // Test registration
  await ApiService.register(
    name: 'Test User',
    email: 'test@example.com',
    password: 'password123',
    phone: '01712345678',
    address: 'Dhaka',
  );
  
  // Test login
  await ApiService.login(
    email: 'test@example.com',
    password: 'password123',
  );
  
  // Test services
  final services = await ApiService.getServices();
  print('Loaded ${services.length} service categories');
  
  // Test settings
  final settings = await ApiService.getSettings();
  print('Currency: ${settings['currency']}');
}
```

## Support

All 25+ API endpoints from the documentation are now available in `ApiService`. Refer to the inline documentation in `api_service.dart` for parameter details.
