import 'package:flutter/material.dart';
import '../services/connectivity_service.dart';

enum SaveStatus { success, offline, error }

void showSaveSnackbar(
  BuildContext context, {
  required SaveStatus status,
  String? entity,
  String? error,
}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger.clearSnackBars();

  final (icon, bg, msg) = switch (status) {
    SaveStatus.success => (
      Icons.check_circle,
      Colors.green.shade700,
      "${entity ?? 'Changes'} saved",
    ),
    SaveStatus.offline => (
      Icons.cloud_off,
      Colors.orange.shade800,
      "${entity ?? 'Changes'} saved offline — will sync when online",
    ),
    SaveStatus.error => (
      Icons.error,
      Colors.red.shade700,
      "Failed to save${error != null ? ': $error' : ''}",
    ),
  };

  messenger.showSnackBar(
    SnackBar(
      backgroundColor: bg,
      duration: const Duration(seconds: 3),
      behavior: SnackBarBehavior.floating,
      content: Row(
        children: [
          Icon(icon, color: Colors.white, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              msg,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

Future<T?> guardedSave<T>(
  BuildContext context,
  Future<T> Function() action, {
  required String entity,
}) async {
  try {
    final result = await action();
    if (!context.mounted) return result;
    showSaveSnackbar(
      context,
      status: ConnectivityService.isOnline
          ? SaveStatus.success
          : SaveStatus.offline,
      entity: entity,
    );
    return result;
  } catch (e) {
    if (!context.mounted) return null;
    showSaveSnackbar(
      context,
      status: SaveStatus.error,
      entity: entity,
      error: e.toString(),
    );
    return null;
  }
}
