import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';
import '../../models/booking_models.dart';
import '../../providers/currency_provider.dart';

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
  // Track selected variants for each service
  Map<int, ServiceVariant?> selectedVariants = {};

  @override
  void initState() {
    super.initState();
    // Initialize options map and parse variants for all selected services
    for (var service in widget.bookingDraft.selectedServices) {
      if (!widget.bookingDraft.selectedOptions.containsKey(service.id)) {
        widget.bookingDraft.selectedOptions[service.id] = [];
      }

      // Parse variants from description
      final variants = _parseVariants(service);
      if (variants.isNotEmpty) {
        selectedVariants[service.id] = variants.first; // Default to first
      }
    }
  }

  List<ServiceVariant> _parseVariants(Service service) {
    final description = service.description;
    final regex = RegExp(r'([A-Za-z0-9/\s]+):\s*[€$£]\s*(\d+(?:\.\d{1,2})?)');
    final matches = regex.allMatches(description);

    List<ServiceVariant> variants = [];

    for (var match in matches) {
      final name = match.group(1)?.trim() ?? '';
      final priceStr = match.group(2) ?? '0';
      final price = double.tryParse(priceStr) ?? 0.0;

      if (name.isNotEmpty) {
        variants.add(ServiceVariant(name: name, price: price));
      }
    }

    return variants;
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

  void _selectVariant(Service service, ServiceVariant variant) {
    setState(() {
      selectedVariants[service.id] = variant;

      // Update the service price and name in bookingDraft
      final index = widget.bookingDraft.selectedServices.indexWhere(
        (s) => s.id == service.id,
      );

      if (index != -1) {
        // Update service name to include variant
        final updatedName = '${service.name} (${variant.name})';

        widget.bookingDraft.selectedServices[index] = Service(
          id: service.id,
          name: updatedName,
          category: service.category,
          description: service.description,
          price: variant.price,
          photoUrl: service.photoUrl,
          duration: service.duration,
          options: service.options,
        );
        widget.onUpdate(widget.bookingDraft);
      }
    });
  }

  double _calculateServiceTotal(Service service) {
    double total = service.price;
    final selectedOptionIds =
        widget.bookingDraft.selectedOptions[service.id] ?? [];
    for (var optionGroup in service.options) {
      for (var option in optionGroup.values) {
        if (selectedOptionIds.contains(option.id)) {
          total += option.priceModifier;
        }
      }
    }
    return total;
  }

  double _calculateGrandTotal() {
    double total = 0;
    for (var service in widget.bookingDraft.selectedServices) {
      total += _calculateServiceTotal(service);
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    final currency = Provider.of<CurrencyProvider>(context);

    if (widget.bookingDraft.selectedServices.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.warning, size: 64, color: Colors.orange),
            const SizedBox(height: 16),
            Text(tr('services.none_selected')),
            const SizedBox(height: 8),
            Text(tr('services.select_one_prompt')),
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
              Text(
                tr('services.customize'),
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(tr('services.select_variants')),
              const SizedBox(height: 24),

              ...widget.bookingDraft.selectedServices.map((service) {
                final variants = _parseVariants(service);
                final hasVariants = variants.length > 1;
                final hasOptions = service.options.isNotEmpty;

                if (!hasVariants && !hasOptions) {
                  // No customization needed, show simple summary
                  return Card(
                    margin: const EdgeInsets.only(bottom: 16),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: Colors.green,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              service.name,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          Text(
                            currency.formatPrice(service.price),
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).primaryColor,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return Card(
                  margin: const EdgeInsets.only(bottom: 20),
                  elevation: 2,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Service Header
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
                          ],
                        ),
                        const SizedBox(height: 16),
                        const Divider(),

                        // Variants Section
                        if (hasVariants) ...[
                          const SizedBox(height: 8),
                          Text(
                            tr('services.select_size_type'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...variants.map((variant) {
                            final isSelected =
                                selectedVariants[service.id]?.name ==
                                variant.name;
                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              color: isSelected
                                  ? Theme.of(context).primaryColor.withAlpha(
                                      (0.1 * 255).round(),
                                    )
                                  : null,
                              child: InkWell(
                                onTap: () => _selectVariant(service, variant),
                                borderRadius: BorderRadius.circular(8),
                                child: Padding(
                                  padding: const EdgeInsets.all(12),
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
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Text(
                                          variant.name,
                                          style: TextStyle(
                                            fontWeight: isSelected
                                                ? FontWeight.bold
                                                : FontWeight.normal,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        currency.formatPrice(variant.price),
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Theme.of(context).primaryColor,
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

                        // Additional Options Section
                        if (hasOptions) ...[
                          Text(
                            tr('services.additional_options'),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ...service.options.map((optionGroup) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  optionGroup.name,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.grey[700],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ...optionGroup.values.map((option) {
                                  final isSelected =
                                      (widget
                                                  .bookingDraft
                                                  .selectedOptions[service
                                                  .id] ??
                                              [])
                                          .contains(option.id);

                                  return Card(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    color: isSelected
                                        ? Theme.of(context).primaryColor
                                              .withAlpha((0.1 * 255).round())
                                        : null,
                                    child: InkWell(
                                      onTap: () =>
                                          _toggleOption(service.id, option.id),
                                      borderRadius: BorderRadius.circular(8),
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Row(
                                          children: [
                                            Icon(
                                              isSelected
                                                  ? Icons.check_box
                                                  : Icons
                                                        .check_box_outline_blank,
                                              color: isSelected
                                                  ? Theme.of(
                                                      context,
                                                    ).primaryColor
                                                  : Colors.grey,
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    option.value,
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.w500,
                                                    ),
                                                  ),
                                                  if (option.durationModifier >
                                                      0)
                                                    Text(
                                                      tr('duration.add_minutes', args: [option.durationModifier.toString()]),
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
                                                '${option.priceModifier > 0 ? '+' : ''}${currency.formatPrice(option.priceModifier)}',
                                                style: TextStyle(
                                                  fontWeight: FontWeight.bold,
                                                  color:
                                                      option.priceModifier > 0
                                                      ? Theme.of(
                                                          context,
                                                        ).primaryColor
                                                      : Colors.green,
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                }),
                                const SizedBox(height: 12),
                              ],
                            );
                          }),
                        ],

                        // Service Subtotal
                        if (hasVariants || hasOptions) ...[
                          const Divider(),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                tr('services.service_total'),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              Text(
                                currency.formatPrice(
                                  _calculateServiceTotal(service),
                                ),
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  color: Theme.of(context).primaryColor,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),

        // Bottom Total Summary
        Container(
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
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      tr('total_amount'),
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      currency.formatPrice(_calculateGrandTotal()),
                      style: const TextStyle(
                        fontSize: 22,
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

class ServiceVariant {
  final String name;
  final double price;

  ServiceVariant({required this.name, required this.price});
}
