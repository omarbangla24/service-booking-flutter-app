import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import '../models/booking_models.dart';
import '../providers/currency_provider.dart';

class ServiceDetailsScreen extends StatefulWidget {
  final Service service;
  final Function(Service selectedVariant) onAddToBooking;

  const ServiceDetailsScreen({
    super.key,
    required this.service,
    required this.onAddToBooking,
  });

  @override
  State<ServiceDetailsScreen> createState() => _ServiceDetailsScreenState();
}

class _ServiceDetailsScreenState extends State<ServiceDetailsScreen> {
  List<ServiceVariant> variants = [];
  ServiceVariant? selectedVariant;
  Map<int, List<int>> selectedOptions = {};

  @override
  void initState() {
    super.initState();
    _parseVariants();
    _initializeOptions();
  }

  void _parseVariants() {
    final description = widget.service.description;
    final regex = RegExp(r'([A-Za-z0-9/\s]+):\s*[€$£]\s*(\d+(?:\.\d{1,2})?)');
    final matches = regex.allMatches(description);

    if (matches.isEmpty) {
      variants.add(
        ServiceVariant(name: 'Standard', price: widget.service.price),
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

      if (variants.isNotEmpty) {
        selectedVariant = variants.first;
      }
    }
  }

  void _initializeOptions() {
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

  String _formatDuration(String duration) {
    try {
      final parts = duration.split(':');
      if (parts.length >= 2) {
        final hours = int.parse(parts[0]);
        final minutes = int.parse(parts[1]);
        if (hours > 0 && minutes > 0) {
          return '${hours}h ${minutes}m';
        } else if (hours > 0) {
          return '${hours}h';
        } else if (minutes > 0) {
          return '${minutes}m';
        }
      }
    } catch (e) {
      // Invalid format
    }
    return '';
  }

  @override
  Widget build(BuildContext context) {
    final currency = Provider.of<CurrencyProvider>(context);

    return Scaffold(
      appBar: AppBar(title: Text(widget.service.name), elevation: 0),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20.0),
              children: [
                // Service Image
                if (widget.service.photoUrl != null)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Image.network(
                      widget.service.photoUrl!,
                      height: 200,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (c, o, s) => Container(
                        height: 200,
                        decoration: BoxDecoration(
                          color: Theme.of(
                            context,
                          ).primaryColor.withAlpha((0.1 * 255).round()),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Icon(
                          Icons.cleaning_services,
                          size: 80,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 20),

                // Service Info
                Text(
                  widget.service.name,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                if (widget.service.description.isNotEmpty)
                  Text(
                    widget.service.description,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey[600],
                      height: 1.5,
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (_formatDuration(
                      widget.service.duration,
                    ).isNotEmpty) ...[
                      Icon(
                        Icons.access_time,
                        size: 18,
                        color: Colors.grey[600],
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _formatDuration(widget.service.duration),
                        style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 24),

                // Variants section
                if (variants.length > 1) ...[
                  Text(
                    tr('services.select_size_type'),
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ...widget.service.options.asMap().entries.map((entry) {
                    final groupIndex = entry.key;
                    final optionGroup = entry.value;

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          optionGroup.name,
                          style: TextStyle(
                            fontSize: 15,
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
                                ? Theme.of(
                                    context,
                                  ).primaryColor.withAlpha((0.1 * 255).round())
                                : null,
                            child: InkWell(
                              onTap: () => _toggleOption(groupIndex, option.id),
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
                        const SizedBox(height: 12),
                      ],
                    );
                  }),
                ],
              ],
            ),
          ),

          // Bottom bar with price and add button
          Container(
            padding: const EdgeInsets.all(20.0),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withAlpha((0.05 * 255).round()),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          tr('label.total_price'),
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 4),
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
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: selectedVariant == null
                          ? null
                          : () {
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
                              widget.onAddToBooking(updatedService);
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
          ),
        ],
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
