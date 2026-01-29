import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

import '../services/api_service.dart';
import '../services/auth_storage.dart';
import '../widgets/custom_bottom_nav_bar.dart';

class BookingManagementScreen extends StatefulWidget {
  const BookingManagementScreen({super.key});

  @override
  State<BookingManagementScreen> createState() =>
      _BookingManagementScreenState();
}

class _BookingManagementScreenState extends State<BookingManagementScreen> {
  final TextEditingController _bookingNumberController =
      TextEditingController();

  Map<String, dynamic>? _bookingDetails;
  bool _isLoadingBooking = false;
  bool _isLoadingLists = false;
  bool _isRescheduling = false;
  String? _errorMessage;

  List<dynamic> _activeReservations = [];
  List<dynamic> _historyReservations = [];

  @override
  void initState() {
    super.initState();
    // Preload the user's active and historical bookings so they don't need to search first.
    _loadRecentBookings();
  }

  @override
  void dispose() {
    _bookingNumberController.dispose();
    super.dispose();
  }

  Future<void> _fetchBooking() async {
    final bookingNumber = _bookingNumberController.text.trim();
    if (bookingNumber.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('booking.enter_number'))),
      );
      return;
    }

    setState(() {
      _isLoadingBooking = true;
      _errorMessage = null;
    });

    try {
      final data = await ApiService.getBookingByNumber(bookingNumber);
      if (!mounted) return;
      setState(() {
        _bookingDetails = data;
      });
      } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
        _bookingDetails = null;
      });
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(tr('error.failed_load_booking', args: [e.toString()]))));
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingBooking = false;
        });
      }
    }
  }

  Future<void> _loadRecentBookings() async {
    setState(() {
      _isLoadingLists = true;
      _errorMessage = null;
    });

    try {
      final userId = await AuthStorage.getUserId();
      if (userId == null) {
        setState(() {
          _errorMessage = tr('auth.user_not_found');
        });
        return;
      }

      final active = await ApiService.getUserReservations(userId);
      final history = await ApiService.getReservationHistory(userId);

      setState(() {
        _activeReservations = active;
        _historyReservations = history;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoadingLists = false;
        });
      }
    }
  }

  Future<void> _rescheduleBooking() async {
    if (_bookingDetails == null) return;
    final bookingNumber = _bookingDetails!['booking_number']?.toString() ?? '';
    if (bookingNumber.isEmpty) return;

    // Pick new date
    final now = DateTime.now();
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );

    if (!mounted) return;

    if (pickedDate == null) return;

    // Pick time slot
    const slots = ['Morning', 'Mid-day', 'Evening'];
    String selectedSlot = slots.first;

    // Simple dialog for slot selection
    final result = await showDialog<String>(
      context: context,
      builder: (context) {
        String tempSlot = selectedSlot;
        return AlertDialog(
          title: Text(tr('select_time_slot')),
          content: StatefulBuilder(
            builder: (context, setStateDialog) {
              return DropdownButton<String>(
                value: tempSlot,
                items: slots
                    .map(
                      (s) => DropdownMenuItem<String>(value: s, child: Text(s)),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val == null) return;
                  setStateDialog(() {
                    tempSlot = val;
                  });
                },
              );
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(tr('button.cancel')),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(tempSlot),
              child: Text(tr('button.ok')),
            ),
          ],
        );
      },
    );

    if (result == null) return;
    selectedSlot = result;

    final String newDate =
        '${pickedDate.year.toString().padLeft(4, '0')}-${pickedDate.month.toString().padLeft(2, '0')}-${pickedDate.day.toString().padLeft(2, '0')}';

    setState(() {
      _isRescheduling = true;
      _errorMessage = null;
    });

    try {
      await ApiService.rescheduleBooking(
        bookingNumber: bookingNumber,
        newBookingDate: newDate,
        newTimeSlot: selectedSlot,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('booking.rescheduled_success'))),
      );
      await _fetchBooking();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.toString();
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('error.reschedule_failed', args: [e.toString()]))),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isRescheduling = false;
        });
      }
    }
  }

  Widget _buildBookingSummary() {
    if (_bookingDetails == null) {
      return const SizedBox.shrink();
    }

    final data = _bookingDetails!;

    return Card(
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${tr('booking.id_label')} #${data['id'] ?? data['booking_id'] ?? '-'}: ${data['booking_number'] ?? '-'}',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('${tr('booking.name_label')}: ${data['name'] ?? '-'}'),
            Text('${tr('booking.date_label')}: ${data['booking_date'] ?? '-'}'),
            Text('${tr('booking.status_label')}: ${data['status'] ?? '-'}'),
            Text('${tr('booking.payment_label')}: ${data['payment_status'] ?? '-'}'),
            Text('${tr('booking.total_label')}: ${data['total_amount'] ?? '-'}'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: ElevatedButton.icon(
                    onPressed: null,
                    icon: const Icon(Icons.cancel),
                    label: Text(tr('booking.cancel_booking')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                    child: OutlinedButton.icon(
                    onPressed: _isRescheduling ? null : _rescheduleBooking,
                    icon: const Icon(Icons.schedule),
                    label: _isRescheduling
                        ? const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(tr('booking.reschedule')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReservationSection(String title, List<dynamic> items) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text(
          title,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...items.map((item) {
          final id =
              item['id']?.toString() ?? item['booking_id']?.toString() ?? '-';
          final bookingNumber = item['booking_number']?.toString() ?? '-';
          final date = item['booking_date']?.toString() ?? '-';
          final status = item['status']?.toString() ?? '-';
          final total = item['total_amount']?.toString() ?? '-';

              return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              title: Text('${tr('booking.id_label')} #$id: $bookingNumber'),
              subtitle: Text('${tr('booking.date_label')}: $date  •  ${tr('booking.status_label')}: $status'),
              trailing: Text(total),
              onTap: () {
                setState(() {
                  _bookingDetails = Map<String, dynamic>.from(item);
                });
              },
            ),
          );
        }),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('booking.dashboard_title')),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isLoadingLists ? null : _loadRecentBookings,
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('booking.find_title'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(tr('booking.find_hint')),
              const SizedBox(height: 16),
              TextField(
                controller: _bookingNumberController,
                decoration: InputDecoration(
                  labelText: tr('booking.number_label'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoadingBooking ? null : _fetchBooking,
                  child: _isLoadingBooking
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(tr('booking.get_details')),
                ),
              ),
              const SizedBox(height: 16),
              if (_isLoadingLists)
                const Center(child: CircularProgressIndicator()),
              if (!_isLoadingLists) ...[
                _buildReservationSection(
                  tr('booking.upcoming_title'),
                  _activeReservations,
                ),
                _buildReservationSection(
                  tr('booking.past_title'),
                  _historyReservations,
                ),
              ],
              if (_errorMessage != null) ...[
                const SizedBox(height: 8),
                Text(_errorMessage!, style: const TextStyle(color: Colors.red)),
              ],
              _buildBookingSummary(),
            ],
          ),
        ),
      ),
      // Bottom navigation similar to booking wizard
      bottomNavigationBar: CustomBottomNavigationBar(
        currentIndex: 1,
        onTap: (_) {},
      ),
    );
  }
}
