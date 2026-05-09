import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/offline_mode_service.dart';

class OfflineBanner extends StatefulWidget {
  const OfflineBanner({super.key});

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  bool _networkDown = false;
  bool _manualOffline = OfflineModeService.isEnabled;
  late StreamSubscription<dynamic> _syncSubscription;
  StreamSubscription<bool>? _manualSubscription;

  @override
  void initState() {
    super.initState();
    // If we receive snapshot-in-sync events, the SDK has a working server
    // round-trip — clear the network-down flag.
    _syncSubscription =
        FirebaseFirestore.instance.snapshotsInSync().listen((_) {
      if (mounted && _networkDown) {
        setState(() => _networkDown = false);
      }
    });

    _manualSubscription = OfflineModeService.stream.listen((on) {
      if (mounted) setState(() => _manualOffline = on);
    });

    _checkConnection();
  }

  Future<void> _checkConnection() async {
    // If the user chose offline, don't probe — the network is intentionally
    // disabled and the probe would always fail.
    if (OfflineModeService.isEnabled) return;
    try {
      await FirebaseFirestore.instance
          .doc('settings/global')
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 5));
      if (mounted && _networkDown) setState(() => _networkDown = false);
    } catch (_) {
      if (mounted && !_networkDown) setState(() => _networkDown = true);
    }
  }

  @override
  void dispose() {
    _syncSubscription.cancel();
    _manualSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_manualOffline && !_networkDown) return const SizedBox.shrink();

    final manual = _manualOffline;
    final color = manual
        ? Colors.amber.shade700.withValues(alpha: 0.95)
        : Colors.redAccent.withValues(alpha: 0.9);
    final icon = manual ? Icons.cloud_off_rounded : Icons.wifi_off;
    final label = manual ? 'OFFLINE MODE — MANUAL' : 'OFFLINE — NO NETWORK';

    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 6),
        color: color,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: Colors.white, size: 16),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.5,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
