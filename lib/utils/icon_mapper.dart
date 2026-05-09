import 'package:flutter/material.dart';

class IconMapper {
  static IconData fromString(String name) {
    switch (name) {
      case 'calculate':
        return Icons.calculate;
      case 'science':
        return Icons.science;
      case 'biotech':
        return Icons.biotech;
      case 'public':
        return Icons.public;
      case 'school':
        return Icons.school;
      case 'menu_book':
        return Icons.menu_book;
      case 'quiz':
        return Icons.quiz;
      case 'bar_chart':
        return Icons.bar_chart;
      default:
        return Icons.book;
    }
  }
}
