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

  void _showNotifications() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Belum ada notifikasi baru di mode contoh.'),
      ),
    );
  }

  String _metaLine(Video video) {
    return <String>[video.channelName, video.viewsLabel, video.uploadedAgo]
        .where((part) => part.trim().isNotEmpty)
        .join('  ·  ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 14,
        title: const ViseTubeWordmark(),
        actions: [
          const IconButton(
            onPressed: null,
            icon: Icon(Icons.cast_outlined),
            tooltip: 'Cast',
          ),
          NotificationButton(onPressed: _showNotifications),
          IconButton(
            onPressed: widget.onOpenSearch,
            icon: const Icon(Icons.search),
            tooltip: 'Cari',
          ),
          const SizedBox(width: 4),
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
    final shorts = _visibleShorts.take(4).toList(growable: false);
    final featured = videos.isNotEmpty ? videos.first : null;
    final rest = videos.length > 1 ? videos.sublist(1) : <Video>[];
    return RefreshIndicator(
      color: ViseTubeTheme.brandRed,
      backgroundColor: ViseTubeTheme.surface,
      onRefresh: _loadVideos,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
          _categoryBar(),
          if (_isLiveSource) _sourceBanner(),
          if (shorts.isNotEmpty) _shortsStrip(shorts),
          if (featured != null) _featuredCard(featured),
          if (rest.isNotEmpty) _videoGrid(rest),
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
            const SizedBox(height: 28),
          ],
        ),
      ),
    );
  }

  Widget _categoryBar() {
    return SizedBox(
      height: 52,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        children: [
          _CategoryIconChip(
            icon: Icons.explore_outlined,
            onTap: () => _onCategorySelected('Semua'),
          ),
          const SizedBox(width: 8),
          for (final category in homeCategories)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: PillChip(
                label: category,
                selected: _selectedCategory == category,
                onTap: () => _onCategorySelected(category),
              ),
            ),
        ],
      ),
    );
  }

  Widget _sourceBanner() {
    if (!_usedFallback) {
      return const Padding(
        padding: EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: Row(
          children: [
            _LiveDot(),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Sumber: Live gaya NewPipe (Innertube).',
                style: TextStyle(
                  color: ViseTubeTheme.textMuted,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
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
            const Row(
              children: [
                _Badge(text: 'Contoh'),
                SizedBox(width: 8),
                Expanded(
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
      ),
    );
  }

  Widget _shortsStrip(List<ShortItem> shorts) {
    final rows = <Widget>[];
    for (var index = 0; index < shorts.length; index += 2) {
      final first = shorts[index];
      final second = index + 1 < shorts.length ? shorts[index + 1] : null;
      rows.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _shortTile(first)),
              const SizedBox(width: 10),
              Expanded(
                child: second == null
                    ? const SizedBox.shrink()
                    : _shortTile(second),
              ),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }

  static const double _shortTileHeight = 190;

  Widget _shortTile(ShortItem short) {
    return SizedBox(
      height: _shortTileHeight,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(ViseTubeTheme.cardRadius),
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [short.gradientStart, short.gradientEnd],
                ),
              ),
            ),
            if (short.hasThumbnail)
              Image.network(
                short.thumbnailUrl!,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.78),
                    ],
                    stops: const [0.45, 1],
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              right: 0,
              child: IconButton(
                onPressed: () {},
                icon: const Icon(Icons.more_vert, color: Colors.white),
                iconSize: 20,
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
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _featuredCard(Video video) {
    return InkWell(
      onTap: () => _openVideo(video),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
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
                if (video.isLive)
                  const Positioned(top: 8, left: 8, child: _Badge(text: 'LIVE')),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ChannelAvatar(
                  name: video.channelName,
                  color: channelForVideo(video).color,
                  radius: 17,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        video.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        _metaLine(video),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: ViseTubeTheme.textMuted,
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
    );
  }

  Widget _videoGrid(List<Video> videos) {
    final rows = <Widget>[];
    for (var index = 0; index < videos.length; index += 2) {
      final first = videos[index];
      final second = index + 1 < videos.length ? videos[index + 1] : null;
      rows.add(
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _gridCard(first)),
              const SizedBox(width: 10),
              Expanded(
                child: second == null
                    ? const SizedBox.shrink()
                    : _gridCard(second),
              ),
            ],
          ),
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _gridCard(Video video) {
    return InkWell(
      onTap: () => _openVideo(video),
      borderRadius: BorderRadius.circular(ViseTubeTheme.cardRadius),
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
              if (video.isLive)
                const Positioned(top: 6, left: 6, child: _Badge(text: 'LIVE')),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            video.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            _metaLine(video),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: ViseTubeTheme.textMuted,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryIconChip extends StatelessWidget {
  const _CategoryIconChip({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: ViseTubeTheme.chipHeight,
        height: ViseTubeTheme.chipHeight,
        decoration: const BoxDecoration(
          color: ViseTubeTheme.chipBackground,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 18,
          color: ViseTubeTheme.textPrimary,
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: ViseTubeTheme.badgeRed,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 7,
      height: 7,
      decoration: const BoxDecoration(
        color: ViseTubeTheme.badgeRed,
        shape: BoxShape.circle,
      ),
    );
  }
}
