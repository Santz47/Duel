import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:audio_service/audio_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../providers/playlist_provider.dart';
import '../providers/global_state_provider.dart';
import '../models/playlist_track.dart';

class PlaylistScreen extends ConsumerWidget {
  final AudioHandler audioHandler;

  const PlaylistScreen({
    super.key,
    required this.audioHandler,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final playlist = ref.watch(playlistProvider);
    final globalState = ref.watch(globalStateProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.grey[900],
        title: const Text('Playlist'),
        centerTitle: true,
      ),
      body: playlist.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.queue_music,
                    size: 80,
                    color: Colors.grey[700],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Playlist is empty',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Search and add music to start',
                    style: TextStyle(
                      color: Colors.grey[700],
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: playlist.length,
              itemBuilder: (context, index) {
                final track = playlist[index];
                return StreamBuilder<MediaItem?>(
                  stream: audioHandler.mediaItem,
                  builder: (context, snapshot) {
                    final currentMediaItem = snapshot.data;
                    final isCurrentTrack = currentMediaItem?.id == track.trackId;

                    return Dismissible(
                      key: Key(track.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Colors.red[700],
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        child: const Icon(
                          Icons.delete,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                      confirmDismiss: (direction) async {
                        return await showDialog(
                          context: context,
                          builder: (context) => AlertDialog(
                            backgroundColor: Colors.grey[900],
                            title: const Text(
                              'Delete Track',
                              style: TextStyle(color: Colors.white),
                            ),
                            content: Text(
                              'Remove "${track.title}" from playlist?',
                              style: TextStyle(color: Colors.grey[400]),
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(context, true),
                                style: TextButton.styleFrom(
                                  foregroundColor: Colors.red,
                                ),
                                child: const Text('Delete'),
                              ),
                            ],
                          ),
                        );
                      },
                      onDismissed: (direction) {
                        ref.read(playlistProvider.notifier).deleteTrack(track.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Deleted: ${track.title}'),
                            backgroundColor: Colors.red[700],
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      child: _PlaylistItem(
                        track: track,
                        isCurrentTrack: isCurrentTrack,
                        onTap: () {
                          // LOCAL PLAYBACK ONLY
                          audioHandler.playFromMediaId(track.trackId);
                        },
                      ),
                    );
                  }
                );
              },
            ),
    );
  }
}

class _PlaylistItem extends StatelessWidget {
  final PlaylistTrack track;
  final bool isCurrentTrack;
  final VoidCallback onTap;

  const _PlaylistItem({
    required this.track,
    required this.isCurrentTrack,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: isCurrentTrack ? Colors.red[900]?.withOpacity(0.3) : null,
        border: isCurrentTrack
            ? Border(
                left: BorderSide(
                  color: Colors.red[700]!,
                  width: 4,
                ),
              )
            : null,
      ),
      child: ListTile(
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: track.thumbnail != null
              ? CachedNetworkImage(
                  imageUrl: track.thumbnail!,
                  width: 56,
                  height: 56,
                  fit: BoxFit.cover,
                  placeholder: (context, url) => Container(
                    width: 56,
                    height: 56,
                    color: Colors.grey[800],
                    child: const Icon(Icons.music_note, color: Colors.grey),
                  ),
                  errorWidget: (context, url, error) => Container(
                    width: 56,
                    height: 56,
                    color: Colors.grey[800],
                    child: const Icon(Icons.music_note, color: Colors.grey),
                  ),
                )
              : Container(
                  width: 56,
                  height: 56,
                  color: Colors.grey[800],
                  child: const Icon(Icons.music_note, color: Colors.grey),
                ),
        ),
        title: Text(
          track.title,
          style: TextStyle(
            color: isCurrentTrack ? Colors.red[300] : Colors.white,
            fontWeight: isCurrentTrack ? FontWeight.bold : FontWeight.normal,
          ),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          track.formattedDuration,
          style: TextStyle(
            color: Colors.grey[500],
            fontSize: 12,
          ),
        ),
        trailing: isCurrentTrack
            ? Icon(
                Icons.equalizer,
                color: Colors.red[400],
              )
            : null,
        onTap: onTap,
      ),
    );
  }
}
