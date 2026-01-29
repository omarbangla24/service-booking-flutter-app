# Payment Email Integration Guide

## Overview
This document explains how email is now integrated with PayPal payment responses, including transaction IDs and payment status tracking.

## Payment Response Structure

The PayPal payment response now includes email field:

```json
{
  "payment": {
    "method": "Card",
    "status": "paid",
    "transaction_id": "TXN-2026-001234",
    "subtotal": 110.00,
    "travel_fee": 5.00,
    "total": 115.00,
    "email": "customer@example.com"
  }
}
```

### Response Fields:
- **method** (String): Payment method used (e.g., "Card", "Cash", "Online")
- **status** (String): Payment status ("paid", "pending", "failed")
- **transaction_id** (String): Unique transaction identifier (e.g., "TXN-2026-001234")
- **subtotal** (Double): Service subtotal amount
- **travel_fee** (Double): Travel or delivery fee
- **total** (Double): Total amount paid
- **email** (String, nullable): Payer's email address (from PayPal or customer input)

## Implementation Details

### 1. PaymentResponse Model
Located in `lib/models/booking_models.dart`

```dart
class PaymentResponse {
  final String method;
  final String status;
  final String transactionId;
  final double subtotal;
  final double travelFee;
  final double total;
  final String? email;

  PaymentResponse({
    required this.method,
    required this.status,
    required this.transactionId,
    required this.subtotal,
    required this.travelFee,
    required this.total,
    this.email,
  });

  factory PaymentResponse.fromJson(Map<String, dynamic> json) {
    final payment = json['payment'] is Map ? json['payment'] : json;
    
    return PaymentResponse(
      method: payment['method']?.toString() ?? 'Unknown',
      status: payment['status']?.toString() ?? 'pending',
      transactionId: payment['transaction_id']?.toString() ?? payment['transactionId']?.toString() ?? '',
      subtotal: double.tryParse(payment['subtotal']?.toString() ?? '0') ?? 0.0,
      travelFee: double.tryParse(payment['travel_fee']?.toString() ?? '0') ?? 0.0,
      total: double.tryParse(payment['total']?.toString() ?? '0') ?? 0.0,
      email: payment['email']?.toString(),
    );
  }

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
}
```

### 2. Payment Screen Integration
Located in `lib/screens/steps/step7_payment.dart`

#### State Management:
```dart
PaymentResponse? _paymentResponse;
```

#### API Response Handling:
```dart
// Extract payment details from response
if (result is Map<String, dynamic>) {
  try {
    _paymentResponse = PaymentResponse.fromJson(result);
    print('Payment Response - Method: ${_paymentResponse?.method}, '
          'Status: ${_paymentResponse?.status}, '
          'Transaction ID: ${_paymentResponse?.transactionId}, '
          'Email: ${_paymentResponse?.email}');
  } catch (e) {
    print('Could not parse payment response: $e');
  }
}
```

#### Success Screen Display:
The confirmation screen displays payment details including:
- Transaction ID
- Payment Status (PAID/PENDING)
- Payer Email (if available)
- Total Amount

### 3. Payment Flow

1. **User enters customer information**
   - Full Name
   - Phone Number
   - Email (optional, used for PayPal)

2. **Payment method selection**
   - Cash
   - Online (PayPal)

3. **For Online Payments:**
   - User is prompted to enter PayPal email
   - System captures the email in `BookingDraft.email`

4. **Booking Creation:**
   ```dart
   final result = await ApiService.createBooking(
     // ... other parameters
     email: widget.bookingDraft.email.isNotEmpty
         ? widget.bookingDraft.email
         : null,
     // ... rest of parameters
   );
   ```

5. **API Response Processing:**
   - Payment response is parsed into `PaymentResponse` object
   - Email is extracted from API response
   - Transaction ID is captured
   - Payment status is stored

6. **Success Confirmation:**
   - Booking number is displayed
   - For Online payments, PayPal details are shown:
     - Transaction ID
     - Payment Status
     - Payer Email
     - Total Amount

## Payment Status Values

- **paid**: Payment successfully received
- **pending**: Payment is awaiting verification
- **failed**: Payment transaction failed

## Email Handling

### Sources of Email:

1. **From BookingDraft (Customer Input):**
   - User enters PayPal email in step 7
   - Stored in `BookingDraft.email`
   - Sent to API in `email` field

2. **From API Response:**
   - API returns email in payment object
   - Captured in `PaymentResponse.email`
   - Displayed in confirmation screen

### Display Logic:

```dart
// Show API response email if available
if (_paymentResponse != null && _paymentResponse!.email != null) {
  // Display from PaymentResponse
} else if (widget.bookingDraft.email.isNotEmpty) {
  // Display from BookingDraft
}
```

## API Integration

### Endpoint: POST /api/booking/create

**Request:**
```json
{
  "services": [...],
  "booking_date": "2026-01-17",
  "preferred_time_slot": "Morning",
  "address": "Customer Address",
  "phone": "+880123456789",
  "name": "Customer Name",
  "payment_method": "Online",
  "email": "customer@paypal.com",
  "floor_level": "2",
  "parking_available": "Yes"
}
```

**Response (Success 200/201):**
```json
{
  "booking_number": "BK-12345",
  "payment": {
    "method": "Card",
    "status": "paid",
    "transaction_id": "TXN-2026-001234",
    "subtotal": 110.00,
    "travel_fee": 5.00,
    "total": 115.00,
    "email": "customer@paypal.com"
  }
}
```

## Usage Example

```dart
// In your payment confirmation screen
if (_paymentResponse != null) {
  print('Transaction: ${_paymentResponse!.transactionId}');
  print('Status: ${_paymentResponse!.status}');
  print('Email: ${_paymentResponse!.email}');
  print('Amount: ${_paymentResponse!.total} TK');
  
  // Send to backend
  await sendPaymentConfirmation(
    transactionId: _paymentResponse!.transactionId,
    email: _paymentResponse!.email,
    amount: _paymentResponse!.total,
  );
}
```

## Troubleshooting

### Email Not Displaying in Confirmation:
1. Check API response contains `email` field
2. Verify `PaymentResponse.fromJson()` parsing
3. Check `_paymentResponse` is not null

### Transaction ID Missing:
1. Ensure API endpoint returns `transaction_id`
2. Verify field name matches (snake_case vs camelCase)
3. Check for typos in parsing logic

### Payment Status Shows Pending:
1. Verify API returns correct status value
2. Check with payment processor if transaction is complete
3. May require manual verification

## Testing Checklist

- [ ] PayPal email input field appears for Online payments
- [ ] Email is sent to API endpoint
- [ ] Payment response contains email field
- [ ] Transaction ID is captured and displayed
- [ ] Payment status shows correctly (PAID/PENDING)
- [ ] Confirmation screen displays all payment details
- [ ] Email is visible in confirmation card

## Backend Requirements

Ensure your Laravel API endpoint includes in response:
```json
{
  "payment": {
    "method": "Card|Cash|Online",
    "status": "paid|pending|failed",
    "transaction_id": "TXN-XXXX-XXXXX",
    "subtotal": 0.00,
    "travel_fee": 0.00,
    "total": 0.00,
    "email": "customer@example.com"
  }
}
```

## Future Enhancements

1. Email verification workflow
2. Payment receipt generation
3. Email delivery confirmation
4. PayPal webhook integration
5. Payment retry mechanism
