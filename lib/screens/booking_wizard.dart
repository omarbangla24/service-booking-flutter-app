import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../models/booking_models.dart';
import '../services/api_service.dart';
import '../services/api_service.dart' as api;
import '../services/auth_storage.dart';
import '../screens/auth/login_screen.dart';
import 'package:provider/provider.dart';
import '../providers/settings_provider.dart';
import 'steps/step1_services.dart';
import 'steps/step2_options.dart';
import 'steps/step3_location.dart';
import 'steps/step4_appointment.dart';
import 'steps/step5_customer.dart';
import 'steps/step6_review.dart';
import 'steps/step7_payment.dart';
import 'booking_management_screen.dart';
import 'profile_screen.dart';
import 'dashboard_screen.dart';

class BookingWizard extends StatefulWidget {
  const BookingWizard({super.key});

  @override
  State<BookingWizard> createState() => _BookingWizardState();
}

class _BookingWizardState extends State<BookingWizard> {
  int _currentStep = 0;
  final BookingDraft _bookingDraft = BookingDraft();
  late Future<List<dynamic>> _servicesFuture;
  final List<dynamic> _cachedServices = [];

  @override
  void initState() {
    super.initState();
    _servicesFuture = _fetchServices();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    // Auto-fill user data from storage
    final name = await AuthStorage.getUserName();
    final email = await AuthStorage.getUserEmail();
    final phone = await AuthStorage.getUserPhone();
    final address = await AuthStorage.getUserAddress();

    if (mounted) {
      setState(() {
        if (name != null && name.isNotEmpty) {
          _bookingDraft.fullName = name;
        }
        if (email != null && email.isNotEmpty) {
          _bookingDraft.email = email;
        }
        if (phone != null && phone.isNotEmpty) {
          _bookingDraft.phone = phone;
        }
        if (address != null && address.isNotEmpty) {
          _bookingDraft.address = address;
        }
      });
    }
  }

  Future<List<dynamic>> _fetchServices() async {
    try {
      // Use booking services endpoint which includes options and detailed info
      final data = await ApiService.getBookingServices();
      return data;
    } catch (e) {
      throw Exception('Error loading services: $e');
    }
  }

  dynamic _getRawData(List<dynamic> snapshotData) {
    if (snapshotData.length == 1 && snapshotData.first is Map) {
      return snapshotData.first;
    }
    return snapshotData;
  }

  bool _canProceedToNextStep() {
    switch (_currentStep) {
      case 0:
        return _bookingDraft.selectedServices.isNotEmpty;
      case 3:
        return _bookingDraft.preferredDate != null &&
            _bookingDraft.preferredTimeSlot.isNotEmpty;
      default:
        return true;
    }
  }

