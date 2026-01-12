import 'package:flutter/material.dart';
import '../../models/booking_models.dart';

// Current API doesn't clearly provide options in the service list trace.
// We will create a placeholder view that *would* allow options if they existed.
// Or we just allow the user to continue if no options are available.
class Step2ServiceDetails extends StatelessWidget {
  final BookingDraft bookingDraft;
  final Function(BookingDraft) onUpdate;

  const Step2ServiceDetails({
    super.key,
    required this.bookingDraft,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    if (bookingDraft.selectedServices.isEmpty) {
      return const Center(child: Text("Please select a service first."));
    }

    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        const Text(
          "Service Details",
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text("Customize your services (if available)"),
        const SizedBox(height: 16),
        ...bookingDraft.selectedServices.map((service) {
           return Card(
             margin: const EdgeInsets.only(bottom: 16),
             child: Padding(
               padding: const EdgeInsets.all(16.0),
               child: Column(
                 crossAxisAlignment: CrossAxisAlignment.start,
                 children: [
                   Text(service.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                   const SizedBox(height: 8),
                   // Placeholder for options
                   const Text("No additional options available for this service.", style: TextStyle(color: Colors.grey)),
                   // TODO: If API provides 'options' list in Service model, render CheckboxListTile here
                 ],
               ),
             ),
           );
        }),
      ],
    );
  }
}
