String formatRupees(double amount) {
  final isWholeAmount = amount == amount.truncateToDouble();
  final fixed = amount.toStringAsFixed(isWholeAmount ? 0 : 2);
  final parts = fixed.split('.');
  final digits = parts.first;
  if (digits.length <= 3) return '₹$fixed';
  final lastThree = digits.substring(digits.length - 3);
  final remaining = digits.substring(0, digits.length - 3);
  final groups = <String>[];
  var end = remaining.length;
  while (end > 0) {
    final start = (end - 2).clamp(0, end);
    groups.insert(0, remaining.substring(start, end));
    end = start;
  }
  return '₹${groups.join(',')},$lastThree${parts.length == 2 ? '.${parts[1]}' : ''}';
}
