import 'package:flutter/material.dart';
import '../../models/booking_models.dart';

class Step3Location extends StatefulWidget {
  final BookingDraft bookingDraft;
  final Function(BookingDraft) onUpdate;

  const Step3Location({
    super.key,
    required this.bookingDraft,
    required this.onUpdate,
  });

  @override
  State<Step3Location> createState() => _Step3LocationState();
}

class _Step3LocationState extends State<Step3Location> {
  final _formKey = GlobalKey<FormState>();
  final _addressController = TextEditingController();
  final _floorController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _addressController.text = widget.bookingDraft.address;
    _floorController.text = widget.bookingDraft.floorLevel;
  }

  @override
  void dispose() {
    _addressController.dispose();
    _floorController.dispose();
    super.dispose();
  }

  void _updateDraft() {
    widget.bookingDraft.address = _addressController.text;
    widget.bookingDraft.floorLevel = _floorController.text;
    widget.onUpdate(widget.bookingDraft);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Location',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('Where should we provide the service?'),
          const SizedBox(height: 24),
          
          // Service Address
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.location_on, color: Theme.of(context).primaryColor),
                      const SizedBox(width: 8),
                      const Text(
                        'Service Address',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _addressController,
                    decoration: const InputDecoration(
                      labelText: 'Full Address *',
                      hintText: 'Street, City, Postal Code',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.home),
                    ),
                    maxLines: 3,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter your address';
                      }
                      return null;
                    },
                    onChanged: (_) => _updateDraft(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Floor Level / Access Instructions
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.stairs, color: Theme.of(context).primaryColor),
                      const SizedBox(width: 8),
                      const Text(
                        'Access Details',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _floorController,
                    decoration: const InputDecoration(
                      labelText: 'Floor Level / Access Instructions',
                      hintText: 'e.g., 3rd Floor, Building B, Door Code: 1234',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.info_outline),
                    ),
                    maxLines: 2,
                    onChanged: (_) => _updateDraft(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          
          // Parking Available
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.local_parking, color: Theme.of(context).primaryColor),
                      const SizedBox(width: 8),
                      const Text(
                        'Parking Information',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Is parking available nearby?',
                    style: TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: RadioListTile<String>(
                          title: const Text('Yes'),
                          value: 'Yes',
                          groupValue: widget.bookingDraft.parkingAvailable,
                          onChanged: (value) {
                            setState(() {
                              widget.bookingDraft.parkingAvailable = value!;
                              _updateDraft();
                            });
                          },
                          activeColor: Theme.of(context).primaryColor,
                        ),
                      ),
                      Expanded(
                        child: RadioListTile<String>(
                          title: const Text('No'),
                          value: 'No',
                          groupValue: widget.bookingDraft.parkingAvailable,
                          onChanged: (value) {
                            setState(() {
                              widget.bookingDraft.parkingAvailable = value!;
                              _updateDraft();
                            });
                          },
                          activeColor: Theme.of(context).primaryColor,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Helpful tip
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.tips_and_updates, color: Colors.blue[700]),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    'Clear access instructions help our team serve you better!',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  
  bool validate() {
    return _formKey.currentState?.validate() ?? false;
  }
}
