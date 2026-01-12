import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/booking_models.dart';
import '../../services/api_service.dart';
import '../../services/auth_storage.dart';
import '../../api_config.dart';
import '../../providers/currency_provider.dart';

class Step7Payment extends StatefulWidget {
  final BookingDraft bookingDraft;
  final Function(BookingDraft) onUpdate;

  const Step7Payment({
    super.key,
    required this.bookingDraft,
    required this.onUpdate,
  });

  @override
  State<Step7Payment> createState() => _Step7PaymentState();
}

class _Step7PaymentState extends State<Step7Payment> {
  final _couponController = TextEditingController();
  final List<String> paymentMethods = ['Cash', 'Card', 'Online'];
  
  bool _isSubmitting = false;
  String? _bookingNumber;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    if (widget.bookingDraft.paymentMethod.isEmpty) {
      widget.bookingDraft.paymentMethod = 'Cash';
    }
    _couponController.text = widget.bookingDraft.couponCode ?? '';
  }

  @override
  void dispose() {
    _couponController.dispose();
    super.dispose();
  }

  Future<void> _confirmBooking() async {
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      // Check if user is logged in
      final isLoggedIn = await AuthStorage.isLoggedIn();
      if (!isLoggedIn) {
        setState(() {
          _errorMessage = 'Please login to create a booking';
          _isSubmitting = false;
        });
        return;
      }

      final services = widget.bookingDraft.selectedServices.map((service) {
        return {
          'service_id': service.id,
          'options': widget.bookingDraft.selectedOptions[service.id] ?? [],
        };
      }).toList();

      final dateFormat = DateFormat('yyyy-MM-dd');
      
      print('Creating booking with ApiService...');
      
      // Use ApiService.createBooking which handles authentication automatically
      final result = await ApiService.createBooking(
        services: services,
        bookingDate: widget.bookingDraft.preferredDate != null
            ? dateFormat.format(widget.bookingDraft.preferredDate!)
            : dateFormat.format(DateTime.now().add(const Duration(days: 1))),
        preferredTimeSlot: widget.bookingDraft.preferredTimeSlot,
        address: widget.bookingDraft.address,
        phone: widget.bookingDraft.phone,
        name: widget.bookingDraft.fullName,
        paymentMethod: widget.bookingDraft.paymentMethod,
        email: widget.bookingDraft.email.isNotEmpty ? widget.bookingDraft.email : null,
        floorLevel: widget.bookingDraft.floorLevel.isNotEmpty ? widget.bookingDraft.floorLevel : null,
        parkingAvailable: widget.bookingDraft.parkingAvailable.isNotEmpty ? widget.bookingDraft.parkingAvailable : null,
        frequency: widget.bookingDraft.frequency.isNotEmpty ? widget.bookingDraft.frequency : null,
        emergencyLevel: widget.bookingDraft.emergencyLevel.isNotEmpty ? widget.bookingDraft.emergencyLevel : null,
        serviceNotes: widget.bookingDraft.serviceNotes.isNotEmpty ? widget.bookingDraft.serviceNotes : null,
        couponCode: widget.bookingDraft.couponCode,
        servicePhotos: widget.bookingDraft.servicePhotos.isNotEmpty ? widget.bookingDraft.servicePhotos : null,
      );

      print('Booking created successfully: ${result['booking_number']}');
      
      setState(() {
        _bookingNumber = result['booking_number'] ?? 'BK-${DateTime.now().millisecondsSinceEpoch}';
        _isSubmitting = false;
      });
    } on Exception catch (e) {
      print('Booking error: $e');
      String errorMessage = e.toString().replaceFirst('Exception: ', '');
      
      // More user-friendly error messages
      if (errorMessage.contains('Cannot connect to server')) {
        errorMessage = 'Cannot connect to server.\n\nPlease check:\n• Your internet connection\n• Server is running at ${ApiConfig.baseUrl}';
      } else if (errorMessage.contains('timeout')) {
        errorMessage = 'Request timed out. Please try again.';
      } else if (errorMessage.contains('Failed to fetch')) {
        errorMessage = 'Network error. Please check your internet connection and try again.';
      }
      
      setState(() {
        _errorMessage = errorMessage;
        _isSubmitting = false;
      });
    } catch (e) {
      print('Unexpected error: $e');
      setState(() {
        _errorMessage = 'An unexpected error occurred: $e';
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_bookingNumber != null) {
      return _buildSuccessScreen();
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Payment Method',
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text('Choose how you\'d like to pay'),
        const SizedBox(height: 24),
        
        // Payment Methods
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.payment, color: Theme.of(context).primaryColor),
                    const SizedBox(width: 8),
                    const Text(
                      'Select Payment Method',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ...paymentMethods.map((method) {
                  final isSelected = widget.bookingDraft.paymentMethod == method;
                  IconData icon;
                  switch (method) {
                    case 'Cash':
                      icon = Icons.money;
                      break;
                    case 'Card':
                      icon = Icons.credit_card;
                      break;
                    case 'Online':
                      icon = Icons.account_balance_wallet;
                      break;
                    default:
                      icon = Icons.payment;
                  }

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: isSelected
                        ? Theme.of(context).primaryColor.withOpacity(0.1)
                        : null,
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          widget.bookingDraft.paymentMethod = method;
                          widget.onUpdate(widget.bookingDraft);
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Icon(
                              isSelected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
                              color: isSelected ? Theme.of(context).primaryColor : Colors.grey,
                            ),
                            const SizedBox(width: 16),
                            Icon(icon, color: isSelected ? Theme.of(context).primaryColor : Colors.grey[600]),
                            const SizedBox(width: 12),
                            Text(
                              method,
                              style: TextStyle(
                                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        
        // Coupon Code
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.local_offer, color: Theme.of(context).primaryColor),
                    const SizedBox(width: 8),
                    const Text(
                      'Coupon Code',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(width: 4),
                    Text('(optional)', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _couponController,
                  decoration: const InputDecoration(
                    labelText: 'Enter coupon code',
                    hintText: 'SAVE10',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.discount),
                  ),
                  onChanged: (value) {
                    widget.bookingDraft.couponCode = value.isNotEmpty ? value : null;
                    widget.onUpdate(widget.bookingDraft);
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        
        // Total Summary
        Card(
          color: Theme.of(context).primaryColor.withOpacity(0.1),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Amount',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Consumer<CurrencyProvider>(
                      builder: (context, currency, _) => Text(
                        currency.formatPrice(widget.bookingDraft.totalAmount),
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'You will pay via ${widget.bookingDraft.paymentMethod}',
                  style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        
        // Confirm Button
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _confirmBooking,
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).primaryColor,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: _isSubmitting
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.check_circle, size: 24),
                      SizedBox(width: 12),
                      Text(
                        'Confirm Booking',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
          ),
        ),
        
        if (_errorMessage != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.red.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error, color: Colors.red),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
            ),
          ),
        
        const SizedBox(height: 16),
        
        // Terms
        Text(
          'By confirming, you agree to our terms and conditions',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      ],
    );
  }

  Widget _buildSuccessScreen() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: Colors.green.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 60,
              ),
            ),
            const SizedBox(height: 32),
            const Text(
              'Booking Confirmed!',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Booking Number',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: Theme.of(context).primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _bookingNumber!,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).primaryColor,
                  letterSpacing: 2,
                ),
              ),
            ),
            const SizedBox(height: 32),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Icon(Icons.info_outline, color: Theme.of(context).primaryColor, size: 32),
                    const SizedBox(height: 12),
                    const Text(
                      'We\'ve sent you a confirmation via WhatsApp and email.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 15),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Our team will contact you shortly to confirm the details.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.of(context).popUntil((route) => route.isFirst);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Back to Home'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
