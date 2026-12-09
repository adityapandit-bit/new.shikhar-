import 'package:flutter/material.dart';

IconData subjectIcon(String icon) {
  switch (icon) {
    case 'calculator':
      return Icons.calculate_outlined;
    case 'science':
      return Icons.science_outlined;
    case 'public':
      return Icons.public;
    case 'menu_book':
      return Icons.menu_book_outlined;
    case 'translate':
      return Icons.translate;
    case 'assignment':
      return Icons.assignment_turned_in_outlined;
    default:
      return Icons.book_outlined;
  }
}

Color parseColor(String value, {Color fallback = const Color(0xFF087F5B)}) {
  final hex = value.replaceAll('#', '');
  if (hex.length != 6) return fallback;
  final parsed = int.tryParse(hex, radix: 16);
  return parsed == null ? fallback : Color(0xFF000000 | parsed);
}
