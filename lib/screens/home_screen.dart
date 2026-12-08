import 'package:flutter/material.dart';

import '../data/sample_data.dart';
import '../data/youtube_api.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'video_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onOpenSearch, this.dataSource});

  final VoidCallback onOpenSearch;
  final VideoDataSource? dataSource;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String _selectedCategory = 'Semua';
  List<Video> _allVideos = <Video>[];
  List<ShortItem> _shorts = sampleShorts;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  bool _usedFallback = false;
  String? _liveError;
  String? _continuationToken;

  bool get _isLiveSource => widget.dataSource is ApiClient;

  ApiClient? get _apiClient {
    final source = widget.dataSource;
    return source is ApiClient ? source : null;
  }

  VideoDataSource get _source => widget.dataSource ?? const SampleDataSource();

  @override
  void initState() {
    super.initState();
    _loadVideos();
  }

  Future<void> _loadVideos() async {
    setState(() {
      _loading = true;
      _error = null;
      _liveError = null;
    });
    try {
      final videos = await _source.fetchVideos(
        category: _isLiveSource ? _selectedCategory : 'Semua',
      );
      // Tangkap error Live SEBELUM memuat Shorts, karena pemanggilan
      // Shorts bisa menimpa error terakhir di ApiClient. Banner
      // fallback di bawah memakai error feed video ini, bukan error
      // Shorts.
      final liveError = _apiClient?.lastErrorMessage;
      final usedFallback = _apiClient?.usedFallback ?? false;
      List<ShortItem> shorts = sampleShorts;
      if (_isLiveSource) {
        try {
          final liveShorts = await _apiClient!.fetchShorts();
          if (liveShorts.isNotEmpty) {
            shorts = liveShorts;
          }
        } catch (_) {
          shorts = sampleShorts;
        }
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _allVideos = videos;
        _shorts = shorts;
        _loading = false;
        _usedFallback = usedFallback;
        _liveError = liveError;
        _continuationToken = _apiClient?.lastContinuationToken;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loading = false;
        _error = '$error';
      });
    }
  }

  Future<void> _loadMoreVideos() async {
    final token = _continuationToken;
    final client = _apiClient;
    if (token == null || token.isEmpty || client == null) {
      return;
    }
    setState(() {
      _loadingMore = true;
    });
    try {
      final more = await client.fetchContinuation(token);
      if (!mounted) {
        return;
      }
      setState(() {
        _allVideos = <Video>[..._allVideos, ...more];
        _continuationToken = client.lastContinuationToken;
        _loadingMore = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _loadingMore = false;
      });
    }
  }

  void _onCategorySelected(String category) {
    setState(() {
      _selectedCategory = category;
    });
    if (_isLiveSource) {
      _loadVideos();
    }
  }

  List<Video> get _videos {
    if (_isLiveSource) {
      return _allVideos;
    }
    return filterVideosByCategory(_allVideos, _selectedCategory);
  }

  List<ShortItem> get _visibleShorts {
    if (_isLiveSource) {
      return _shorts;
    }
    return _shorts
        .where(
          (short) =>
              _selectedCategory == 'Semua' ||
              short.category == _selectedCategory ||
              (_selectedCategory == 'Baru diupload' &&
                  short.category == 'Baru diupload') ||
              (_selectedCategory == 'Live' && short.category == 'Live'),
        )
        .toList();
  }

  void _openVideo(Video video) {
    final upNext = _videos
        .where((item) => item.id != video.id)
        .toList(growable: false);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => VideoDetailScreen(
          video: video,
          apiClient: _apiClient,
          upNextVideos: upNext,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const ViseTubeWordmark(),
        actions: [
          const IconButton(
            onPressed: null,
            icon: Icon(Icons.cast),
            tooltip: 'Cast',
          ),
          NotificationButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Belum ada notifikasi baru di mode contoh.'),
                ),
              );
            },
          ),
          IconButton(
            onPressed: widget.onOpenSearch,
            icon: const Icon(Icons.search),
            tooltip: 'Cari',
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Video tidak bisa dimuat: $_error',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : _buildFeed(),
    );
  }

  Widget _buildFeed() {
    final videos = _videos;
    final shorts = _visibleShorts;
    final featured = videos.isNotEmpty ? videos.first : null;
    final rest = videos.length > 1 ? videos.sublist(1) : <Video>[];
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                for (final category in homeCategories)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => _onCategorySelected(category),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: _selectedCategory == category
                              ? Colors.white
                              : ViseTubeTheme.chipBackground,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          category,
                          style: TextStyle(
                            color: _selectedCategory == category
                                ? ViseTubeTheme.background
                                : Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (_isLiveSource)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: _usedFallback
                  ? Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: ViseTubeTheme.surface,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: ViseTubeTheme.chipBackground,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: const Text(
                                  'Contoh',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Expanded(
                                child: Text(
                                  'Sumber Live gagal dimuat. Yang tampil di bawah ini data contoh, bukan video Live.',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (_liveError != null) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Alasan: $_liveError',
                              style: const TextStyle(
                                color: ViseTubeTheme.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                          ],
                          const SizedBox(height: 8),
                          FilledButton(
                            onPressed: _loadVideos,
                            child: const Text('Coba lagi memuat Live'),
                          ),
                        ],
                      ),
                    )
                  : Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: ViseTubeTheme.badgeRed,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Live',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Expanded(
                          child: Text(
                            'Sumber: Live gaya NewPipe (search WEB, player ANDROID/VISIONOS).',
                            style: TextStyle(
                              color: ViseTubeTheme.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          if (shorts.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  Icon(Icons.bolt, color: Colors.white),
                  SizedBox(width: 6),
                  Text(
                    'Shorts',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 9 / 16,
              children: [
                for (final short in shorts)
                  Stack(
                    children: [
                      Positioned.fill(
                        child: GradientThumbnail(
                          start: short.gradientStart,
                          end: short.gradientEnd,
                          aspectRatio: 9 / 16,
                          showPlayIcon: false,
                          thumbnailUrl: short.thumbnailUrl,
                        ),
                      ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: IconButton(
                          onPressed: () {},
                          icon: const Icon(
                            Icons.more_vert,
                            color: Colors.white,
                          ),
                          tooltip: 'Opsi lainnya',
                        ),
                      ),
                      Positioned(
                        left: 10,
                        right: 10,
                        bottom: 10,
                        child: Text(
                          short.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            shadows: [
                              Shadow(color: Colors.black54, blurRadius: 4),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
          if (featured != null) ...[
            const SizedBox(height: 16),
            InkWell(
              onTap: () => _openVideo(featured),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GradientThumbnail(
                      start: featured.gradientStart,
                      end: featured.gradientEnd,
                      aspectRatio: 16 / 9,
                      durationLabel: featured.formattedDuration,
                      thumbnailUrl: featured.thumbnailUrl,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ChannelAvatar(
                          name: featured.channelName,
                          color: channelForVideo(featured).color,
                          radius: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                featured.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${featured.channelName} . ${featured.viewsLabel} . ${featured.uploadedAgo}',
                                style: const TextStyle(
                                  color: ViseTubeTheme.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () {},
                          icon: const Icon(Icons.more_vert),
                          tooltip: 'Opsi lainnya',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          for (final video in rest)
            InkWell(
              onTap: () => _openVideo(video),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 16, 12, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GradientThumbnail(
                      start: video.gradientStart,
                      end: video.gradientEnd,
                      aspectRatio: 16 / 9,
                      durationLabel: video.formattedDuration,
                      thumbnailUrl: video.thumbnailUrl,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ChannelAvatar(
                          name: video.channelName,
                          color: channelForVideo(video).color,
                          radius: 18,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                video.title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${video.channelName} . ${video.viewsLabel} . ${video.uploadedAgo}',
                                style: const TextStyle(
                                  color: ViseTubeTheme.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () {},
                          icon: const Icon(Icons.more_vert),
                          tooltip: 'Opsi lainnya',
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          if (videos.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Belum ada video untuk kategori ini.'),
            ),
          if (_continuationToken != null && _continuationToken!.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: _loadingMore
                    ? const CircularProgressIndicator()
                    : TextButton(
                        onPressed: _loadMoreVideos,
                        child: const Text('Muat video lain'),
                      ),
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
