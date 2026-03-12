import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import '../models/iptv_models.dart';

class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key, required this.channel});

  final IptvChannel channel;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  VideoPlayerController? _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    try {
      final controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.channel.streamUrl),
      );
      await controller.initialize();
      await controller.play();
      setState(() => _controller = controller);
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _error =
            'No se pudo reproducir este canal. Prueba con otro stream de la lista.';
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.channel.name)),
      body: Center(
        child: _error != null
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: Text(_error!, textAlign: TextAlign.center),
              )
            : (_controller == null
                ? const CircularProgressIndicator()
                : AspectRatio(
                    aspectRatio: _controller!.value.aspectRatio,
                    child: VideoPlayer(_controller!),
                  )),
      ),
    );
  }
}
