import 'package:flutter/material.dart';

import '../data/sample_data.dart';
import '../data/youtube_api.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/video_player_widget.dart';
import 'video_detail_screen.dart';

class ShortsScreen extends StatefulWidget {
  const ShortsScreen({super.key, this.apiClient});

  final ApiClient? apiClient;

  @override
  State<ShortsScreen> createState() => _ShortsScreenState();
}

class _ShortsScreenState extends State<ShortsScreen> {
  final Set<String> _liked = <String>{};
  final Set<String> _shared = <String>{};
  final Map<String, Video> _details = <String, Video>{};
  final Map<String, String> _detailErrors = <String, String>{};
  final Set<String> _loadingDetails = <String>{};
  final Set<String> _attemptedDetails = <String>{};
  final PageController _pageController = PageController();
  List<ShortItem> _shorts = sampleShorts;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadShorts();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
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
        _currentIndex = 0;
      });
      if (_shorts.isNotEmpty) {
        _loadDetailFor(_shorts.first);
      }
    } catch (_) {
      // Tetap memakai data contoh.
    }
  }

  Future<void> _loadDetailFor(ShortItem short) async {
    final client = widget.apiClient;
    if (client == null ||
        _details.containsKey(short.id) ||
        _detailErrors.containsKey(short.id) ||
        _attemptedDetails.contains(short.id)) {
      return;
    }
    _attemptedDetails.add(short.id);
    setState(() {
      _loadingDetails.add(short.id);
    });
    try {
      final detail = await client.fetchVideoDetail(short.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingDetails.remove(short.id);
        if (detail != null) {
          _details[short.id] = detail;
        }
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingDetails.remove(short.id);
        _detailErrors[short.id] = '$error';
      });
    }
  }

  Video _videoFor(ShortItem short) {
    final detail = _details[short.id];
    if (detail != null) {
      return detail;
    }
    return Video(
      id: short.id,
      title: short.title,
      channelName: short.channelName,
      category: short.category,
      duration: Duration.zero,
      viewsLabel: '',
      uploadedAgo: '',
      description: short.title,
      gradientStart: short.gradientStart,
      gradientEnd: short.gradientEnd,
      thumbnailUrl: short.thumbnailUrl,
    );
  }

  void _openDetail(ShortItem short) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => VideoDetailScreen(
          video: _videoFor(short),
          apiClient: widget.apiClient,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Shorts')),
      body: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.vertical,
        itemCount: _shorts.length,
        onPageChanged: (index) {
          setState(() {
            _currentIndex = index;
          });
          _loadDetailFor(_shorts[index]);
        },
        itemBuilder: (context, index) {
          final short = _shorts[index];
          final liked = _liked.contains(short.id);
          final shared = _shared.contains(short.id);
          final isActive = index == _currentIndex;
          final detail = _details[short.id];
          final streamUrl = detail?.streamUrl;
          final hasStream = streamUrl != null && streamUrl.isNotEmpty;
          final isLoadingDetail = _loadingDetails.contains(short.id);
          final detailError = _detailErrors[short.id];
          String? streamNote;
          if (isActive && !hasStream && detail != null) {
            if (detail.adaptiveOnly) {
              streamNote =
                  'Video ini hanya tersedia dalam format video dan audio terpisah, belum didukung.';
            } else if (detail.cipheredOnly) {
              streamNote =
                  'Video ini hanya tersedia dalam format terenkripsi, jadi tidak bisa diputar.';
            } else {
              streamNote = 'Stream video tidak tersedia untuk short ini.';
            }
          } else if (isActive && detailError != null) {
            streamNote = 'Detail video tidak bisa dimuat: $detailError';
          } else if (isActive && widget.apiClient == null && !hasStream) {
            streamNote = 'Ini short contoh tanpa stream video.';
          }
          if (isActive &&
              widget.apiClient != null &&
              !_attemptedDetails.contains(short.id)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted) {
                _loadDetailFor(short);
              }
            });
          }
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
              if (short.hasThumbnail && !hasStream)
                Positioned.fill(
                  child: Image.network(
                    short.thumbnailUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) =>
                        const SizedBox.shrink(),
                  ),
                ),
              // Hanya halaman aktif yang menginisialisasi pemutar.
              // Halaman lain tidak membangun VideoPlayerWidget, jadi
              // controller-nya tidak dibuat dan tidak memutar.
              if (isActive && streamUrl != null && streamUrl.isNotEmpty)
                Positioned.fill(
                  child: VideoPlayerWidget(
                    key: ValueKey<String>('short-${short.id}'),
                    streamUrl: streamUrl,
                    fillScreen: true,
                  ),
                ),
              if (isActive && isLoadingDetail && !hasStream)
                const Center(child: CircularProgressIndicator()),
              if (!hasStream)
                Center(
                  child: IconButton(
                    onPressed: () => _openDetail(short),
                    icon: const Icon(
                      Icons.play_circle_fill,
                      color: Colors.white70,
                      size: 64,
                    ),
                    tooltip: 'Buka detail',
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
                                content: Text(
                                  'Kamu mengikuti ${short.channelName}.',
                                ),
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
                    if (streamNote != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        streamNote,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                      TextButton(
                        onPressed: () => _openDetail(short),
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white,
                          padding: EdgeInsets.zero,
                        ),
                        child: const Text('Buka detail'),
                      ),
                    ],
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
  const _ShortAction({required this.icon, required this.label, this.onPressed});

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
