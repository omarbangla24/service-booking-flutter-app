import 'dart:developer' as developer;

/// Lightweight analytics helper for logging payment checkpoints.
class AnalyticsLogger {
  AnalyticsLogger._();

  static void logPayPalOrder({
    required String reservationId,
    required String orderId,
    required String stage,
  }) {
    final message =
        'payPalStage=$stage reservationId=$reservationId orderId=$orderId';
    developer.log(message, name: 'Analytics');
  }
}
