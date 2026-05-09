import 'package:audioplayers/audioplayers.dart';

class SoundService {
  static final AudioPlayer _player = AudioPlayer();
  // Separate channel for short reward cues so they layer on top of the
  // base correct/wrong sound instead of interrupting it.
  static final AudioPlayer _overlay = AudioPlayer();
  static bool enabled = true;

  static Future<void> _play(String file) async {
    if (!enabled) return;
    try {
      await _player.stop();
      await _player.play(AssetSource('sounds/$file'));
    } catch (_) {
      // Silently ignore audio errors
    }
  }

  static Future<void> _playOverlay(String file) async {
    if (!enabled) return;
    try {
      await _overlay.stop();
      await _overlay.play(AssetSource('sounds/$file'));
    } catch (_) {
      // Silently ignore audio errors
    }
  }

  static Future<void> correct() => _play('correct.wav');
  static Future<void> wrong() => _play('wrong.wav');
  static Future<void> xpGain() => _playOverlay('xp_gain.wav');
  static Future<void> levelUp() => _play('level_up.wav');
  static Future<void> badge() => _play('badge.wav');
  static Future<void> missionComplete() => _play('mission_complete.wav');
  static Future<void> quizStart() => _play('quiz_start.wav');
  static Future<void> combo() => _play('combo.wav');
  static Future<void> perfect() => _play('perfect.wav');
  static Future<void> milestone() => _play('combo.wav');
  static Future<void> jump() => _play('correct.wav');
  static Future<void> crash() => _play('wrong.wav');

  static void dispose() {
    _player.dispose();
    _overlay.dispose();
  }
}
