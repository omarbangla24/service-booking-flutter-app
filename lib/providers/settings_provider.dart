import 'package:flutter/material.dart';
import '../services/api_service.dart';

class SettingsProvider extends ChangeNotifier {
  String? companyName;
  String? logoUrl;
  bool _isLoading = false;
  String? _error;

  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadSettings() async {
    if (_isLoading || (companyName != null && logoUrl != null)) return;
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await ApiService.getSettings();
      // Expecting keys like 'company_name' and 'logo_url' from API
      companyName = data['company_name']?.toString();
      logoUrl = data['logo_url']?.toString();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
