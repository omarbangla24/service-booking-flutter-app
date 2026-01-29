import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:intl/intl.dart';
import '../../models/booking_models.dart';

class Step4Appointment extends StatefulWidget {
  final BookingDraft bookingDraft;
  final Function(BookingDraft) onUpdate;

  const Step4Appointment({
    super.key,
    required this.bookingDraft,
    required this.onUpdate,
  });

  @override
  State<Step4Appointment> createState() => _Step4AppointmentState();
}

class _Step4AppointmentState extends State<Step4Appointment> {
  final List<String> timeSlots = ['Morning', 'Mid-day', 'Evening'];
  final List<String> frequencies = ['One-time', 'Weekly', 'Monthly'];

  final Map<String, String> _timeSlotKeys = {
    'Morning': 'morning',
    'Mid-day': 'mid_day',
    'Evening': 'evening',
  };

  final Map<String, String> _frequencyKeys = {
    'One-time': 'one_time',
    'Weekly': 'weekly',
    'Monthly': 'monthly',
  };

  final Map<String, String> timeSlotDetails = {
    'Morning': '08:00 - 12:00',
    'Mid-day': '12:00 - 16:00',
    'Evening': '16:00 - 20:00',
  };

  @override
  void initState() {
    super.initState();
    if (widget.bookingDraft.preferredTimeSlot.isEmpty) {
      widget.bookingDraft.preferredTimeSlot = 'Morning';
    }
    if (widget.bookingDraft.frequency.isEmpty) {
      widget.bookingDraft.frequency = 'One-time';
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate:
          widget.bookingDraft.preferredDate ??
          DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 90)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: Theme.of(context).primaryColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        widget.bookingDraft.preferredDate = picked;
        widget.onUpdate(widget.bookingDraft);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('EEEE, MMMM d, yyyy');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          tr('appointment.title'),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(tr('appointment.prompt')),
        const SizedBox(height: 24),

        // Preferred Date
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      color: Theme.of(context).primaryColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      tr('appointment.preferred_date'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: _selectDate,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.grey[300]!),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          widget.bookingDraft.preferredDate != null
                              ? dateFormat.format(widget.bookingDraft.preferredDate!)
                              : tr('appointment.select_date'),
                          style: TextStyle(
                            fontSize: 16,
                            color: widget.bookingDraft.preferredDate != null
                                ? Colors.black87
                                : Colors.grey,
                          ),
                        ),
                        Icon(
                          Icons.arrow_drop_down,
                          color: Theme.of(context).primaryColor,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Time Slot
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.access_time,
                      color: Theme.of(context).primaryColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      tr('appointment.preferred_time'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ...timeSlots.map((slot) {
                  final isSelected =
                      widget.bookingDraft.preferredTimeSlot == slot;
                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: isSelected
                        ? Theme.of(
                            context,
                          ).primaryColor.withAlpha((0.1 * 255).round())
                        : null,
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          widget.bookingDraft.preferredTimeSlot = slot;
                          widget.onUpdate(widget.bookingDraft);
                        });
                      },
                      borderRadius: BorderRadius.circular(8),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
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
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    tr('timeslot.' + (_timeSlotKeys[slot] ?? slot.toLowerCase())),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                  Text(
                                    timeSlotDetails[slot] ?? '',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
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

        // Frequency
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.repeat, color: Theme.of(context).primaryColor),
                    const SizedBox(width: 8),
                    const Text(
                      'Frequency',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: frequencies.map((freq) {
                    final isSelected = widget.bookingDraft.frequency == freq;
                    return ChoiceChip(
                      label: Text(tr('frequency.' + (_frequencyKeys[freq] ?? freq.toLowerCase()))),
                      selected: isSelected,
                      onSelected: (selected) {
                        setState(() {
                          widget.bookingDraft.frequency = freq;
                          widget.onUpdate(widget.bookingDraft);
                        });
                      },
                      selectedColor: Theme.of(
                        context,
                      ).primaryColor.withAlpha((0.2 * 255).round()),
                      labelStyle: TextStyle(
                        color: isSelected
                            ? Theme.of(context).primaryColor
                            : Colors.black87,
                        fontWeight: isSelected
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 24),

        // Info note
        if (widget.bookingDraft.preferredDate == null)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange.withAlpha((0.1 * 255).round()),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.orange.withAlpha((0.3 * 255).round()),
              ),
            ),
                child: Row(
              children: [
                Icon(Icons.info, color: Colors.orange[700]),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    tr('appointment.select_date_prompt'),
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  bool validate() {
    return widget.bookingDraft.preferredDate != null &&
        widget.bookingDraft.preferredTimeSlot.isNotEmpty;
  }
}
