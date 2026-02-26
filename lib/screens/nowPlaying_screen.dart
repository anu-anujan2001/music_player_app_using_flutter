import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:on_audio_query/on_audio_query.dart';

class NowplayingScreen extends StatefulWidget {
  const NowplayingScreen({
    super.key,
    required this.player,
    required this.songs,
    required this.startIndex,
  });

  final AudioPlayer player;
  final List<SongModel> songs;
  final int startIndex;

  @override
  State<NowplayingScreen> createState() => _NowplayingScreenState();
}

class _NowplayingScreenState extends State<NowplayingScreen> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.startIndex;

    widget.player.currentIndexStream.listen((i) {
      if (!mounted) return;
      if (i != null) setState(() => _currentIndex = i);
    });
  }

  String _format(Duration d) {
    final mm = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final ss = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final song = widget.songs[_currentIndex];

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_ios),
              ),
              const SizedBox(height: 30),

              // 🎵 Artwork
              Center(
                child: QueryArtworkWidget(
                  id: song.id,
                  type: ArtworkType.AUDIO,
                  artworkBorder: BorderRadius.circular(999),
                  nullArtworkWidget: const CircleAvatar(
                    radius: 100,
                    backgroundColor: Colors.blue,
                    child: Icon(Icons.music_note, size: 80, color: Colors.white),
                  ),
                  artworkHeight: 200,
                  artworkWidth: 200,
                ),
              ),

              const SizedBox(height: 30),

              // 🎶 Title + Artist
              Center(
                child: Column(
                  children: [
                    Text(
                      song.displayNameWOExt,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      song.artist ?? "Unknown",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              // ⏱ Slider (position + duration)
              StreamBuilder<Duration>(
                stream: widget.player.positionStream,
                builder: (context, posSnap) {
                  final position = posSnap.data ?? Duration.zero;

                  return StreamBuilder<Duration?>(
                    stream: widget.player.durationStream,
                    builder: (context, durSnap) {
                      final duration = durSnap.data ?? Duration.zero;

                      final max = duration.inMilliseconds.toDouble();
                      final value = position.inMilliseconds.toDouble().clamp(0.0, max == 0 ? 0.0 : max);

                      return Row(
                        children: [
                          Text(_format(position)),
                          Expanded(
                            child: Slider(
                              value: value,
                              min: 0,
                              max: max == 0 ? 1 : max,
                              onChanged: (v) {
                                widget.player.seek(Duration(milliseconds: v.toInt()));
                              },
                            ),
                          ),
                          Text(_format(duration)),
                        ],
                      );
                    },
                  );
                },
              ),

              const SizedBox(height: 20),

              // ⏮ ⏯ ⏭ Controls
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: () async {
                      if (widget.player.hasPrevious) {
                        await widget.player.seekToPrevious();
                      }
                    },
                    icon: const Icon(Icons.skip_previous),
                    iconSize: 45,
                  ),
                  const SizedBox(width: 18),

                  StreamBuilder<PlayerState>(
                    stream: widget.player.playerStateStream,
                    builder: (context, snap) {
                      final state = snap.data;
                      final playing = state?.playing ?? false;
                      final processing = state?.processingState;

                      final isLoading = processing == ProcessingState.loading ||
                          processing == ProcessingState.buffering;

                      return Container(
                        decoration: const BoxDecoration(shape: BoxShape.circle, color: Colors.blue),
                        child: IconButton(
                          onPressed: isLoading
                              ? null
                              : () async {
                                  if (playing) {
                                    await widget.player.pause();
                                  } else {
                                    await widget.player.play();
                                  }
                                },
                          icon: Icon(playing ? Icons.pause : Icons.play_arrow),
                          color: Colors.white,
                          iconSize: 45,
                        ),
                      );
                    },
                  ),

                  const SizedBox(width: 18),
                  IconButton(
                    onPressed: () async {
                      if (widget.player.hasNext) {
                        await widget.player.seekToNext();
                      }
                    },
                    icon: const Icon(Icons.skip_next),
                    iconSize: 45,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}