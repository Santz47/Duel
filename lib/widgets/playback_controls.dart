import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/global_state_provider.dart';
import 'package:audio_service/audio_service.dart';

class PlaybackControls extends ConsumerWidget {
  final AudioHandler audioHandler;

  const PlaybackControls({
    super.key,
    required this.audioHandler,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final globalState = ref.watch(globalStateProvider);

    if (globalState == null) {
      return const SizedBox.shrink();
    }

    return Column(
      children: [
        // Seek bar
        StreamBuilder<Duration>(
          stream: AudioService.position,
          builder: (context, snapshot) {
            final position = snapshot.data ?? Duration.zero;
            final duration = audioHandler.mediaItem.value?.duration ?? Duration.zero;

            return Column(
              children: [
                Slider(
                  value: position.inMilliseconds.toDouble(),
                  max: duration.inMilliseconds.toDouble().clamp(1.0, double.infinity),
                  onChanged: (value) {
                    audioHandler.seek(Duration(milliseconds: value.toInt()));
                  },
                  activeColor: Colors.red,
                  inactiveColor: Colors.grey[800],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDuration(position),
                        style: TextStyle(color: Colors.grey[400], fontSize: 12),
                      ),
                      Text(
                        _formatDuration(duration),
                        style: TextStyle(color: Colors.grey[400], fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 20),
        // Control buttons
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.skip_previous),
              iconSize: 48,
              color: Colors.white,
              onPressed: () => audioHandler.skipToPrevious(),
            ),
            const SizedBox(width: 20),
            // Play/Pause Button
            StreamBuilder<PlaybackState>(
              stream: audioHandler.playbackState,
              builder: (context, snapshot) {
                final playing = snapshot.data?.playing ?? false;
                return Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      colors: [Colors.red[700]!, Colors.red[400]!],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.red.withOpacity(0.5),
                        blurRadius: 20,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: IconButton(
                    icon: Icon(
                      playing ? Icons.pause : Icons.play_arrow,
                    ),
                    iconSize: 48,
                    color: Colors.white,
                    onPressed: () {
                      if (playing) {
                        audioHandler.pause();
                      } else {
                        audioHandler.play();
                      }
                    },
                  ),
                );
              },
            ),
            const SizedBox(width: 20),
            IconButton(
              icon: const Icon(Icons.skip_next),
              iconSize: 48,
              color: Colors.white,
              onPressed: () => audioHandler.skipToNext(),
            ),
          ],
        ),
      ],
    );
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }
}
