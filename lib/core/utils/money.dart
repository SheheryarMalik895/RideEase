import 'package:intl/intl.dart';

/// Every amount in the app is stored in PKR. USD is only a display option.
class Money {
  Money._();

  static const double pkrPerUsd = 280;
  static final NumberFormat _whole = NumberFormat('#,##0');
  static final NumberFormat _cents = NumberFormat('#,##0.00');

  static String pkr(num amount) => 'Rs. ${_whole.format(amount.round())}';

  static String usd(num amountInPkr) =>
      '\$${_cents.format(amountInPkr / pkrPerUsd)}';

  static String format(num amountInPkr, {bool inUsd = false}) =>
      inUsd ? usd(amountInPkr) : pkr(amountInPkr);
}
