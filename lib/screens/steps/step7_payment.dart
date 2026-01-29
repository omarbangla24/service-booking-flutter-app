import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/booking_models.dart';
import '../../services/api_service.dart';
import '../../services/auth_storage.dart';
import '../../services/analytics_logger.dart';
import '../../api_config.dart';
import '../../providers/currency_provider.dart';
import '../booking_management_screen.dart';
import '../payments/paypal_approval_screen.dart';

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
  final List<String> paymentMethods = ['Cash', 'PayPal'];
  final Map<String, String> _paymentMethodKeys = {
    'Cash': 'cash',
    'PayPal': 'paypal',
  };

  bool _isSubmitting = false;
  String? _bookingNumber;
  PaymentResponse? _paymentResponse;
  String? _errorMessage;
  String? _reservationId;
  String? _pendingBookingNumber;
  String? _paypalOrderId;
  bool _canRetryPayPal = false;
  bool get _shouldShowSuccessScreen => _bookingNumber != null;

  // Try to pick the booking number from various possible API response shapes.
  String? _extractBookingNumber(dynamic payload) {
    if (payload == null) return null;
    if (payload is String && payload.isNotEmpty) return payload;
    if (payload is num) return payload.toString();
    if (payload is Map) {
      // Common top-level keys
      for (final key in [
        'booking_number',
        'bookingNumber',
        'booking_no',
        'bookingNo',
        'booking_id',
        'bookingId',
        'id',
        'reference',
        'reference_no',
        'referenceNo',
      ]) {
        final value = payload[key];
        if (value is String && value.isNotEmpty) return value;
        if (value is num) return value.toString();
      }

      // Nested shapes
      for (final key in ['booking', 'data', 'result']) {
        final nested = _extractBookingNumber(payload[key]);
        if (nested != null && nested.isNotEmpty) return nested;
      }
    }
    if (payload is List && payload.isNotEmpty) {
      return _extractBookingNumber(payload.first);
    }
    return null;
  }

  String? _extractReservationId(dynamic payload) {
    if (payload == null) return null;
    if (payload is String && payload.trim().isNotEmpty) {
      return payload.trim();
    }
    if (payload is num) {
      final text = payload.toString();
      if (text.isNotEmpty) return text;
    }
    if (payload is Map) {
      for (final key in [
        'reservation_id',
        'reservationId',
        'reservation_uuid',
        'reservationUuid',
        'reservation_reference',
        'reservationReference',
        'booking_reference',
        'bookingReference',
        'reservation',
        'data',
        'result',
        'id',
      ]) {
        final candidate = _extractReservationId(payload[key]);
        if (candidate != null) return candidate;
      }
    }
    if (payload is List) {
      for (final entry in payload) {
        final candidate = _extractReservationId(entry);
        if (candidate != null) return candidate;
      }
    }
    return null;
  }

  void _syncPaymentResponse(dynamic result) {
    try {
      final parsed = PaymentResponse.fromJson(result);
      final liveTotal = _computeLiveTotal();
      var normalized = parsed;
      if (parsed.total == 0 || parsed.subtotal == 0) {
        normalized = PaymentResponse(
          method: parsed.method,
          status: parsed.status,
          transactionId: parsed.transactionId,
          subtotal: parsed.subtotal > 0
              ? parsed.subtotal
              : (widget.bookingDraft.subtotal > 0
                  ? widget.bookingDraft.subtotal
                  : liveTotal),
          travelFee: parsed.travelFee > 0
              ? parsed.travelFee
              : widget.bookingDraft.travelFee,
          total: parsed.total > 0
              ? parsed.total
              : (widget.bookingDraft.totalAmount > 0
                  ? widget.bookingDraft.totalAmount
                  : liveTotal),
          email: parsed.email,
        );
      }
      _paymentResponse = normalized;
    } catch (_) {
      // Ignore parse failures.
    }
  }

  String _formatError(String raw) {
    var message = raw.replaceFirst('Exception: ', '');
    
    // Network connectivity errors
    if (message.contains('Cannot connect to server') || 
        message.toLowerCase().contains('failed host lookup') ||
        message.toLowerCase().contains('socketexception')) {
      return tr('error.cannot_connect', args: [ApiConfig.baseUrl]);
    }
    
    // Timeout errors
    if (message.toLowerCase().contains('timeout')) {
      return tr('error.timeout');
    }
    
    // Network/fetch errors
    if (message.contains('Failed to fetch') || 
        message.toLowerCase().contains('network error')) {
      return tr('error.network');
    }
    
    // HTTP status code errors
    if (message.contains('401') || message.toLowerCase().contains('unauthorized')) {
      return tr('error.session_expired');
    }
    
    if (message.contains('403') || message.toLowerCase().contains('forbidden')) {
      return tr('error.session_expired');
    }
    
    if (message.contains('404') || message.toLowerCase().contains('not found')) {
      return tr('error.service_unavailable');
    }
    
    if (message.contains('422') || message.toLowerCase().contains('validation')) {
      return tr('error.validation_error');
    }
    
    if (message.contains('429') || message.toLowerCase().contains('too many requests')) {
      return tr('error.server_busy');
    }
    
    if (message.contains('500') || message.contains('502') || message.contains('503') || 
        message.toLowerCase().contains('internal server error') ||
        message.toLowerCase().contains('bad gateway') ||
        message.toLowerCase().contains('service unavailable')) {
      return tr('error.server_error');
    }
    
    // Booking-specific errors
    if (message.toLowerCase().contains('booking') && 
        (message.toLowerCase().contains('conflict') || 
         message.toLowerCase().contains('already exists'))) {
      return tr('error.booking_conflict');
    }
    
    if (message.toLowerCase().contains('coupon') || 
        message.toLowerCase().contains('promo code')) {
      return tr('error.invalid_coupon');
    }
    
    if (message.toLowerCase().contains('maximum') && 
        message.toLowerCase().contains('booking')) {
      return tr('error.max_bookings_reached');
    }
    
    // Payment errors
    if (message.toLowerCase().contains('payment') && 
        message.toLowerCase().contains('failed')) {
      return tr('error.payment_failed');
    }
    
    // Validation errors
    if (message.toLowerCase().contains('required') || 
        message.toLowerCase().contains('invalid') ||
        message.toLowerCase().contains('missing')) {
      return tr('error.invalid_data');
    }
    
    // Generic booking failure
    if (message.toLowerCase().contains('booking') && 
        message.toLowerCase().contains('failed')) {
      return tr('error.booking_failed');
    }
    
    // If no specific pattern matched, return a generic error with the original message
    // but make it more user-friendly
    if (message.length > 100) {
      // Truncate very long error messages
      return tr('error.server_error');
    }
    
    return tr('error.unexpected', args: [message]);
  }

  String _stringFromMap(Map<String, dynamic> data, List<String> keys) {
    for (final key in keys) {
      if (!data.containsKey(key)) continue;
      final value = data[key];
      if (value == null) continue;
      if (value is String && value.isNotEmpty) return value;
      if (value is num) return value.toString();
    }
    return '';
  }

  void _showToast(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<bool> _handlePayPalPayment(String reservationId) async {
    try {
      final currencyProvider =
          Provider.of<CurrencyProvider>(context, listen: false);
      final rawCreateResponse =
          await ApiService.createPayPalOrder(reservationId: reservationId);
      final createResponse = rawCreateResponse['data'] is Map<String, dynamic>
          ? Map<String, dynamic>.from(rawCreateResponse['data'])
          : rawCreateResponse;

      final approvalUrl = _stringFromMap(
        createResponse,
        ['approval_url', 'approvalUrl', 'approvalUri'],
      );
      final orderId = _stringFromMap(
        createResponse,
        ['order_id', 'orderId', 'id', 'token'],
      );
      final currency = _stringFromMap(
        createResponse,
        ['currency', 'currency_code', 'currencyCode'],
      );
      final amount = _stringFromMap(
        createResponse,
        ['amount', 'value', 'total'],
      );

      if (approvalUrl.isEmpty || orderId.isEmpty) {
        final message = tr('payment.paypal_link_missing');
        setState(() {
          _errorMessage = message;
          _canRetryPayPal = true;
        });
        _showToast(message);
        return false;
      }

      final displayCurrency =
          currency.isNotEmpty ? currency : currencyProvider.currency;
      final displayAmount = amount.isNotEmpty
          ? amount
          : _displayTotalAmount().toStringAsFixed(2);

      AnalyticsLogger.logPayPalOrder(
        reservationId: reservationId,
        orderId: orderId,
        stage: 'create',
      );

      if (!mounted) return false;
      final approvedOrderId = await _launchPayPalApproval(
        approvalUrl: approvalUrl,
        fallbackOrderId: orderId,
        amount: displayAmount,
        currency: displayCurrency,
      );

      if (approvedOrderId == null) {
        setState(() {
          _errorMessage = tr('payment.paypal_cancelled');
          _canRetryPayPal = true;
        });
        return false;
      }

      final rawCaptureResponse = await ApiService.capturePayPalOrder(
        reservationId: reservationId,
        orderId: approvedOrderId,
      );
      final captureResponse =
          rawCaptureResponse['data'] is Map<String, dynamic>
              ? Map<String, dynamic>.from(rawCaptureResponse['data'])
              : rawCaptureResponse;

      final captureStatus = _stringFromMap(captureResponse, ['status'])
          .toUpperCase();
      if (captureStatus != 'COMPLETED') {
        final message = captureResponse['message']?.toString() ??
            tr('payment.paypal_cancelled');
        setState(() {
          _errorMessage = message;
          _canRetryPayPal = true;
        });
        AnalyticsLogger.logPayPalOrder(
          reservationId: reservationId,
          orderId: approvedOrderId,
          stage: 'capture_failed',
        );
        return false;
      }

      final reservationStatus =
          _stringFromMap(captureResponse, ['reservation_status']);
      final payerEmail =
          _stringFromMap(captureResponse, ['payer_email', 'email']);

      AnalyticsLogger.logPayPalOrder(
        reservationId: reservationId,
        orderId: approvedOrderId,
        stage: 'capture',
      );

      setState(() {
        _paypalOrderId = approvedOrderId;
        _paymentResponse = (_paymentResponse != null)
            ? _paymentResponse!.copyWith(
                status: reservationStatus.isNotEmpty
                    ? reservationStatus
                    : captureStatus.toLowerCase(),
                transactionId: approvedOrderId,
                email: payerEmail.isNotEmpty
                    ? payerEmail
                    : _paymentResponse!.email,
              )
            : PaymentResponse(
                method: 'Online',
                status: reservationStatus.isNotEmpty
                    ? reservationStatus
                    : captureStatus.toLowerCase(),
                transactionId: approvedOrderId,
                subtotal: _displaySubtotalAmount(),
                travelFee: _displayTravelFee(),
                total: _displayTotalAmount(),
                email: payerEmail.isNotEmpty ? payerEmail : null,
              );
        _canRetryPayPal = false;
      });

      return true;
    } catch (e) {
      final formatted = _formatError(e.toString());
      setState(() {
        _errorMessage = formatted;
        _canRetryPayPal = true;
      });
      return false;
    }
  }

  Future<String?> _launchPayPalApproval({
    required String approvalUrl,
    required String fallbackOrderId,
    required String amount,
    required String currency,
  }) async {
    final uri = Uri.parse(approvalUrl);
    if (kIsWeb) {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
        webOnlyWindowName: 'paypal',
      );
      if (!launched) {
        _showToast(tr('payment.paypal_launch_failed'));
        return null;
      }
      if (!mounted) return null;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text(tr('payment.paypal_checkout_title')),
          content: Text(
            tr('payment.paypal_manual_message', args: [currency, amount]),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(tr('button.cancel')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(tr('payment.paypal_authorized')),
            ),
          ],
        ),
      );
      return (confirmed ?? false) ? fallbackOrderId : null;
    }

    final host = Uri.parse(ApiConfig.baseUrl).host;
    return Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => PayPalApprovalScreen(
          approvalUrl: approvalUrl,
          fallbackOrderId: fallbackOrderId,
          trustedReturnHost: host,
          amount: amount,
          currency: currency,
        ),
      ),
    );
  }

  Future<void> _retryPayPalPayment() async {
    if (_reservationId == null) return;
    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
      _canRetryPayPal = false;
    });
    final success = await _handlePayPalPayment(_reservationId!);
    if (success) {
      setState(() {
        _bookingNumber = _pendingBookingNumber;
        _pendingBookingNumber = null;
        _isSubmitting = false;
      });
    } else {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  Future<void> _cancelPendingReservation() async {
    if (_reservationId == null) return;
    setState(() {
      _isSubmitting = true;
    });
    try {
      await ApiService.cancelReservation(_reservationId!);
      _showToast(tr('booking.reservation_cancelled'));
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const BookingManagementScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      setState(() {
        _isSubmitting = false;
      });
      _showToast(_formatError(e.toString()));
    }
  }

  @override
  void initState() {
    super.initState();
    _loadSavedPaymentMethod();
    _couponController.text = widget.bookingDraft.couponCode ?? '';
  }

  /// Load saved payment method from storage
  Future<void> _loadSavedPaymentMethod() async {
    final savedMethod = await AuthStorage.getSavedPaymentMethod();
    if (mounted) {
      setState(() {
        if (savedMethod != null && savedMethod.isNotEmpty) {
          widget.bookingDraft.paymentMethod = savedMethod;
        } else if (widget.bookingDraft.paymentMethod.isEmpty) {
          widget.bookingDraft.paymentMethod = 'Cash';
        }
      });
    }
  }


  double _computeBaseServicesTotal() {
    return widget.bookingDraft.selectedServices.fold(
      0,
      (sum, service) => sum + service.price,
    );
  }

  List<ServiceOption> _selectedOptionsForService(Service service) {
    final selectedOptionIds =
        widget.bookingDraft.selectedOptions[service.id] ?? const <int>[];
    if (selectedOptionIds.isEmpty) return const <ServiceOption>[];

    final selected = <ServiceOption>[];
    for (final optionGroup in service.options) {
      for (final option in optionGroup.values) {
        if (selectedOptionIds.contains(option.id)) {
          selected.add(option);
        }
      }
    }
    return selected;
  }

  double _computeSelectedAddonsTotal() {
    double total = 0;
    for (final service in widget.bookingDraft.selectedServices) {
      for (final option in _selectedOptionsForService(service)) {
        total += option.priceModifier;
      }
    }
    return total;
  }

  double _displayTotalAmount() {
    final baseTotal = _computeBaseServicesTotal();
    final addonsTotal = _computeSelectedAddonsTotal();
    final travelFee = _displayTravelFee();
    final localTotal = baseTotal + addonsTotal + travelFee;
    final liveTotal = _computeLiveTotal();
    final hasAddons = addonsTotal > 0.0001;
    final hasCoupon = (widget.bookingDraft.couponCode ?? '').trim().isNotEmpty;

    final serverTotal = _paymentResponse?.total ?? 0;
    if (_paymentResponse != null && serverTotal > 0) {
      // Use locally computed total if server ignored add-ons
      final expectedMinimum = baseTotal + travelFee;
      if (!hasCoupon && hasAddons && serverTotal <= expectedMinimum + 0.0001) {
        return localTotal;
      }
      return serverTotal;
    }

    final draftTotal = widget.bookingDraft.totalAmount;
    if (draftTotal > 0) {
      final combinedDraftTotal = draftTotal + travelFee;
      // If Step 6 missed add-ons, prefer the freshly computed value
      if (combinedDraftTotal + 0.001 < localTotal) {
        return localTotal;
      }
      return combinedDraftTotal;
    }
    return localTotal > 0 ? localTotal : liveTotal;
  }

  double _displayTravelFee() {
    final fee = _paymentResponse?.travelFee ?? widget.bookingDraft.travelFee;
    return fee;
  }

  double _displaySubtotalAmount() {
    final total = _displayTotalAmount();
    final travelFee = _displayTravelFee();
    final computed = total - travelFee;
    if (computed > 0) return computed;

    // Fallback to whatever we have.
    final fallback = _paymentResponse?.subtotal ?? widget.bookingDraft.subtotal;
    return fallback > 0 ? fallback : _computeLiveTotal();
  }

  double _computeLiveTotal() {
    double total = 0;

    for (var service in widget.bookingDraft.selectedServices) {
      total += service.price;

      final selectedOptionIds =
          widget.bookingDraft.selectedOptions[service.id] ?? [];

      for (var optionGroup in service.options) {
        for (var option in optionGroup.values) {
          if (selectedOptionIds.contains(option.id)) {
            total += option.priceModifier;
          }
        }
      }
    }

    // No travel fee currently
    return total;
  }

  String _formatCurrency(double amount) {
    final currency = Provider.of<CurrencyProvider>(context, listen: false);
    return currency.formatPrice(amount);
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
      _canRetryPayPal = false;
    });

    try {
      // Check if required customer information is provided
      if (widget.bookingDraft.fullName.isEmpty ||
          widget.bookingDraft.phone.isEmpty) {
        setState(() {
          _errorMessage = tr('error.provide_name_phone');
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

      // Require login for checkout
      final isLoggedIn = await AuthStorage.isLoggedIn();

      if (!isLoggedIn) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = tr('error.login_required');
        });
        return;
      }

      // Use authenticated booking endpoint only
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
        email: widget.bookingDraft.email.isNotEmpty
            ? widget.bookingDraft.email
            : null,
        floorLevel: widget.bookingDraft.floorLevel.isNotEmpty
            ? widget.bookingDraft.floorLevel
            : null,
        parkingAvailable: widget.bookingDraft.parkingAvailable.isNotEmpty
            ? widget.bookingDraft.parkingAvailable
            : null,
        frequency: widget.bookingDraft.frequency.isNotEmpty
            ? widget.bookingDraft.frequency
            : null,
        emergencyLevel: widget.bookingDraft.emergencyLevel.isNotEmpty
            ? widget.bookingDraft.emergencyLevel
            : null,
        serviceNotes: widget.bookingDraft.serviceNotes.isNotEmpty
            ? widget.bookingDraft.serviceNotes
            : null,
        couponCode: widget.bookingDraft.couponCode,
        servicePhotos: widget.bookingDraft.servicePhotos.isNotEmpty
            ? widget.bookingDraft.servicePhotos
            : null,
      );

      _reservationId = _extractReservationId(result);
      _pendingBookingNumber =
          _extractBookingNumber(result) ??
              'BK-${DateTime.now().millisecondsSinceEpoch}';
      _syncPaymentResponse(result);

      final isPayPal = widget.bookingDraft.paymentMethod == 'PayPal';
      if (isPayPal) {
        if (_reservationId == null) {
          setState(() {
            _errorMessage = tr(
              'error.unexpected',
              args: ['Missing reservation reference for PayPal.'],
            );
            _isSubmitting = false;
            _canRetryPayPal = true;
          });
          return;
        }

        final payPalSuccess = await _handlePayPalPayment(_reservationId!);
        if (!payPalSuccess) {
          setState(() {
            _isSubmitting = false;
          });
          return;
        }
      }

      setState(() {
        _bookingNumber = _pendingBookingNumber;
        _pendingBookingNumber = null;
        _isSubmitting = false;
      });
    } on Exception catch (e) {
      setState(() {
        _errorMessage = _formatError(e.toString());
        _isSubmitting = false;
        if (widget.bookingDraft.paymentMethod == 'Online' &&
            _reservationId != null) {
          _canRetryPayPal = true;
        }
      });
    } catch (e) {
      setState(() {
        _errorMessage = tr('error.unexpected', args: [e.toString()]);
        _isSubmitting = false;
        if (widget.bookingDraft.paymentMethod == 'Online' &&
            _reservationId != null) {
          _canRetryPayPal = true;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final baseServicesTotal = _computeBaseServicesTotal();
    final addonsTotal = _computeSelectedAddonsTotal();

    if (_shouldShowSuccessScreen) {
      return _buildSuccessScreen();
    }

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          tr('payment.title'),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(tr('payment.subtitle')),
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
                    Text(
                      tr('payment.select_method'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ...paymentMethods.map((method) {
                  final isSelected =
                      widget.bookingDraft.paymentMethod == method;
                  IconData icon;
                  String description = '';
                  switch (method) {
                    case 'Cash':
                      icon = Icons.money;
                      description = tr('payment.method.cash.description');
                      break;
                    case 'Online':
                      icon = Icons.account_balance_wallet;
                      description = tr('payment.method.online.description');
                      break;
                    default:
                      icon = Icons.payment;
                  }

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: isSelected
                        ? Theme.of(
                            context,
                          ).primaryColor.withAlpha((0.1 * 255).round())
                        : null,
                    child: InkWell(
                      onTap: () async {
                        setState(() {
                          widget.bookingDraft.paymentMethod = method;
                          widget.onUpdate(widget.bookingDraft);
                        });
                        // Save payment method for future use
                        await AuthStorage.savePaymentMethod(method);
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  isSelected
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_unchecked,
                                  color: isSelected
                                      ? Theme.of(context).primaryColor
                                      : Colors.grey,
                                ),
                                const SizedBox(width: 16),
                                Icon(
                                  icon,
                                  color: isSelected
                                      ? Theme.of(context).primaryColor
                                      : Colors.grey[600],
                                  size: 24,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tr(
                                          'payment.method.${_paymentMethodKeys[method] ?? method.toLowerCase()}.label',
                                        ),
                                        style: TextStyle(
                                          fontWeight: isSelected
                                              ? FontWeight.bold
                                              : FontWeight.normal,
                                          fontSize: 16,
                                        ),
                                      ),
                                      if (description.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          description,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey[600],
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ],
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

        const SizedBox(height: 8),

        // Coupon Code
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.local_offer,
                      color: Theme.of(context).primaryColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      tr('coupon.title'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      tr('optional'),
                      style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _couponController,
                    decoration: InputDecoration(
                      labelText: tr('coupon.enter'),
                      hintText: tr('coupon.hint'),
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.discount),
                    ),
                  onChanged: (value) {
                    widget.bookingDraft.couponCode = value.isNotEmpty
                        ? value
                        : null;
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
          color: Theme.of(context).primaryColor.withAlpha((0.1 * 255).round()),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                            Text(
                              tr('total_amount'),
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                    Consumer<CurrencyProvider>(
                      builder: (context, currency, _) => Text(
                        currency.formatPrice(_displayTotalAmount()),
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
                if (addonsTotal > 0) ...[
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('services.service_total'),
                        style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                      ),
                      Text(
                        _formatCurrency(baseServicesTotal),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('payment.addons'),
                        style: TextStyle(fontSize: 13, color: Colors.grey[700]),
                      ),
                      Text(
                        '+${_formatCurrency(addonsTotal)}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Text(
                  tr('payment.you_will_pay', args: [widget.bookingDraft.paymentMethod]),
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
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.check_circle, size: 24),
                      const SizedBox(width: 12),
                      Text(
                        tr('booking.confirm'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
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
                color: Colors.red.withAlpha((0.1 * 255).round()),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Colors.red.withAlpha((0.3 * 255).round()),
                ),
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

        if (_canRetryPayPal &&
            widget.bookingDraft.paymentMethod == 'Online' &&
            _reservationId != null &&
            !_shouldShowSuccessScreen)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed:
                        _isSubmitting ? null : () => _retryPayPalPayment(),
                    child: Text(tr('payment.try_again')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextButton(
                    onPressed: _isSubmitting
                        ? null
                        : () => _cancelPendingReservation(),
                    child: Text(tr('payment.cancel_booking_action')),
                  ),
                ),
              ],
            ),
          ),

        const SizedBox(height: 16),

        // Terms
        Text(
          tr('booking.terms'),
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
      ],
    );
  }

  Widget _buildSuccessScreen() {
    final baseTotal = _computeBaseServicesTotal();
    final addonsTotal = _computeSelectedAddonsTotal();
    final displayTotal = _displayTotalAmount();
    final displaySubtotal = _displaySubtotalAmount();
    final displayTravelFee = _displayTravelFee();

    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.green.withAlpha((0.1 * 255).round()),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check_circle,
                        color: Colors.green,
                        size: 60,
                      ),
                    ),
                    const SizedBox(height: 32),
                    Text(
                      tr('booking.confirmed'),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      tr('booking.number'),
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Theme.of(
                          context,
                        ).primaryColor.withAlpha((0.1 * 255).round()),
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
                    const SizedBox(height: 24),

                    // Payment Details Card (Always show for Online payments with API response)
                    if (widget.bookingDraft.paymentMethod == 'Online' &&
                        _paymentResponse != null)
                      Card(
                        elevation: 2,
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color:
                                  _paymentResponse!.status.toLowerCase() ==
                                      'paid'
                                  ? Colors.green.withAlpha((0.3 * 255).round())
                                  : Colors.orange.withAlpha(
                                      (0.3 * 255).round(),
                                    ),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.receipt_long,
                                      color: Theme.of(context).primaryColor,
                                      size: 24,
                                    ),
                                    const SizedBox(width: 12),
                                        Text(
                                          tr('payment.details_title'),
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                // Transaction ID display (show PayPal email here when available)
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Theme.of(context).primaryColor
                                        .withAlpha((0.05 * 255).round()),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        tr('payment.transaction_id'),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[600],
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                        Text(
                                        _paypalOrderId ??
                                          (((_paymentResponse?.transactionId ?? '')
                                                .isNotEmpty)
                                              ? _paymentResponse!
                                                .transactionId
                                              : (((_paymentResponse?.email ?? '')
                                                    .isNotEmpty)
                                                ? _paymentResponse!
                                                  .email!
                                                : 'Processing...')),
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context).primaryColor,
                                          letterSpacing: 0.5,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Divider(color: Colors.grey[300]),
                                const SizedBox(height: 16),
                                // Status and Amount in Row
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            tr('payment.status'),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600],
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            children: [
                                              Icon(
                                                _paymentResponse!.status
                                                            .toLowerCase() ==
                                                        'paid'
                                                    ? Icons.check_circle
                                                    : Icons.schedule,
                                                color:
                                                    _paymentResponse!.status
                                                            .toLowerCase() ==
                                                        'paid'
                                                    ? Colors.green
                                                    : Colors.orange,
                                                size: 18,
                                              ),
                                              const SizedBox(width: 6),
                                              Text(
                                                _paymentResponse!.status
                                                    .toUpperCase(),
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: FontWeight.bold,
                                                  color:
                                                      _paymentResponse!.status
                                                              .toLowerCase() ==
                                                          'paid'
                                                      ? Colors.green
                                                      : Colors.orange,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            tr('payment.total_amount'),
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600],
                                              fontWeight: FontWeight.w500,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Text(
                                            _formatCurrency(displayTotal),
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                              color: Theme.of(
                                                context,
                                              ).primaryColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                Divider(color: Colors.grey[300]),
                                const SizedBox(height: 16),
                                // Payment Breakdown
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      tr('payment.subtotal'),
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: Colors.grey[700],
                                      ),
                                    ),
                                    Text(
                                      _formatCurrency(displaySubtotal),
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: displaySubtotal > 0
                                            ? Colors.black
                                            : Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                                if (displayTravelFee > 0)
                                  const SizedBox(height: 8),
                                if (displayTravelFee > 0)
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        tr('payment.travel_fee'),
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                      Text(
                                        _formatCurrency(displayTravelFee),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                // Payer Email if available
                                if (_paymentResponse!.email != null &&
                                    _paymentResponse!.email!.isNotEmpty) ...[
                                  const SizedBox(height: 16),
                                  Divider(color: Colors.grey[300]),
                                  const SizedBox(height: 16),
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.email_outlined,
                                        size: 16,
                                        color: Colors.grey[600],
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              tr('payment.payer_email'),
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: Colors.grey[600],
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              _paymentResponse!.email!,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Icon(
                              Icons.info_outline,
                              color: Theme.of(context).primaryColor,
                              size: 32,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              tr('booking.confirmation_sent'),
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 15),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              tr('booking.contact_soon'),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Amount Summary Card
                    Card(
                      color: Colors.blue[50],
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.receipt,
                                  color: Colors.blue[700],
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  tr('booking.summary'),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            // Use PaymentResponse amount if available, else BookingDraft
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  tr('payment.subtotal'),
                                  style: TextStyle(fontSize: 13),
                                ),
                                Text(
                                  _formatCurrency(displaySubtotal),
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            if (displayTravelFee > 0) const SizedBox(height: 8),
                            if (displayTravelFee > 0)
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    tr('payment.travel_fee'),
                                    style: TextStyle(fontSize: 13),
                                  ),
                                  Text(
                                    _formatCurrency(displayTravelFee),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            if (addonsTotal > 0) const SizedBox(height: 8),
                            if (addonsTotal > 0)
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    tr('payment.addons'),
                                    style: TextStyle(fontSize: 13),
                                  ),
                                  Text(
                                    _formatCurrency(addonsTotal),
                                    style: const TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            const SizedBox(height: 12),
                            Divider(color: Colors.blue[300]),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  tr('total_amount'),
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  _formatCurrency(displayTotal),
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.blue[700],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  tr('payment.method_label'),
                                  style: TextStyle(fontSize: 13),
                                ),
                                Text(
                                  widget.bookingDraft.paymentMethod,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            if (_paymentResponse?.status != null)
                              const SizedBox(height: 8),
                            if (_paymentResponse?.status != null)
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    tr('payment.status'),
                                    style: TextStyle(fontSize: 13),
                                  ),
                                  Row(
                                    children: [
                                      Icon(
                                        _paymentResponse!.status
                                                    .toLowerCase() ==
                                                'paid'
                                            ? Icons.check_circle
                                            : Icons.schedule,
                                        color:
                                            _paymentResponse!.status
                                                    .toLowerCase() ==
                                                'paid'
                                            ? Colors.green
                                            : Colors.orange,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        _paymentResponse!.status.toUpperCase(),
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                          color:
                                              _paymentResponse!.status
                                                      .toLowerCase() ==
                                                  'paid'
                                              ? Colors.green
                                              : Colors.orange,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Selected services + add-ons breakdown (so options are visible)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  Icons.cleaning_services,
                                  color: Theme.of(context).primaryColor,
                                  size: 20,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  tr('review.selected_services'),
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ...widget.bookingDraft.selectedServices.map((s) {
                              final selected = _selectedOptionsForService(s);
                              final optionsPrice = selected.fold(
                                0.0,
                                (sum, o) => sum + o.priceModifier,
                              );
                              final serviceTotal = s.price + optionsPrice;

                              return Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            s.name,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          _formatCurrency(serviceTotal),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ],
                                    ),
                                    if (selected.isNotEmpty) ...[
                                      const SizedBox(height: 6),
                                      ...selected.map(
                                        (o) => Padding(
                                          padding: const EdgeInsets.only(
                                            left: 8,
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.add,
                                                size: 14,
                                                color: Colors.green,
                                              ),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  o.value,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    color: Colors.grey[700],
                                                  ),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Text(
                                                '+${_formatCurrency(o.priceModifier)}',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey[700],
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                    Divider(color: Colors.grey[300]),
                                  ],
                                ),
                              );
                            }),
                            if (addonsTotal > 0)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Text(
                                  'Base: ${_formatCurrency(baseTotal)}  •  Add-ons: ${_formatCurrency(addonsTotal)}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () {
                          // Send user to booking management screen to see the new booking
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) => const BookingManagementScreen(),
                            ),
                            (route) => false,
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).primaryColor,
                          foregroundColor: Colors.white,
                        ),
                        child: Text(tr('dashboard.my_bookings')),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
