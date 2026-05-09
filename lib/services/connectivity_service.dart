import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';

class ConnectivityService {
  static final _controller = StreamController<bool>.broadcast();
  static bool _isOnline = true;
  static Timer? _pollTimer;
  static bool _started = false;

  static Stream<bool> get onlineStream => _controller.stream;
  static bool get isOnline => _isOnline;

  static void start() {
    if (_started) return;
    _started = true;
    _check();
    _pollTimer = Timer.periodic(const Duration(seconds: 8), (_) => _check());
  }

  static void stop() {
    _pollTimer?.cancel();
    _pollTimer = null;
    _started = false;
  }

  static Future<void> _check() async {
    try {
      await FirebaseFirestore.instance
          .doc('settings/global')
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 5));
      _set(true);
    } catch (_) {
      _set(false);
    }
  }

  static void _set(bool online) {
    if (online == _isOnline) return;
    _isOnline = online;
    _controller.add(online);
  }

  static Future<bool> checkNow() async {
    await _check();
    return _isOnline;
  }
}
