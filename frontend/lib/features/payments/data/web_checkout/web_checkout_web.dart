import 'dart:js_interop';
import 'web_checkout_result.dart';

@JS('openRazorpayCheckout')
external JSPromise<JSAny?>? _openRazorpayCheckout(JSAny? options);

Future<WebCheckoutResult> openWebCheckout(Map<String, dynamic> options) async {
  try {
    // Wait up to 2.5 seconds for razorpay_bridge.js to load on mobile browsers
    int retries = 0;
    while (retries < 25) {
      try {
        final jsOptions = options.jsify();
        final promise = _openRazorpayCheckout(jsOptions);
        if (promise != null) {
          final jsResult = await promise.toDart;
          final dartResult = jsResult?.dartify();

          if (dartResult is Map) {
            final map = Map<String, dynamic>.from(dartResult);
            return WebCheckoutResult(
              status: map['status'] as String? ?? 'error',
              orderId: map['orderId'] as String?,
              paymentId: map['paymentId'] as String?,
              signature: map['signature'] as String?,
              lastError: map['lastError'] as String?,
              message: map['message'] as String?,
            );
          }
          return const WebCheckoutResult(
            status: 'error',
            message: 'Invalid response from checkout bridge',
          );
        }
      } catch (_) {
        // Bridge function not ready yet, retry
      }
      await Future.delayed(const Duration(milliseconds: 100));
      retries++;
    }

    return const WebCheckoutResult(
      status: 'error',
      message: 'Razorpay checkout script loading timed out. Please check your network connection.',
    );
  } catch (e) {
    return WebCheckoutResult(
      status: 'error',
      message: e.toString(),
    );
  }
}
