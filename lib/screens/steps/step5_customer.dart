import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../models/booking_models.dart';

class Step5CustomerInfo extends StatefulWidget {
  final BookingDraft bookingDraft;
  final Function(BookingDraft) onUpdate;

  const Step5CustomerInfo({
    super.key,
    required this.bookingDraft,
    required this.onUpdate,
  });

  @override
  State<Step5CustomerInfo> createState() => _Step5CustomerInfoState();
}

class _Step5CustomerInfoState extends State<Step5CustomerInfo> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _emailController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _nameController.text = widget.bookingDraft.fullName;
    _phoneController.text = widget.bookingDraft.phone;
    _emailController.text = widget.bookingDraft.email;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _updateDraft() {
    widget.bookingDraft.fullName = _nameController.text;
    widget.bookingDraft.phone = _phoneController.text;
    widget.bookingDraft.email = _emailController.text;
    widget.onUpdate(widget.bookingDraft);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            tr('customer.title'),
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(tr('customer.prompt')),
          const SizedBox(height: 16),

          const SizedBox(height: 16),

          // Full Name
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
                        tr('customer.full_name.title'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(tr('label.required_marker'), style: const TextStyle(color: Colors.red)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: tr('customer.full_name.label'),
                      hintText: tr('customer.full_name.hint'),
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.person_outline),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return tr('validation.enter_name');
                      }
                      if (value.trim().length < 2) {
                        return tr('validation.name_min_length');
                      }
                      return null;
                    },
                    onChanged: (_) => _updateDraft(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Phone
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.phone, color: Theme.of(context).primaryColor),
                      const SizedBox(width: 8),
                      Text(
                        tr('customer.phone.title'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(tr('label.required_marker'), style: const TextStyle(color: Colors.red)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _phoneController,
                    decoration: InputDecoration(
                      labelText: tr('customer.phone.label'),
                      hintText: tr('customer.phone.hint'),
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.phone_android),
                    ),
                    keyboardType: TextInputType.phone,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return tr('validation.enter_phone');
                      }
                      if (value.trim().length < 8) {
                        return tr('validation.invalid_phone');
                      }
                      return null;
                    },
                    onChanged: (_) => _updateDraft(),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('customer.phone.whatsapp_note'),
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Email
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.email, color: Theme.of(context).primaryColor),
                      const SizedBox(width: 8),
                      Text(
                        tr('customer.email.title'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        tr('optional'),
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _emailController,
                    decoration: InputDecoration(
                      labelText: tr('customer.email.label'),
                      hintText: tr('customer.email.hint'),
                      border: const OutlineInputBorder(),
                      prefixIcon: const Icon(Icons.email_outlined),
                    ),
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value != null && value.isNotEmpty) {
                        if (!value.contains('@') || !value.contains('.')) {
                          return tr('validation.invalid_email');
                        }
                      }
                      return null;
                    },
                    onChanged: (_) => _updateDraft(),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr('customer.email.note'),
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 24),

          // Privacy note
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.green.withAlpha((0.1 * 255).round()),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Colors.green.withAlpha((0.3 * 255).round()),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.lock, color: Colors.green[700]),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    tr('customer.privacy_note'),
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  bool validate() {
    return _formKey.currentState?.validate() ?? false;
  }
}
