import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class RingtoneService {
  final AudioPlayer _player = AudioPlayer();
  bool _isPlaying = false;

  Future<void> playIncoming() async {
    if (_isPlaying) return;
    _isPlaying = true;
    try {
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.play(AssetSource('sounds/ringtone.mp3'));
    } catch (e) {
      debugPrint(' Ringtone play failed: $e');
      _isPlaying = false;
    }
  }

  Future<void> playMatchSound() async {
    try {
      final player = AudioPlayer();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.play(AssetSource('sounds/ringtone.mp3'));
      Future.delayed(const Duration(seconds: 2), () {
        player.dispose();
      });
    } catch (e) {
      debugPrint('Match sound play failed: $e');
    }
  }

  Future<void> stop() async {
    if (!_isPlaying) return;
    _isPlaying = false;
    try {
      await _player.stop();
    } catch (_) {}
  }

  void dispose() {
    _player.dispose();
  }
}