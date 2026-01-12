import 'package:flutter/material.dart';
import '../models/booking_models.dart';
import '../services/api_service.dart';
import 'steps/step1_services.dart';
import 'steps/step2_options.dart';
import 'steps/step3_location.dart';
import 'steps/step4_appointment.dart';
import 'steps/step5_customer.dart';
import 'steps/step6_review.dart';
import 'steps/step7_payment.dart';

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
  }

  Future<List<dynamic>> _fetchServices() async {
    try {
      print('Fetching services using ApiService...');
      
      // Use ApiService which handles the API call properly
      final data = await ApiService.getServices();
      
      print('Services loaded: ${data.length} items');
      return data;
    } catch (e) {
      print('Error in _fetchServices: $e');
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
            const SnackBar(content: Text('Please select at least one service')),
          );
          return;
        }
        break;
      case 2: // Location
        if (_bookingDraft.address.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please enter your address')),
          );
          return;
        }
        break;
      case 3: // Appointment
        if (_bookingDraft.preferredDate == null) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select a date')),
          );
          return;
        }
        break;
      case 4: // Customer Info
        if (_bookingDraft.fullName.trim().isEmpty || _bookingDraft.phone.trim().isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please fill in all required fields')),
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
    }
  }
  
  final List<String> _titles = [
    "1. Choose Service",
    "2. Service Details",
    "3. Location",
    "4. Appointment",
    "5. Customer Info",
    "6. Price Review",
    "7. Payment"
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_titles[_currentStep]),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        leading: _currentStep > 0 
          ? IconButton(icon: const Icon(Icons.arrow_back), onPressed: _prevStep)
          : null,
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _servicesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting && _cachedServices.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
             return Center(child: Text("Error: ${snapshot.error}"));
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
              Expanded(
                child: _buildStepContent(_getRawData(servicesData)),
              ),
              if (_currentStep < 6) _buildBottomBar(),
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
        return const Center(child: Text("Step not found"));
    }
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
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
                  child: const Text('Back'),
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
                      _currentStep < 6 ? 'Next' : 'Review',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
