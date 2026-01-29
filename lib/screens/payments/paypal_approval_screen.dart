import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class PayPalApprovalScreen extends StatefulWidget {
  const PayPalApprovalScreen({
    super.key,
    required this.approvalUrl,
    required this.fallbackOrderId,
    required this.trustedReturnHost,
    required this.amount,
    required this.currency,
  });

  final String approvalUrl;
  final String fallbackOrderId;
  final String trustedReturnHost;
  final String amount;
  final String currency;

  @override
  State<PayPalApprovalScreen> createState() => _PayPalApprovalScreenState();
}

enum _PayPalNavDecision { none, success, cancelled }

class _PayPalApprovalScreenState extends State<PayPalApprovalScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.transparent)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) => setState(() => _isLoading = false),
          onPageStarted: (_) => setState(() => _isLoading = true),
          onNavigationRequest: (request) {
            final decision = _evaluateNavigation(request.url);
            if (decision == _PayPalNavDecision.success) {
              Navigator.of(context).pop(_extractOrderId(request.url));
              return NavigationDecision.prevent;
            }
            if (decision == _PayPalNavDecision.cancelled) {
              Navigator.of(context).pop(null);
              return NavigationDecision.prevent;
            }
            return NavigationDecision.navigate;
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.approvalUrl));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('payment.paypal_checkout_title')),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () => Navigator.of(context).pop(null),
          ),
        ],
      ),
      body: Column(
        children: [
          _PayPalSummaryHeader(
            amount: widget.amount,
            currency: widget.currency,
          ),
          Expanded(
            child: Stack(
              children: [
                WebViewWidget(controller: _controller),
                if (_isLoading)
                  const Center(
                    child: CircularProgressIndicator(),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  _PayPalNavDecision _evaluateNavigation(String url) {
    try {
      final uri = Uri.parse(url);
      if (_hasSuccessSignal(uri)) {
        return _PayPalNavDecision.success;
      }
      if (_hasCancelSignal(uri)) {
        return _PayPalNavDecision.cancelled;
      }
    } catch (_) {
      // Ignore malformed URLs and continue navigation.
    }
    return _PayPalNavDecision.none;
  }

  bool _hasSuccessSignal(Uri uri) {
    final hostMatches = uri.host == widget.trustedReturnHost;
    final hasToken = uri.queryParameters['token']?.isNotEmpty ?? false;
    final hasOrderId = uri.queryParameters['order_id']?.isNotEmpty ?? false;
    final hasPayerId = uri.queryParameters['PayerID']?.isNotEmpty ?? false;
    final status = uri.queryParameters['status']?.toLowerCase();
    final reservationStatus = uri.queryParameters['reservation_status'];
    
    // Check for explicit success path
    if (hostMatches && uri.path.contains('/paypal/success')) {
      return true;
    }
    
    // Check for token + PayerID (standard PayPal redirect)
    if (hostMatches && hasToken && hasPayerId) {
      return true;
    }
    
    if (hostMatches && (hasToken || hasOrderId)) {
      return true;
    }
    if (status == 'success' || reservationStatus == 'paid') {
      return true;
    }
    if (!uri.host.contains('paypal.com') && (hasToken || hasOrderId)) {
      return true;
    }
    return false;
  }

  bool _hasCancelSignal(Uri uri) {
    if (uri.host == widget.trustedReturnHost) {
      final status = uri.queryParameters['status']?.toLowerCase();
      if (status == 'cancelled' || status == 'canceled') {
        return true;
      }
      if (uri.queryParameters['cancel'] == '1') {
        return true;
      }
    }
    if (uri.path.toLowerCase().contains('cancel')) {
      return true;
    }
    return false;
  }

  String _extractOrderId(String? url) {
    if (url == null) return widget.fallbackOrderId;
    try {
      final uri = Uri.parse(url);
      return uri.queryParameters['token'] ??
          uri.queryParameters['order_id'] ??
          widget.fallbackOrderId;
    } catch (_) {
      return widget.fallbackOrderId;
    }
  }
}

class _PayPalSummaryHeader extends StatelessWidget {
  const _PayPalSummaryHeader({
    required this.amount,
    required this.currency,
  });

  final String amount;
  final String currency;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: Theme.of(context).colorScheme.surfaceContainerHighest,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('payment.paypal_amount_due', args: [currency, amount]),
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            tr('payment.paypal_secure_note'),
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).colorScheme.outline,
            ),
          ),
        ],
      ),
    );
  }
}
