import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// User-controlled offline mode for the student side.
///
/// Distinct from "network is down". When the student opts in:
///   - Firestore network is disabled (`disableNetwork`), so all reads come
///     from the local cache and writes queue locally.
///   - Once they opt out (or tap "Sync now"), Firestore reconnects and
///     replays queued writes automatically — the standard Firestore
///     behavior with `persistenceEnabled: true`.
///
/// The preference is persisted, so toggling stays put across launches.
class OfflineModeService {
  static const _prefsKey = 'student.offline_mode';

  static final _controller = StreamController<bool>.broadcast();
  static bool _enabled = false;

  /// Stream of the manual-offline pref. `true` = user has chosen offline.
  static Stream<bool> get stream => _controller.stream;

  /// Current persisted value.
  static bool get isEnabled => _enabled;

  /// Read the persisted preference at startup and apply it. Must be called
  /// after Firebase has been initialized (we touch the Firestore network
  /// state here).
  static Future<void> applyOnStartup() async {
    final prefs = await SharedPreferences.getInstance();
    _enabled = prefs.getBool(_prefsKey) ?? false;
    if (_enabled) {
      try {
        await FirebaseFirestore.instance.disableNetwork();
      } catch (_) {
        // If the call fails (e.g. plugin race), we fall back to "online".
        _enabled = false;
        await prefs.setBool(_prefsKey, false);
      }
    }
    _controller.add(_enabled);
  }

  /// Switch to manual offline mode.
  static Future<void> goOffline() async {
    if (_enabled) return;
    final prefs = await SharedPreferences.getInstance();
    await FirebaseFirestore.instance.disableNetwork();
    _enabled = true;
    await prefs.setBool(_prefsKey, true);
    _controller.add(true);
  }

  /// Leave manual offline mode. Firestore reconnects and any writes queued
  /// while offline replay automatically.
  static Future<void> goOnline() async {
    if (!_enabled) return;
    final prefs = await SharedPreferences.getInstance();
    await FirebaseFirestore.instance.enableNetwork();
    _enabled = false;
    await prefs.setBool(_prefsKey, false);
    _controller.add(false);
  }

  /// Manual sync trigger that works whether or not the user is currently
  /// in offline mode. Briefly enables the network, waits for queued writes
  /// to flush, then restores whichever mode the user was in.
  ///
  /// Returns `true` on success, `false` if Firestore couldn't reach the
  /// server (we re-disable the network in either case if [_enabled]).
  static Future<bool> syncNow({Duration timeout = const Duration(seconds: 20)}) async {
    final wasOffline = _enabled;
    try {
      await FirebaseFirestore.instance.enableNetwork();
      await FirebaseFirestore.instance.waitForPendingWrites().timeout(timeout);
      // Round-trip a tiny read to confirm the server is actually reachable.
      await FirebaseFirestore.instance
          .doc('settings/global')
          .get(const GetOptions(source: Source.server))
          .timeout(timeout);
      return true;
    } catch (_) {
      return false;
    } finally {
      if (wasOffline) {
        try {
          await FirebaseFirestore.instance.disableNetwork();
        } catch (_) {
          // If we can't re-disable, fall through — pref stays `true`,
          // network is up; goOffline() can retry later.
        }
      }
    }
  }
}
