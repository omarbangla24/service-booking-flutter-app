import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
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
      return Center(child: Text(tr('services.select_first')));
    }

    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        Text(
          tr('services.details.title'),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(tr('services.customize_if_available')),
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
                   Text(tr('services.no_additional_options'), style: TextStyle(color: Colors.grey)),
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
