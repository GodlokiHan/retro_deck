import 'dart:io';
import 'dart:typed_data';

import 'package:audio_service/audio_service.dart';
import 'package:media_kit/media_kit.dart';
import 'package:path_provider/path_provider.dart';

class RetroAudioHandler extends BaseAudioHandler with SeekHandler {
  final Player player;
  void Function()? onSkipNext;
  void Function()? onSkipPrevious;

  RetroAudioHandler(this.player) {
    player.stream.playing.listen((_) => _broadcastState());
    player.stream.position.listen((_) => _broadcastState());
    player.stream.buffering.listen((_) => _broadcastState());
    player.stream.duration.listen((dur) {
      final current = mediaItem.value;
      if (current != null && dur > Duration.zero) {
        mediaItem.add(current.copyWith(duration: dur));
      }
    });
    player.stream.completed.listen((done) {
      if (done) {
        onSkipNext?.call();
      }
    });
  }

  Future<void> setCurrentTrack({
    required String id,
    required String title,
    Uint8List? artBytes,
  }) async {
    Uri? artUri;
    if (artBytes != null && artBytes.isNotEmpty) {
      try {
        final tmp = await getTemporaryDirectory();
        final file = File('${tmp.path}/retrodeck_lockscreen_art.jpg');
        await file.writeAsBytes(artBytes, flush: true);
        artUri = file.uri;
      } catch (_) {}
    }

    mediaItem.add(
      MediaItem(id: id, album: 'RetroDeck', title: title, artUri: artUri),
    );
  }

  void _broadcastState() {
    final playing = player.state.playing;
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.stop,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 3],
        processingState: player.state.buffering
            ? AudioProcessingState.buffering
            : AudioProcessingState.ready,
        playing: playing,
        updatePosition: player.state.position,
        bufferedPosition: player.state.buffer,
        speed: player.state.rate,
      ),
    );
  }

  @override
  Future<void> play() => player.play();

  @override
  Future<void> pause() => player.pause();

  @override
  Future<void> stop() async {
    await player.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> skipToNext() async => onSkipNext?.call();

  @override
  Future<void> skipToPrevious() async => onSkipPrevious?.call();
}
