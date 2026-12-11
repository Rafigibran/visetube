import 'dart:async';

import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

String _formatPosition(Duration duration) {
  final totalSeconds = duration.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final minuteText = minutes.toString().padLeft(2, '0');
  final secondText = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:$minuteText:$secondText';
  }
  return '$minutes:$secondText';
}

/// Pemutar video buatan sendiri di atas `video_player`, tanpa chewie.
///
/// Perilaku: setelah inisialisasi berhasil, video langsung diputar
/// (autoplay) di halaman detail dan Shorts, sesuai perilaku aplikasi
/// video pada umumnya. Controller dibuat ulang bila `streamUrl`
/// berubah, dan selalu di-dispose saat widget dilepas.
class VideoPlayerWidget extends StatefulWidget {
  const VideoPlayerWidget({
    super.key,
    required this.streamUrl,
    this.httpHeaders,
    this.autoplay = true,
    this.fillScreen = false,
  });

  final String streamUrl;

  /// Header tambahan dari sumber data, mis. User-Agent untuk HLS.
  final Map<String, String>? httpHeaders;
  final bool autoplay;
  final bool fillScreen;

  @override
  State<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  VideoPlayerController? _controller;
  Future<void>? _initializeFuture;
  String? _error;
  bool _showControls = true;

  @override
  void initState() {
    super.initState();
    _startController(widget.streamUrl);
  }

  @override
  void didUpdateWidget(VideoPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.streamUrl != widget.streamUrl) {
      _startController(widget.streamUrl);
    }
  }

  void _startController(String streamUrl) {
    final oldController = _controller;
    _controller = null;
    _error = null;
    final controller = VideoPlayerController.networkUrl(
      Uri.parse(streamUrl),
      httpHeaders: widget.httpHeaders ?? const <String, String>{},
    );
    _controller = controller;
    _initializeFuture = controller
        .initialize()
        .then((_) {
          if (!mounted || _controller != controller) {
            return;
          }
          controller.addListener(_onControllerChanged);
          if (widget.autoplay) {
            controller.play();
          }
          setState(() {});
        })
        .catchError((Object error) {
          if (!mounted || _controller != controller) {
            return;
          }
          setState(() {
            _error = 'Video tidak bisa diputar: $error';
          });
        });
    if (oldController != null) {
      oldController.removeListener(_onControllerChanged);
      unawaited(oldController.dispose());
    }
    setState(() {});
  }

  void _onControllerChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    final controller = _controller;
    if (controller != null) {
      controller.removeListener(_onControllerChanged);
      unawaited(controller.dispose());
    }
    _controller = null;
    super.dispose();
  }

  Future<void> _retry() async {
    _startController(widget.streamUrl);
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_error != null) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: Container(
          color: Colors.black,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 36),
              const SizedBox(height: 8),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 12),
              FilledButton(onPressed: _retry, child: const Text('Coba lagi')),
            ],
          ),
        ),
      );
    }
    if (controller == null) {
      return const AspectRatio(
        aspectRatio: 16 / 9,
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return FutureBuilder<void>(
      future: _initializeFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(
              color: Colors.black,
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: Colors.white,
                    size: 36,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Video tidak bisa dimuat: ${snapshot.error}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _retry,
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done ||
            !controller.value.isInitialized) {
          return const AspectRatio(
            aspectRatio: 16 / 9,
            child: ColoredBox(
              color: Colors.black,
              child: Center(child: CircularProgressIndicator()),
            ),
          );
        }
        final position = controller.value.position;
        final duration = controller.value.duration;
        final isPlaying = controller.value.isPlaying;
        final video = AspectRatio(
          aspectRatio: controller.value.aspectRatio,
          child: VideoPlayer(controller),
        );
        final body = widget.fillScreen
            ? SizedBox.expand(
                child: FittedBox(fit: BoxFit.cover, child: video),
              )
            : video;
        return GestureDetector(
          onTap: () {
            setState(() {
              _showControls = !_showControls;
            });
          },
          child: Stack(
            alignment: Alignment.center,
            children: [
              body,
              if (controller.value.isBuffering)
                const CircularProgressIndicator(color: Colors.white),
              if (_showControls)
                Positioned.fill(
                  child: ColoredBox(
                    color: Colors.black38,
                    child: Center(
                      child: IconButton(
                        onPressed: () {
                          if (isPlaying) {
                            controller.pause();
                          } else {
                            controller.play();
                          }
                        },
                        icon: Icon(
                          isPlaying
                              ? Icons.pause_circle_filled
                              : Icons.play_circle_fill,
                          color: Colors.white,
                          size: 64,
                        ),
                        tooltip: isPlaying ? 'Jeda' : 'Putar',
                      ),
                    ),
                  ),
                ),
              if (_showControls)
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 8,
                  child: Row(
                    children: [
                      IconButton(
                        onPressed: () {
                          if (isPlaying) {
                            controller.pause();
                          } else {
                            controller.play();
                          }
                        },
                        icon: Icon(
                          isPlaying ? Icons.pause : Icons.play_arrow,
                          color: Colors.white,
                        ),
                        tooltip: isPlaying ? 'Jeda' : 'Putar',
                      ),
                      Text(
                        _formatPosition(position),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                      Expanded(
                        child: Slider(
                          value: duration.inMilliseconds == 0
                              ? 0
                              : (position.inMilliseconds /
                                        duration.inMilliseconds)
                                    .clamp(0.0, 1.0),
                          onChanged: (value) {
                            controller.seekTo(
                              Duration(
                                milliseconds: (value * duration.inMilliseconds)
                                    .round(),
                              ),
                            );
                          },
                        ),
                      ),
                      Text(
                        _formatPosition(duration),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                      IconButton(
                        onPressed: () {
                          if (controller.value.volume > 0) {
                            controller.setVolume(0);
                          } else {
                            controller.setVolume(1);
                          }
                        },
                        icon: Icon(
                          controller.value.volume > 0
                              ? Icons.volume_up
                              : Icons.volume_off,
                          color: Colors.white,
                        ),
                        tooltip: 'Suara',
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