  void _nextStep() {
    // Validate current step before proceeding
    switch (_currentStep) {
      case 0:
        if (_bookingDraft.selectedServices.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr('services.select_one_prompt'))),
          );
          return;
        }
        break;
      case 2: // Location
        if (_bookingDraft.address.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr('validation.enter_address'))),
          );
          return;
        }
        break;
      case 3: // Appointment
        if (_bookingDraft.preferredDate == null) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(tr('appointment.select_date_prompt'))));
          return;
        }
        break;
      case 4: // Customer Info
        if (_bookingDraft.fullName.trim().isEmpty ||
            _bookingDraft.phone.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(tr('error.provide_name_phone'))),
          );
          return;
        }
        break;
    }

    if (_currentStep < 6) {
      setState(() => _currentStep++);
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
    } else {
      // Go back to dashboard when on first step
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const DashboardScreen()),
        (route) => false,
      );
    }
  }

  final List<String> _titles = [
    tr('wizard.steps.1'),
    tr('wizard.steps.2'),
    tr('wizard.steps.3'),
    tr('wizard.steps.4'),
    tr('wizard.steps.5'),
    tr('wizard.steps.6'),
    tr('wizard.steps.7'),
  ];

  @override
  Widget build(BuildContext context) {
    final settings = Provider.of<SettingsProvider>(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        leading: _currentStep > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _prevStep,
              )
            : null,
        title: Row(
          children: [
            // Logo from API if available, otherwise local logo
            if (settings.logoUrl != null && settings.logoUrl!.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Image.network(
                  settings.logoUrl!,
                  height: 32,
                  width: 32,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => Image.asset(
                    'assets/images/logo.png',
                    height: 32,
                    width: 32,
                    fit: BoxFit.contain,
                  ),
                ),
              )
            else
              Image.asset(
                'assets/images/logo.png',
                height: 32,
                width: 32,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.cleaning_services, size: 24),
              ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                settings.companyName ?? _titles[_currentStep],
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _servicesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              _cachedServices.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text(tr('error', args: [snapshot.error.toString()])));
          }

          final servicesData = snapshot.data ?? _cachedServices;

          return Column(
            children: [
              // Progress indicator
              LinearProgressIndicator(
                value: (_currentStep + 1) / 7,
                backgroundColor: Colors.grey[200],
                valueColor: AlwaysStoppedAnimation<Color>(
                  Theme.of(context).primaryColor,
                ),
              ),
              Expanded(child: _buildStepContent(_getRawData(servicesData))),
              // Step navigation (Back / Next)
              _buildBottomBar(),
              // Bottom navigation with Home / Dashboard / Booking Info icons
              SafeArea(
                top: false,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha((0.05 * 255).round()),
                        blurRadius: 6,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.home_outlined),
                        onPressed: () {
                          // Go back to Step 1 inside the wizard instead of popping route
                          setState(() {
                            _currentStep = 0;
                          });
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.dashboard_outlined),
                        onPressed: () {
                          Navigator.of(context).pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) => const DashboardScreen(),
                            ),
                            (route) => false,
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.receipt_long_outlined),
                        onPressed: () {
                          // Booking info & actions (view / cancel / reschedule)
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const BookingManagementScreen(),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.person_outline),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const ProfileScreen(),
                            ),
                          );
                        },
                      ),
                      IconButton(
                        icon: const Icon(Icons.logout),
                        onPressed: () async {
                          final navigator = Navigator.of(context);
                          try {
                            await api.ApiService.logout();
                          } catch (_) {
                            // ignore errors, still clear local auth
                          }
                          await AuthStorage.clearAuth();
                          if (!mounted) return;
                          navigator.pushAndRemoveUntil(
                            MaterialPageRoute(
                              builder: (_) => const LoginScreen(),
                            ),
                            (route) => false,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStepContent(dynamic servicesData) {
    switch (_currentStep) {
      case 0:
        return Step1ServiceSelection(
          servicesData: servicesData is List ? servicesData : [servicesData],
          bookingDraft: _bookingDraft,
          onUpdate: (d) => setState(() {}),
        );
      case 1:
        return Step2ServiceOptions(
          bookingDraft: _bookingDraft,
          onUpdate: (d) => setState(() {}),
        );
      case 2:
        return Step3Location(
          bookingDraft: _bookingDraft,
          onUpdate: (d) => setState(() {}),
        );
      case 3:
        return Step4Appointment(
          bookingDraft: _bookingDraft,
          onUpdate: (d) => setState(() {}),
        );
      case 4:
        return Step5CustomerInfo(
          bookingDraft: _bookingDraft,
          onUpdate: (d) => setState(() {}),
        );
      case 5:
        return Step6Review(
          bookingDraft: _bookingDraft,
          onUpdate: (d) => setState(() {}),
        );
      case 6:
        return Step7Payment(
          bookingDraft: _bookingDraft,
          onUpdate: (d) => setState(() {}),
        );
      default:
        return Center(child: Text(tr('wizard.step_not_found')));
    }
  }

  Widget _buildBottomBar() {
    // On the last step (Payment), hide this bar so the main
    // "Confirm Booking" button in the payment step gets full focus.
    if (_currentStep == 6) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha((0.1 * 255).round()),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            if (_currentStep > 0)
              Expanded(
                child: OutlinedButton(
                  onPressed: _prevStep,
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: BorderSide(color: Theme.of(context).primaryColor),
                  ),
                  child: Text(tr('button.back')),
                ),
              ),
            if (_currentStep > 0) const SizedBox(width: 16),
            Expanded(
              flex: 2,
              child: ElevatedButton(
                onPressed: _canProceedToNextStep() ? _nextStep : null,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Theme.of(context).primaryColor,
                  foregroundColor: Colors.white,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      _currentStep < 6 ? tr('button.next') : tr('button.review'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.arrow_forward),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
