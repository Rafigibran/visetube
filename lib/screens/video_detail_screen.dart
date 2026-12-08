import 'package:flutter/material.dart';

import '../data/sample_data.dart';
import '../data/youtube_api.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';

enum _Vote { none, like, dislike }

class VideoDetailScreen extends StatefulWidget {
  const VideoDetailScreen({super.key, required this.video, this.apiClient});

  final Video video;
  final ApiClient? apiClient;

  @override
  State<VideoDetailScreen> createState() => _VideoDetailScreenState();
}

class _VideoDetailScreenState extends State<VideoDetailScreen> {
  bool _isPlaying = false;
  bool _subscribed = false;
  bool _saved = false;
  bool _descriptionExpanded = false;
  _Vote _vote = _Vote.none;
  Video? _detailVideo;
  bool _loadingDetail = false;
  String? _detailError;

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  Future<void> _loadDetail() async {
    final client = widget.apiClient;
    if (client == null ||
        widget.video.hasStreamUrl ||
        widget.video.cipheredOnly) {
      return;
    }
    setState(() {
      _loadingDetail = true;
    });
    try {
      final detail = await client.fetchVideoDetail(widget.video.id);
      if (!mounted) {
        return;
      }
      setState(() {
        if (detail != null && (detail.hasStreamUrl || detail.cipheredOnly)) {
          _detailVideo = detail;
        }
        _loadingDetail = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingDetail = false;
        _detailError = '$error';
      });
    }
  }

  int get _likeCount {
    if (_vote == _Vote.like) {
      return widget.video.likeCount + 1;
    }
    return widget.video.likeCount;
  }

