import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import '../models/booking_models.dart';
import '../providers/currency_provider.dart';

class ServiceVariantDialog extends StatefulWidget {
  final Service service;
  final Function(Service selectedVariant) onVariantSelected;

  const ServiceVariantDialog({
    super.key,
    required this.service,
    required this.onVariantSelected,
  });

  @override
  State<ServiceVariantDialog> createState() => _ServiceVariantDialogState();
}

class _ServiceVariantDialogState extends State<ServiceVariantDialog> {
  List<ServiceVariant> variants = [];
  ServiceVariant? selectedVariant;
  Map<int, List<int>> selectedOptions =
      {}; // optionGroupIndex -> List<selectedOptionIds>

  @override
  void initState() {
    super.initState();
    _parseVariants();
    _initializeOptions();
  }

  void _parseVariants() {
    // Parse description for patterns like "Small: €30, Large: €35, SUV/Van: €45"
    final description = widget.service.description;

    // Regular expression to match patterns like "Small: €30" or "SUV/Van: €45"
    final regex = RegExp(r'([A-Za-z0-9/\s]+):\s*[€$£]\s*(\d+(?:\.\d{1,2})?)');
    final matches = regex.allMatches(description);

    if (matches.isEmpty) {
      // No variants found, use service as-is with single option
      variants.add(
        ServiceVariant(name: tr('services.standard'), price: widget.service.price),
      );
      selectedVariant = variants.first;
    } else {
      for (var match in matches) {
        final name = match.group(1)?.trim() ?? '';
        final priceStr = match.group(2) ?? '0';
        final price = double.tryParse(priceStr) ?? 0.0;

        if (name.isNotEmpty) {
          variants.add(ServiceVariant(name: name, price: price));
        }
      }

      // Select first variant by default
      if (variants.isNotEmpty) {
        selectedVariant = variants.first;
      }
    }
  }

  void _initializeOptions() {
    // Initialize empty selection for each option group
    for (int i = 0; i < widget.service.options.length; i++) {
      selectedOptions[i] = [];
    }
  }

  void _toggleOption(int groupIndex, int optionId) {
    setState(() {
      if (selectedOptions[groupIndex]!.contains(optionId)) {
        selectedOptions[groupIndex]!.remove(optionId);
      } else {
        selectedOptions[groupIndex]!.add(optionId);
      }
    });
  }

  double _calculateTotalPrice() {
    double total = selectedVariant?.price ?? widget.service.price;

    // Add price modifiers from selected options
    for (
      int groupIdx = 0;
      groupIdx < widget.service.options.length;
      groupIdx++
    ) {
      final optionGroup = widget.service.options[groupIdx];
      final selectedIds = selectedOptions[groupIdx] ?? [];

      for (var option in optionGroup.values) {
        if (selectedIds.contains(option.id)) {
          total += option.priceModifier;
        }
      }
    }

    return total;
  }

  @override
  Widget build(BuildContext context) {
    final currency = Provider.of<CurrencyProvider>(context);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        constraints: const BoxConstraints(maxHeight: 600),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.service.name,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          variants.length > 1
                              ? tr('services.select_variant_options')
                              : tr('services.select_options'),
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),

            const Divider(height: 1),

            // Scrollable content
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20.0),
                children: [
                  // Variants section (if multiple)
                  if (variants.length > 1) ...[
                    Text(
                      tr('services.select_size_type'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...variants.map((variant) {
                      final isSelected = selectedVariant == variant;
                      return Card(
                        elevation: isSelected ? 3 : 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: isSelected
                              ? BorderSide(
                                  color: Theme.of(context).primaryColor,
                                  width: 2,
                                )
                              : BorderSide(color: Colors.grey[300]!),
                        ),
                        color: isSelected
                            ? Theme.of(
                                context,
                              ).primaryColor.withAlpha((0.1 * 255).round())
                            : null,
                        margin: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          onTap: () {
                            setState(() {
                              selectedVariant = variant;
                            });
                          },
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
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
                                      fontSize: 16,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                                Text(
                                  currency.formatPrice(variant.price),
                                  style: TextStyle(
                                    fontSize: 18,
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
                    const SizedBox(height: 20),
                  ],

                  // Options section
                  if (widget.service.options.isNotEmpty) ...[
                    Text(
                      tr('services.additional_options'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                      SizedBox(height: 12),
                    ...widget.service.options.asMap().entries.map((entry) {
                      final groupIndex = entry.key;
                      final optionGroup = entry.value;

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
                                selectedOptions[groupIndex]?.contains(
                                  option.id,
                                ) ??
                                false;

                            return Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              color: isSelected
                                  ? Theme.of(context).primaryColor.withAlpha(
                                      (0.1 * 255).round(),
                                    )
                                  : null,
                              child: InkWell(
                                onTap: () =>
                                    _toggleOption(groupIndex, option.id),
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
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              option.value,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w500,
                                              ),
                                            ),
                                            if (option.durationModifier > 0)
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
                                            fontSize: 14,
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
                          SizedBox(height: 12),
                        ],
                      );
                    }),
                  ],
                ],
              ),
            ),

            const Divider(height: 1),

            // Bottom section with total and confirm button
            Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Total price display
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        tr('label.total'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        currency.formatPrice(_calculateTotalPrice()),
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Confirm button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: selectedVariant == null
                          ? null
                          : () {
                              // Create a new service with the selected variant's price and options
                              final updatedService = Service(
                                id: widget.service.id,
                                name: variants.length > 1
                                    ? '${widget.service.name} (${selectedVariant!.name})'
                                    : widget.service.name,
                                category: widget.service.category,
                                description: widget.service.description,
                                price: _calculateTotalPrice(),
                                photoUrl: widget.service.photoUrl,
                                duration: widget.service.duration,
                                options: widget.service.options,
                              );

                              Navigator.of(context).pop();
                              widget.onVariantSelected(updatedService);
                            },
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        tr('button.add_to_booking'),
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ServiceVariant {
  final String name;
  final double price;

  ServiceVariant({required this.name, required this.price});

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ServiceVariant &&
          runtimeType == other.runtimeType &&
          name == name &&
          price == other.price;

  @override
  int get hashCode => name.hashCode ^ price.hashCode;
}
