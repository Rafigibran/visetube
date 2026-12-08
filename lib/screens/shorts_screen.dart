import 'package:flutter/material.dart';

import '../data/sample_data.dart';
import '../data/youtube_api.dart';
import '../models.dart';
import '../theme.dart';

class ShortsScreen extends StatefulWidget {
  const ShortsScreen({super.key, this.apiClient});

  final ApiClient? apiClient;

  @override
  State<ShortsScreen> createState() => _ShortsScreenState();
}

class _ShortsScreenState extends State<ShortsScreen> {
  final Set<String> _liked = <String>{};
  final Set<String> _shared = <String>{};
  bool _isPlaying = true;
  List<ShortItem> _shorts = sampleShorts;

  @override
  void initState() {
    super.initState();
    _loadShorts();
  }

  Future<void> _loadShorts() async {
    final client = widget.apiClient;
    if (client == null) {
      return;
    }
    try {
      final shorts = await client.fetchShorts();
      if (!mounted || shorts.isEmpty) {
        return;
      }
      setState(() {
        _shorts = shorts;
      });
    } catch (_) {
      // Tetap memakai data contoh.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Shorts'),
      ),
      body: PageView.builder(
        scrollDirection: Axis.vertical,
        itemCount: _shorts.length,
        itemBuilder: (context, index) {
          final short = _shorts[index];
          final liked = _liked.contains(short.id);
          final shared = _shared.contains(short.id);
          return Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: <Color>[short.gradientStart, short.gradientEnd],
                  ),
                ),
              ),
              if (short.hasThumbnail)
                Positioned.fill(
                  child: Image.network(
                    short.thumbnailUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                ),
              Center(
                child: IconButton(
                  onPressed: () {
                    setState(() {
                      _isPlaying = !_isPlaying;
                    });
                  },
                  icon: Icon(
                    _isPlaying ? Icons.pause_circle : Icons.play_circle_fill,
                    color: Colors.white70,
                    size: 64,
                  ),
                  tooltip: _isPlaying ? 'Jeda' : 'Putar',
                ),
              ),
              Positioned(
                left: 16,
                right: 80,
                bottom: 32,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      short.title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const CircleAvatar(
                          radius: 14,
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.person,
                            size: 16,
                            color: ViseTubeTheme.background,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(short.channelName)),
                        FilledButton(
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Kamu mengikuti ${short.channelName}.'),
                              ),
                            );
                          },
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: ViseTubeTheme.background,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                          ),
                          child: const Text('Subscribe'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 8,
                bottom: 32,
                child: Column(
                  children: [
                    _ShortAction(
                      icon: liked ? Icons.thumb_up : Icons.thumb_up_outlined,
                      label: '${short.likes + (liked ? 1 : 0)}',
                      onPressed: () {
                        setState(() {
                          if (liked) {
                            _liked.remove(short.id);
                          } else {
                            _liked.add(short.id);
                          }
                        });
                      },
                    ),
                    _ShortAction(
                      icon: Icons.thumb_down_outlined,
                      label: 'Tidak suka',
                      onPressed: () {},
                    ),
                    _ShortAction(
                      icon: Icons.comment_outlined,
                      label: '${short.commentsCount}',
                      onPressed: () {
                        showDialog<void>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Komentar'),
                            content: const Text(
                              'Komentar contoh tersedia di halaman detail video panjang.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.of(context).pop(),
                                child: const Text('Tutup'),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    _ShortAction(
                      icon: shared ? Icons.share : Icons.share_outlined,
                      label: 'Bagikan',
                      onPressed: () {
                        setState(() {
                          if (shared) {
                            _shared.remove(short.id);
                          } else {
                            _shared.add(short.id);
                          }
                        });
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Tautan short disalin ke clipboard.'),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ShortAction extends StatelessWidget {
  const _ShortAction({
    required this.icon,
    required this.label,
    this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          IconButton(
            onPressed: onPressed,
            icon: Icon(icon, color: Colors.white),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: Colors.white),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