  void _openVideo(Video video) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => VideoDetailScreen(
          video: video,
          apiClient: widget.apiClient,
        ),
      ),
    );
  }

  String? get _streamNote {
    if (widget.apiClient == null) {
      return null;
    }
    final detail = _detailVideo;
    if (_loadingDetail) {
      return 'Memuat info stream...';
    }
    if (_detailError != null) {
      return 'Detail stream tidak bisa dimuat: $_detailError';
    }
    if (detail != null && detail.hasStreamUrl) {
      return 'Stream langsung tersedia (URL tanpa cipher). Pemutaran video belum diimplementasikan di v1.1, jadi tombol putar masih placeholder.';
    }
    if (detail != null && detail.cipheredOnly) {
      return 'Video ini hanya tersedia dalam format terenkripsi (signatureCipher). ViseTube v1.1 tidak mendekripsi signature, jadi video tidak bisa diputar.';
    }
    if (widget.video.hasStreamUrl) {
      return 'Stream langsung tersedia (URL tanpa cipher). Pemutaran video belum diimplementasikan di v1.1, jadi tombol putar masih placeholder.';
    }
    if (widget.video.cipheredOnly) {
      return 'Video ini hanya tersedia dalam format terenkripsi (signatureCipher). ViseTube v1.1 tidak mendekripsi signature, jadi video tidak bisa diputar.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final video = widget.video;
    final channel = channelForVideo(video);
    final upNext = sampleVideos.where((item) => item.id != video.id).toList();
    return Scaffold(
      appBar: AppBar(
        title: const ViseTubeWordmark(fontSize: 17),
        actions: const [
          IconButton(
            onPressed: null,
            icon: Icon(Icons.cast),
            tooltip: 'Cast',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                GradientThumbnail(
                  start: video.gradientStart,
                  end: video.gradientEnd,
                  aspectRatio: 16 / 9,
                  durationLabel: video.formattedDuration,
                  showPlayIcon: false,
                  thumbnailUrl: video.thumbnailUrl,
                ),
                Positioned.fill(
                  child: Center(
                    child: IconButton(
                      onPressed: () {
                        setState(() {
                          _isPlaying = !_isPlaying;
                        });
                      },
                      icon: Icon(
                        _isPlaying ? Icons.pause_circle_filled : Icons.play_circle_fill,
                        color: Colors.white,
                        size: 64,
                      ),
                      tooltip: _isPlaying ? 'Jeda' : 'Putar',
                    ),
                  ),
                ),
              ],
            ),
            if (_streamNote != null) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: ViseTubeTheme.surface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(_streamNote!),
                ),
              ),
            ],
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    video.title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${video.viewsLabel} . ${video.uploadedAgo}',
                    style: const TextStyle(color: ViseTubeTheme.textSecondary),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      ChannelAvatar(
                        name: channel.name,
                        color: channel.color,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              channel.name,
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                            Text(
                              channel.subscribers,
                              style: const TextStyle(
                                color: ViseTubeTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton(
                        onPressed: () {
                          setState(() {
                            _subscribed = !_subscribed;
                          });
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: _subscribed
                              ? ViseTubeTheme.chipBackground
                              : Colors.white,
                          foregroundColor: _subscribed
                              ? Colors.white
                              : ViseTubeTheme.background,
                        ),
                        child: Text(_subscribed ? 'Sudah Langganan' : 'Subscribe'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _ActionChip(
                          icon: _vote == _Vote.like
                              ? Icons.thumb_up
                              : Icons.thumb_up_outlined,
                          label: '$_likeCount',
                          selected: _vote == _Vote.like,
                          onPressed: () {
                            setState(() {
                              _vote = _vote == _Vote.like ? _Vote.none : _Vote.like;
                            });
                          },
                        ),
                        const SizedBox(width: 8),
                        _ActionChip(
                          icon: _vote == _Vote.dislike
                              ? Icons.thumb_down
                              : Icons.thumb_down_outlined,
                          label: 'Tidak suka',
                          selected: _vote == _Vote.dislike,
                          onPressed: () {
                            setState(() {
                              _vote = _vote == _Vote.dislike
                                  ? _Vote.none
                                  : _Vote.dislike;
                            });
                          },
                        ),
                        const SizedBox(width: 8),
                        _ActionChip(
                          icon: Icons.share_outlined,
                          label: 'Bagikan',
                          onPressed: () {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Tautan video disalin ke clipboard.'),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                        _ActionChip(
                          icon: _saved ? Icons.bookmark : Icons.bookmark_border,
                          label: _saved ? 'Tersimpan' : 'Simpan',
                          selected: _saved,
                          onPressed: () {
                            setState(() {
                              _saved = !_saved;
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () {
                      setState(() {
                        _descriptionExpanded = !_descriptionExpanded;
                      });
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ViseTubeTheme.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _descriptionExpanded
                                ? video.description
                                : '${video.description} ... selengkapnya',
                            maxLines: _descriptionExpanded ? null : 3,
                            overflow: _descriptionExpanded
                                ? TextOverflow.visible
                                : TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _descriptionExpanded ? 'Tutup deskripsi' : 'Lihat deskripsi',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Komentar',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  for (final comment in sampleComments)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: ChannelAvatar(
                        name: comment.author,
                        color: ViseTubeTheme.surfaceLight,
                        radius: 18,
                      ),
                      title: Text(
                        '${comment.author} . ${comment.timeAgo}',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(comment.text),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.thumb_up_outlined, size: 16),
                          const SizedBox(width: 4),
                          Text('${comment.likes}'),
                        ],
                      ),
                    ),
                  const SizedBox(height: 24),
                  const Text(
                    'Up Next',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  for (final next in upNext)
                    InkWell(
                      onTap: () => _openVideo(next),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            SizedBox(
                              width: 150,
                              child: GradientThumbnail(
                                start: next.gradientStart,
                                end: next.gradientEnd,
                                aspectRatio: 16 / 9,
                                durationLabel: next.formattedDuration,
                                thumbnailUrl: next.thumbnailUrl,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    next.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${next.channelName}\n${next.viewsLabel} . ${next.uploadedAgo}',
                                    style: const TextStyle(
                                      color: ViseTubeTheme.textSecondary,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.icon,
    required this.label,
    this.selected = false,
    this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor:
            selected ? Colors.white : ViseTubeTheme.chipBackground,
        foregroundColor:
            selected ? ViseTubeTheme.background : Colors.white,
      ),
      icon: Icon(icon, size: 18),
      label: Text(label),
    );
  }
}
