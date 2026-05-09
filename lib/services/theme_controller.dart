import 'package:flutter/material.dart';

/// The app is light-only. ThemeController is kept as a no-op so existing
/// callers (settings page, main.dart) keep compiling without changes.
class ThemeController extends ChangeNotifier {
  static final ThemeController instance = ThemeController._();
  ThemeController._();

  ThemeMode get mode => ThemeMode.light;
  bool get isDark => false;

  Future<void> load() async {}

  Future<void> setDark(bool dark) async {
    notifyListeners();
  }

  Future<void> toggle() async {
    notifyListeners();
  }
}
