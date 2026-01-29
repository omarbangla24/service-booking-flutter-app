import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';
import '../../models/booking_models.dart';
import '../../providers/currency_provider.dart';

class Step6Review extends StatefulWidget {
  final BookingDraft bookingDraft;
  final Function(BookingDraft) onUpdate;

  const Step6Review({
    super.key,
    required this.bookingDraft,
    required this.onUpdate,
  });

  @override
  State<Step6Review> createState() => _Step6ReviewState();
}

class _Step6ReviewState extends State<Step6Review> {
  bool _isCalculating = false;

  @override
  void initState() {
    super.initState();
    _calculatePrice();
  }

  void _calculatePrice() {
    setState(() {
      _isCalculating = true;
    });

    // Manual calculation since booking API endpoints are not fully implemented
    try {
      double subtotal = 0;
      int totalMinutes = 0;
      // Calculate base service prices
      for (var service in widget.bookingDraft.selectedServices) {
        subtotal += service.price;

        // Parse duration (HH:MM:SS format)
        final durationParts = service.duration.split(':');
        if (durationParts.length >= 2) {
          final hours = int.tryParse(durationParts[0]) ?? 0;
          final minutes = int.tryParse(durationParts[1]) ?? 0;
          totalMinutes += (hours * 60) + minutes;
        }

        // Add option prices and durations
        final selectedOptionIds =
            widget.bookingDraft.selectedOptions[service.id] ?? [];

        for (var optionGroup in service.options) {
          for (var option in optionGroup.values) {
            if (selectedOptionIds.contains(option.id)) {
              subtotal += option.priceModifier;
              totalMinutes += option.durationModifier;
            }
          }
        }
      }

      // Update bookingDraft OUTSIDE setState
      widget.bookingDraft.subtotal = subtotal;
      widget.bookingDraft.travelFee = 0;
      widget.bookingDraft.totalAmount = subtotal;
      widget.bookingDraft.estimatedDurationMinutes = totalMinutes;

      setState(() {
        _isCalculating = false;
      });

      // Notify parent to trigger update
      widget.onUpdate(widget.bookingDraft);
    } catch (e) {
      setState(() {
        _isCalculating = false;
        widget.bookingDraft.subtotal = widget.bookingDraft.totalEstimate;
        widget.bookingDraft.travelFee = 0;
        widget.bookingDraft.totalAmount = widget.bookingDraft.subtotal;
      });
    }
  }

