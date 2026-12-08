class CurrencyFormatter {
  const CurrencyFormatter._();

  static const double usdToIdrRate = 16000;

  static int toIdr(double usdAmount) {
    return (usdAmount * usdToIdrRate).round();
  }

  static String formatIdrFromUsd(double usdAmount) {
    return formatIdr(toIdr(usdAmount));
  }

  static String formatIdr(num idrAmount) {
    final rounded = idrAmount.round();
    final isNegative = rounded < 0;
    final digits = rounded.abs().toString();
    final buffer = StringBuffer();

    for (var i = 0; i < digits.length; i++) {
      final remaining = digits.length - i;
      if (i > 0 && remaining % 3 == 0) {
        buffer.write('.');
      }
      buffer.write(digits[i]);
    }

    return '${isNegative ? '-' : ''}Rp${buffer.toString()}';
  }
}

