import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';

class AudioPage extends StatefulWidget {
  final String path;
  const AudioPage({super.key, required this.path});

  @override
  _AudioPageState createState() => _AudioPageState();
}

class _AudioPageState extends State<AudioPage> {
  final player = AudioPlayer();
  bool isPlaying = false;

  @override
  void dispose() {
    player.dispose(); // Libère les ressources
    super.dispose();
  }

  void togglePlay() async {
    if (isPlaying) {
      await player.pause();
    } else {
      await player.play(DeviceFileSource(widget.path));
    }
    setState(() {
      isPlaying = !isPlaying;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Lecture Audio")),
      body: Center(
        child: IconButton(
          iconSize: 100,
          icon: Icon(isPlaying ? Icons.pause_circle : Icons.play_circle),
          onPressed: togglePlay,
        ),
      ),
    );
  }
}