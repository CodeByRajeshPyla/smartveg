// Money is always whole paise (int). Only turned into rupees text for display.
// 6687 -> "₹66.87"
String formatRupees(int paise) {
  final rupees = paise ~/ 100;
  final rest = (paise % 100).toString().padLeft(2, '0');
  return '₹$rupees.$rest';
}
