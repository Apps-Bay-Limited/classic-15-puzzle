import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Plays the app's short tactile sound effects using a small round-robin pool
/// of low-latency players so rapid sliding and lock chimes overlap cleanly
/// instead of cutting each other off.
abstract final class SoundManager {
  static const int _poolSize = 4;
  static List<AudioPlayer>? _pool;
  static int _nextIndex = 0;

  static AudioPlayer _acquirePlayer() {
    _pool ??= List<AudioPlayer>.generate(_poolSize, (_) {
      final player = AudioPlayer();
      player.setPlayerMode(PlayerMode.lowLatency);
      return player;
    });
    final player = _pool![_nextIndex];
    _nextIndex = (_nextIndex + 1) % _poolSize;
    return player;
  }

  static Future<void> playMove({double volume = 0.72}) =>
      _play('sounds/move.wav', volume: volume);

  static Future<void> playLock({double volume = 0.78}) =>
      _play('sounds/lock.wav', volume: volume);

  static Future<void> playRowComplete({double volume = 0.85}) =>
      _play('sounds/row_complete.wav', volume: volume);

  static Future<void> playBump({double volume = 0.55}) =>
      _play('sounds/bump.wav', volume: volume);

  static Future<void> playUndo({double volume = 0.68}) =>
      _play('sounds/undo.wav', volume: volume);

  static Future<void> playShuffle({double volume = 0.65}) =>
      _play('sounds/shuffle.wav', volume: volume);

  static Future<void> playVictory({double volume = 0.90}) =>
      _play('sounds/victory.wav', volume: volume);

  static Future<void> _play(String assetPath, {double volume = 0.8}) async {
    try {
      final player = _acquirePlayer();
      await player.stop();
      await player.setVolume(volume.clamp(0.0, 1.0));
      await player.play(AssetSource(assetPath));
    } catch (e) {
      debugPrint('SoundManager: failed to play $assetPath: $e');
    }
  }
}
