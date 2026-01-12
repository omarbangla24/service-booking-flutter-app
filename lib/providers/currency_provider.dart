import 'package:flutter/material.dart';
import '../services/api_service.dart';

/// Currency Provider to manage app-wide currency
class CurrencyProvider extends ChangeNotifier {
  String _currency = 'EUR'; // Default currency
  String _currencySymbol = 'EUR';
  bool _isLoading = false;

  String get currency => _currency;
  String get currencySymbol => _currencySymbol;
  bool get isLoading => _isLoading;

  /// Fetch currency from API
  Future<void> fetchCurrency() async {
    if (_isLoading) return;
    
    _isLoading = true;
    notifyListeners();

    try {
      final data = await ApiService.getCurrency();
      _currency = data['currency'] ?? 'EUR';
      _currencySymbol = data['currency_symbol'] ?? 'EUR';
      print('Currency loaded: $_currencySymbol');
    } catch (e) {
      print('Error loading currency: $e');
      // Keep default values
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Format price with currency symbol
  String formatPrice(dynamic price) {
    final amount = price is String ? double.tryParse(price) ?? 0 : price;
    return '$_currencySymbol ${amount.toStringAsFixed(2)}';
  }

  /// Format price without decimals
  String formatPriceSimple(dynamic price) {
    final amount = price is String ? double.tryParse(price) ?? 0 : price;
    return '$_currencySymbol ${amount.toStringAsFixed(0)}';
  }
}
