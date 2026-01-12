import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/booking_models.dart';

class Step2ServiceOptions extends StatefulWidget {
  final BookingDraft bookingDraft;
  final Function(BookingDraft) onUpdate;

  const Step2ServiceOptions({
    super.key,
    required this.bookingDraft,
    required this.onUpdate,
  });

  @override
  State<Step2ServiceOptions> createState() => _Step2ServiceOptionsState();
}

class _Step2ServiceOptionsState extends State<Step2ServiceOptions> {
  final formatter = NumberFormat.currency(symbol: '৳', decimalDigits: 2);

  @override
  void initState() {
    super.initState();
    // Initialize options map for all selected services
    for (var service in widget.bookingDraft.selectedServices) {
      if (!widget.bookingDraft.selectedOptions.containsKey(service.id)) {
        widget.bookingDraft.selectedOptions[service.id] = [];
      }
    }
  }

  void _toggleOption(int serviceId, int optionId) {
    setState(() {
      final options = widget.bookingDraft.selectedOptions[serviceId] ?? [];
      if (options.contains(optionId)) {
        options.remove(optionId);
      } else {
        options.add(optionId);
      }
      widget.bookingDraft.selectedOptions[serviceId] = options;
      widget.onUpdate(widget.bookingDraft);
    });
  }

  double _calculateTotalWithOptions() {
    double total = 0;
    for (var service in widget.bookingDraft.selectedServices) {
      total += service.price;
      final selectedOptionIds = widget.bookingDraft.selectedOptions[service.id] ?? [];
      for (var optionGroup in service.options) {
        for (var option in optionGroup.values) {
          if (selectedOptionIds.contains(option.id)) {
            total += option.priceModifier;
          }
        }
      }
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.bookingDraft.selectedServices.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.warning, size: 64, color: Colors.orange),
            const SizedBox(height: 16),
            const Text('No services selected'),
            const SizedBox(height: 8),
            const Text('Please go back and select at least one service'),
          ],
        ),
      );
    }

    // Check if any service has options
    final servicesWithOptions = widget.bookingDraft.selectedServices
        .where((s) => s.options.isNotEmpty)
        .toList();

    if (servicesWithOptions.isEmpty) {
      // No options available, show skip message
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle, size: 64, color: Colors.green),
            const SizedBox(height: 16),
            const Text(
              'No additional options available',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('Click Next to continue'),
          ],
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text(
                'Service Details',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text('Customize your selected services with add-ons'),
              const SizedBox(height: 24),
              ...widget.bookingDraft.selectedServices.map((service) {
                if (service.options.isEmpty) return const SizedBox.shrink();

                return Card(
                  margin: const EdgeInsets.only(bottom: 20),
                  elevation: 2,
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
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                service.name,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Theme.of(context).primaryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                formatter.format(service.price),
                                style: TextStyle(
                                  color: Theme.of(context).primaryColor,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 8),
                        ...service.options.map((optionGroup) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                optionGroup.name,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ...optionGroup.values.map((option) {
                                final isSelected = (widget.bookingDraft.selectedOptions[service.id] ?? [])
                                    .contains(option.id);

                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  color: isSelected
                                      ? Theme.of(context).primaryColor.withOpacity(0.1)
                                      : null,
                                  child: InkWell(
                                    onTap: () => _toggleOption(service.id, option.id),
                                    borderRadius: BorderRadius.circular(8),
                                    child: Padding(
                                      padding: const EdgeInsets.all(12),
                                      child: Row(
                                        children: [
                                          Icon(
                                            isSelected
                                                ? Icons.check_box
                                                : Icons.check_box_outline_blank,
                                            color: isSelected
                                                ? Theme.of(context).primaryColor
                                                : Colors.grey,
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  option.value,
                                                  style: const TextStyle(
                                                    fontWeight: FontWeight.w500,
                                                  ),
                                                ),
                                                if (option.durationModifier > 0)
                                                  Text(
                                                    '+${option.durationModifier} min',
                                                    style: TextStyle(
                                                      fontSize: 12,
                                                      color: Colors.grey[600],
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                          if (option.priceModifier != 0)
                                            Text(
                                              '${option.priceModifier > 0 ? '+' : ''}${formatter.format(option.priceModifier)}',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                color: option.priceModifier > 0
                                                    ? Theme.of(context).primaryColor
                                                    : Colors.green,
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }),
                              const SizedBox(height: 16),
                            ],
                          );
                        }),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        // Bottom summary
        Container(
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Updated Total',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatter.format(_calculateTotalWithOptions()),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                Icon(
                  Icons.arrow_forward,
                  color: Theme.of(context).primaryColor,
                  size: 28,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
