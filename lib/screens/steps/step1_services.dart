import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../models/booking_models.dart';
import '../../providers/currency_provider.dart';

class Step1ServiceSelection extends StatefulWidget {
  final dynamic servicesData; // Raw data from API, could be Map or List
  final BookingDraft bookingDraft;
  final Function(BookingDraft) onUpdate;

  const Step1ServiceSelection({
    super.key,
    required this.servicesData,
    required this.bookingDraft,
    required this.onUpdate,
  });

  @override
  State<Step1ServiceSelection> createState() => _Step1ServiceSelectionState();
}

class _Step1ServiceSelectionState extends State<Step1ServiceSelection> {
  final Map<String, List<Service>> _categorizedServices = {};

  @override
  void initState() {
    super.initState();
    _parseServices();
  }

  void _parseServices() {
    _categorizedServices.clear();

    final data = widget.servicesData;
    print('Step1: Parsing services data, type: ${data.runtimeType}');

    // Handle if data is a List containing a single Map (wrapped by parent)
    if (data is List && data.length == 1 && data.first is Map) {
      print('Step1: Unwrapping single Map from List');
      final unwrapped = data.first as Map;
      unwrapped.forEach((key, value) {
        if (value is List) {
          print('Step1: Found category "$key" with ${value.length} services');
          List<Service> services = value
              .map((s) => Service.fromJson(s as Map<String, dynamic>))
              .toList();
          _categorizedServices[key.toString()] = services;
        }
      });
      return;
    }

    if (data is Map) {
      // Direct map from API: {"Category": [List of services]}
      print('Step1: Data is Map with keys: ${data.keys}');
      data.forEach((key, value) {
        if (key != 'data' && value is List) {
          print(
            'Step1: Processing category "$key" with ${value.length} services',
          );
          List<Service> services = value
              .map((s) => Service.fromJson(s as Map<String, dynamic>))
              .toList();
          _categorizedServices[key.toString()] = services;
        }
      });
    } else if (data is List) {
      print('Step1: Data is List with ${data.length} items');

      if (data.isNotEmpty) {
        if (data.first is Map && data.first.containsKey('services')) {
          // Docs structure: [{category: "...", services: [...]}]
          print('Step1: List contains category objects');
          for (var item in data) {
            String catName = item['category'] ?? 'Others';
            if (item['services'] is List) {
              List<Service> services = (item['services'] as List)
                  .map((s) => Service.fromJson(s as Map<String, dynamic>))
                  .toList();
              _categorizedServices[catName] = services;
            }
          }
        } else {
          // Flat list of services
          print('Step1: Flat list of services');
          for (var item in data) {
            Service s = Service.fromJson(item as Map<String, dynamic>);
            if (!_categorizedServices.containsKey(s.category)) {
              _categorizedServices[s.category] = [];
            }
            _categorizedServices[s.category]!.add(s);
          }
        }
      }
    }

    print('Step1: Parsed ${_categorizedServices.length} categories');
    _categorizedServices.forEach((key, value) {
      print('  - $key: ${value.length} services');
    });
  }

  void _toggleService(Service service) {
    setState(() {
      if (widget.bookingDraft.selectedServices.any((s) => s.id == service.id)) {
        widget.bookingDraft.selectedServices.removeWhere(
          (s) => s.id == service.id,
        );
      } else {
        widget.bookingDraft.selectedServices.add(service);
      }
      widget.onUpdate(widget.bookingDraft);
    });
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
    if (_categorizedServices.isEmpty) {
      return const Center(child: Text("No services available."));
    }

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16.0),
            children: [
              const Text(
                "Choose Your Service",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text("Select multiple if needed. Tap to select/deselect."),
              const SizedBox(height: 16),
              ..._categorizedServices.entries.map((entry) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8.0),
                      child: Text(
                        entry.key,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).primaryColor,
                        ),
                      ),
                    ),
                    ...entry.value.map((service) {
                      final isSelected = widget.bookingDraft.selectedServices
                          .any((s) => s.id == service.id);
                      final durationText = _formatDuration(service.duration);

                      return Card(
                        elevation: isSelected ? 4 : 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: isSelected
                              ? BorderSide(
                                  color: Theme.of(context).primaryColor,
                                  width: 2,
                                )
                              : BorderSide.none,
                        ),
                        color: isSelected
                            ? Theme.of(context).primaryColor.withOpacity(0.05)
                            : null,
                        margin: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          onTap: () => _toggleService(service),
                          borderRadius: BorderRadius.circular(12),
                          child: Padding(
                            padding: const EdgeInsets.all(12.0),
                            child: Row(
                              children: [
                                // Service image
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    service.photoUrl ?? '',
                                    width: 80,
                                    height: 80,
                                    fit: BoxFit.cover,
                                    loadingBuilder: (context, child, loadingProgress) {
                                      if (loadingProgress == null) return child;
                                      return Container(
                                        width: 80,
                                        height: 80,
                                        decoration: BoxDecoration(
                                          color: Theme.of(
                                            context,
                                          ).primaryColor.withOpacity(0.05),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Center(
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                            value:
                                                loadingProgress
                                                        .expectedTotalBytes !=
                                                    null
                                                ? loadingProgress
                                                          .cumulativeBytesLoaded /
                                                      loadingProgress
                                                          .expectedTotalBytes!
                                                : null,
                                          ),
                                        ),
                                      );
                                    },
                                    errorBuilder: (c, o, s) => Container(
                                      width: 80,
                                      height: 80,
                                      decoration: BoxDecoration(
                                        color: Theme.of(
                                          context,
                                        ).primaryColor.withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Icon(
                                        Icons.cleaning_services,
                                        size: 40,
                                        color: Theme.of(context).primaryColor,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        service.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      if (service.description.isNotEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(
                                            top: 4.0,
                                          ),
                                          child: Text(
                                            service.description,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: Colors.grey[600],
                                            ),
                                          ),
                                        ),
                                      const SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Consumer<CurrencyProvider>(
                                            builder: (context, currency, _) =>
                                                Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal: 12,
                                                        vertical: 6,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: Theme.of(
                                                      context,
                                                    ).primaryColor,
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                          20,
                                                        ),
                                                  ),
                                                  child: Text(
                                                    currency.formatPrice(
                                                      service.price,
                                                    ),
                                                    style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 15,
                                                      color: Colors.white,
                                                    ),
                                                  ),
                                                ),
                                          ),
                                          if (durationText.isNotEmpty) ...[
                                            const SizedBox(width: 12),
                                            Icon(
                                              Icons.access_time,
                                              size: 16,
                                              color: Colors.grey[600],
                                            ),
                                            const SizedBox(width: 4),
                                            Text(
                                              durationText,
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: Colors.grey[600],
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                if (isSelected)
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Theme.of(context).primaryColor,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.check,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  )
                                else
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      border: Border.all(
                                        color: Colors.grey[300]!,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.add,
                                      color: Colors.grey[400],
                                      size: 20,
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
        // Bottom price summary
        if (widget.bookingDraft.selectedServices.isNotEmpty)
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
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${widget.bookingDraft.selectedServices.length} Service${widget.bookingDraft.selectedServices.length > 1 ? 's' : ''} Selected',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Consumer<CurrencyProvider>(
                          builder: (context, currency, _) => Text(
                            'Total: ${currency.formatPrice(widget.bookingDraft.totalEstimate)}',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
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