  String _formatDuration(int minutes) {
    if (minutes < 60) {
      return tr('duration.minutes', args: [minutes.toString()]);
    }
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    if (mins == 0) {
      return tr('duration.hours', args: [hours.toString()]);
    }
    return tr('duration.hours_minutes', args: [hours.toString(), mins.toString()]);
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('EEEE, MMMM d, yyyy');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          tr('review.title'),
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(tr('review.subtitle')),
        const SizedBox(height: 24),

        // Services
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
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'Selected Services',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ...widget.bookingDraft.selectedServices.map((service) {
                  final selectedOptionIds =
                      widget.bookingDraft.selectedOptions[service.id] ?? [];

                  List<String> optionNames = [];
                  double optionsTotalPrice = 0;

                  for (var optionGroup in service.options) {
                    for (var option in optionGroup.values) {
                      if (selectedOptionIds.contains(option.id)) {
                        optionNames.add(option.value);
                        optionsTotalPrice += option.priceModifier;
                      }
                    }
                  }

                  final serviceTotalPrice = service.price + optionsTotalPrice;

                  return Consumer<CurrencyProvider>(
                    builder: (context, currency, _) => Card(
                      elevation: 1,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.check_circle,
                              color: Colors.green,
                              size: 20,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    service.name,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15,
                                    ),
                                  ),
                                  if (optionNames.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      'Options: ${optionNames.join(', ')}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: Colors.grey[600],
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  currency.formatPrice(serviceTotalPrice),
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: Theme.of(context).primaryColor,
                                  ),
                                ),
                                if (optionsTotalPrice > 0) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    '(Base: ${currency.formatPrice(service.price)} + ${currency.formatPrice(optionsTotalPrice)})',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: Colors.grey[600],
                                    ),
                                  ),
                                ],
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

        // Appointment Details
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
                      tr('appointment.title'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildDetailRow(
                  Icons.event,
                  tr('label.date'),
                  widget.bookingDraft.preferredDate != null
                      ? dateFormat.format(widget.bookingDraft.preferredDate!)
                      : tr('not_selected'),
                ),
                _buildDetailRow(
                  Icons.access_time,
                  tr('label.time'),
                  widget.bookingDraft.preferredTimeSlot,
                ),
                _buildDetailRow(
                  Icons.repeat,
                  tr('label.frequency'),
                  widget.bookingDraft.frequency,
                ),
                if (widget.bookingDraft.estimatedDurationMinutes > 0)
                  _buildDetailRow(
                    Icons.timer,
                    'Duration',
                    _formatDuration(
                      widget.bookingDraft.estimatedDurationMinutes,
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Location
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
                      tr('location.title'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildDetailRow(
                  Icons.home,
                  'Address',
                  widget.bookingDraft.address,
                ),
                if (widget.bookingDraft.floorLevel.isNotEmpty)
                  _buildDetailRow(
                    Icons.stairs,
                    'Floor/Access',
                    widget.bookingDraft.floorLevel,
                  ),
                _buildDetailRow(
                  Icons.local_parking,
                  'Parking',
                  widget.bookingDraft.parkingAvailable,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Customer Info
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.person, color: Theme.of(context).primaryColor),
                    const SizedBox(width: 8),
                    Text(
                      tr('customer.title'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _buildDetailRow(
                  Icons.person_outline,
                  tr('label.name'),
                  widget.bookingDraft.fullName,
                ),
                _buildDetailRow(
                  Icons.phone,
                  tr('label.phone'),
                  widget.bookingDraft.phone,
                ),
                if (widget.bookingDraft.email.isNotEmpty)
                  _buildDetailRow(
                    Icons.email,
                    'Email',
                    widget.bookingDraft.email,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Price Breakdown
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.receipt, color: Theme.of(context).primaryColor),
                    const SizedBox(width: 8),
                    Text(
                      tr('review.price_breakdown'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (_isCalculating)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16.0),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else
                  Consumer<CurrencyProvider>(
                    builder: (context, currency, _) {
                      final List<Widget> rows = [];
                      double grandTotal = 0;

                      for (var service
                          in widget.bookingDraft.selectedServices) {
                        final selectedOptionIds =
                            widget.bookingDraft.selectedOptions[service.id] ??
                            [];

                        double optionsTotal = 0;

                        // Service row total = base + all selected option modifiers
                        for (var optionGroup in service.options) {
                          for (var option in optionGroup.values) {
                            if (selectedOptionIds.contains(option.id)) {
                              optionsTotal += option.priceModifier;
                            }
                          }
                        }

                        final serviceTotal = service.price + optionsTotal;
                        grandTotal += serviceTotal;

                        // Base service line
                        rows.add(
                          _buildPriceRow(
                            service.name,
                            currency.formatPrice(serviceTotal),
                          ),
                        );

                        // Add-on lines
                        for (var optionGroup in service.options) {
                          for (var option in optionGroup.values) {
                            if (selectedOptionIds.contains(option.id)) {
                              rows.add(
                                Padding(
                                  padding: const EdgeInsets.only(
                                    left: 12.0,
                                    bottom: 4.0,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        tr('plus_option', args: [option.value]),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                      Text(
                                        currency.formatPrice(
                                          option.priceModifier,
                                        ),
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: Colors.grey[700],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }
                          }
                        }

                        rows.add(const SizedBox(height: 4));
                      }

                      rows.add(const Divider(height: 24, thickness: 2));
                      rows.add(
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              tr('total_amount'),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              currency.formatPrice(grandTotal),
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).primaryColor,
                              ),
                            ),
                          ],
                        ),
                      );

                      return Column(children: rows);
                    },
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey[600]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPriceRow(String label, String amount) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 15)),
          Text(
            amount,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
}
