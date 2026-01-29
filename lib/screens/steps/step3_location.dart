import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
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
          Text(
            tr('location.title'),
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(tr('location.prompt')),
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
                      Icon(
                        Icons.location_on,
                        color: Theme.of(context).primaryColor,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tr('location.service_address'),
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
                    decoration: InputDecoration(
                        labelText: tr('location.address_label'),
                        hintText: tr('location.address_hint'),
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.home),
                    ),
                    maxLines: 3,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return tr('validation.enter_address');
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
                      Text(
                        tr('location.access_details'),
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
                    decoration: InputDecoration(
                        labelText: tr('location.floor_label'),
                        hintText: tr('location.floor_hint'),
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
                      Icon(
                        Icons.local_parking,
                        color: Theme.of(context).primaryColor,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        tr('location.parking_title'),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    tr('location.parking_prompt'),
                    style: TextStyle(fontSize: 14),
                  ),
                  const SizedBox(height: 12),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment<String>(value: 'Yes', label: Text(tr('yes'))),
                      ButtonSegment<String>(value: 'No', label: Text(tr('no'))),
                    ],
                    selected: widget.bookingDraft.parkingAvailable.isNotEmpty
                        ? <String>{widget.bookingDraft.parkingAvailable}
                        : <String>{},
                    emptySelectionAllowed: true,
                    onSelectionChanged: (selection) {
                      setState(() {
                        widget.bookingDraft.parkingAvailable = selection.isEmpty
                            ? ''
                            : selection.first;
                        _updateDraft();
                      });
                    },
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
              color: Colors.blue.withAlpha((0.1 * 255).round()),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.blue.withAlpha((0.3 * 255).round()),
              ),
            ),
                child: Row(
              children: [
                Icon(Icons.tips_and_updates, color: Colors.blue[700]),
                const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        tr('location.access_tip'),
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
