import 'package:flutter/material.dart';
import 'package:music_player_app/screens/nowPlaying_screen.dart';
import 'package:on_audio_query/on_audio_query.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:just_audio/just_audio.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final OnAudioQuery _onAudioQuery = OnAudioQuery();
  final AudioPlayer _player = AudioPlayer();

  @override
  void initState() {
    super.initState();
    requestPermission();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> requestPermission() async {
    if (await Permission.audio.isDenied) {
      await Permission.audio.request();
    }
    if (await Permission.storage.isDenied) {
      await Permission.storage.request();
    }
    setState(() {});
  }

  Future<void> _openAndPlay(List<SongModel> songs, int index) async {
    // build playlist
    final playlist = ConcatenatingAudioSource(
      children: songs
          .where((s) => s.uri != null)
          .map((s) => AudioSource.uri(Uri.parse(s.uri!)))
          .toList(),
    );

    // if some songs had null uri, index may shift:
    final playableSongs = songs.where((s) => s.uri != null).toList();
    final fixedIndex = index.clamp(0, playableSongs.length - 1);

    await _player.setAudioSource(playlist, initialIndex: fixedIndex);
    await _player.play();

    if (!mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NowplayingScreen(
          player: _player,
          songs: playableSongs,
          startIndex: fixedIndex,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Music Player 2026'),
        backgroundColor: Colors.blue,
      ),
      body: FutureBuilder<List<SongModel>>(
        future: _onAudioQuery.querySongs(
          sortType: SongSortType.TITLE,
          orderType: OrderType.ASC_OR_SMALLER,
          uriType: UriType.EXTERNAL,
          ignoreCase: true,
        ),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No Songs Found'));
          }

          final songs = snapshot.data!;

          return ListView.builder(
            itemCount: songs.length,
            itemBuilder: (context, index) {
              final song = songs[index];

              return Padding(
                padding: const EdgeInsets.all(8.0),
                child: Card(
                  elevation: 5,
                  child: ListTile(
                    leading: QueryArtworkWidget(
                      id: song.id,
                      type: ArtworkType.AUDIO,
                      nullArtworkWidget: const Icon(Icons.music_note, size: 40),
                    ),
                    title: Text(
                      song.displayNameWOExt,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text(song.artist ?? "Unknown"),
                    trailing: const Icon(Icons.more_horiz),
                    onTap: () => _openAndPlay(songs, index),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
