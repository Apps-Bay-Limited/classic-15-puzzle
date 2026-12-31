import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

/// Plays the app's short tactile sound effects using a small round-robin pool
/// of low-latency players so rapid sliding and lock chimes overlap cleanly
/// instead of cutting each other off.
abstract final class SoundManager {
  static const int _poolSize = 4;
  static List<AudioPlayer>? _pool;
  static int _nextIndex = 0;

  /// Major pentatonic pitch multipliers (C, D, E, G, A, C+1) for consecutive
  /// tile lock-in combos — turns good play into a subtle musical phrase.
  static const List<double> _pentatonicRates = [
    1.0,
    1.12246,
    1.25992,
    1.49831,
    1.68179,
    2.0,
  ];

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

  static Future<void> playMove({int tileCount = 1, double volume = 0.72}) {
    // Slightly fuller click and subtly warmer pitch when pushing multiple tiles.
    final vol = (volume + (tileCount - 1) * 0.06).clamp(0.0, 0.92);
    final rate = tileCount > 1 ? 0.94 : 1.0;
    return _play('sounds/move.wav', volume: vol, playbackRate: rate);
  }

  static Future<void> playLock({int combo = 1, double volume = 0.78}) {
    final idx = (combo - 1).clamp(0, _pentatonicRates.length - 1);
    return _play(
      'sounds/lock.wav',
      volume: volume,
      playbackRate: _pentatonicRates[idx],
    );
  }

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

  static Future<void> _play(
    String assetPath, {
    double volume = 0.8,
    double playbackRate = 1.0,
  }) async {
    try {
      final player = _acquirePlayer();
      await player.stop();
      await player.setVolume(volume.clamp(0.0, 1.0));
      if (playbackRate != 1.0) {
        await player.setPlaybackRate(playbackRate);
      } else {
        await player.setPlaybackRate(1.0);
      }
      await player.play(AssetSource(assetPath));
    } catch (e) {
      debugPrint('SoundManager: failed to play $assetPath: $e');
    }
  }
}
