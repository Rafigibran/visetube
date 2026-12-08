import 'package:flutter/material.dart';

import '../data/sample_data.dart';
import '../data/youtube_api.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'video_detail_screen.dart';

const List<String> searchFilters = <String>[
  'Semua',
  'Video',
  'Short',
  'Channel',
];

class _SearchResult {
  const _SearchResult({
    required this.videos,
    required this.shorts,
    required this.channels,
  });

  final List<Video> videos;
  final List<ShortItem> shorts;
  final List<Channel> channels;
}

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key, this.apiClient});

  final ApiClient? apiClient;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  String _query = '';
  String _filter = 'Semua';
  final TextEditingController _controller = TextEditingController();
  Future<_SearchResult>? _liveFuture;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<_SearchResult> _runLiveSearch(String query) async {
    final client = widget.apiClient!;
    final videos = await client.searchVideos(query);
    List<ShortItem> shorts = <ShortItem>[];
    try {
      shorts = await client.fetchShorts(query: query);
    } catch (_) {
      shorts = <ShortItem>[];
    }
    final channels = <Channel>[];
    final seen = <String>{};
    for (final video in videos) {
      final key = video.channelId.isNotEmpty
          ? video.channelId
          : video.channelName;
      if (seen.add(key)) {
        channels.add(
          Channel(
            id: key,
            name: video.channelName,
            subscribers: video.channelId.isNotEmpty
                ? video.channelId
                : 'Channel YouTube',
            color: const Color(0xFF1B3049),
          ),
        );
      }
    }
    return _SearchResult(videos: videos, shorts: shorts, channels: channels);
  }

  void _onQueryChanged(String value) {
    setState(() {
      _query = value;
      if (widget.apiClient != null) {
        final trimmed = value.trim();
        _liveFuture = trimmed.isEmpty ? null : _runLiveSearch(trimmed);
      }
    });
  }

  List<Video> get _videos {
    var result = filterVideosByQuery(sampleVideos, _query);
    if (_filter == 'Channel') {
      return <Video>[];
    }
    if (_filter == 'Short') {
      return <Video>[];
    }
    return result;
  }

  List<ShortItem> get _shorts {
    if (_filter == 'Video' || _filter == 'Channel') {
      return <ShortItem>[];
    }
    return filterShortsByQuery(sampleShorts, _query);
  }

  List<Channel> get _channels {
    if (_filter == 'Video' || _filter == 'Short') {
      return <Channel>[];
    }
    final needle = _query.trim().toLowerCase();
    if (needle.isEmpty) {
      return sampleChannels;
    }
    return sampleChannels
        .where((channel) => channel.name.toLowerCase().contains(needle))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const ViseTubeWordmark(fontSize: 17)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              onChanged: _onQueryChanged,
              decoration: const InputDecoration(
                hintText: 'Cari video atau channel',
                prefixIcon: Icon(Icons.search),
                suffixIcon: Icon(Icons.mic_outlined),
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final filter in searchFilters)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _filter = filter;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: _filter == filter
                                ? Colors.white
                                : ViseTubeTheme.chipBackground,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            filter,
                            style: TextStyle(
                              color: _filter == filter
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
            const SizedBox(height: 16),
            if (widget.apiClient != null)
              _buildLiveResults()
            else
              _buildResults(_videos, _shorts, _channels),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveResults() {
    final future = _liveFuture;
    if (future == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: Text('Ketik kata kunci untuk mencari video Live.'),
      );
    }
    return FutureBuilder<_SearchResult>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Text('Pencarian gagal: ${snapshot.error}'),
          );
        }
        final result = snapshot.data;
        if (result == null) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text('Tidak ada hasil untuk pencarian ini.'),
          );
        }
        return _buildResults(result.videos, result.shorts, result.channels);
      },
    );
  }

  Widget _buildResults(
    List<Video> videos,
    List<ShortItem> shorts,
    List<Channel> channels,
  ) {
    final visibleVideos = _filter == 'Channel' || _filter == 'Short'
        ? <Video>[]
        : videos;
    final visibleShorts = _filter == 'Video' || _filter == 'Channel'
        ? <ShortItem>[]
        : shorts;
    final visibleChannels = _filter == 'Video' || _filter == 'Short'
        ? <Channel>[]
        : channels;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (visibleVideos.isNotEmpty) ...[
          const Text(
            'Video',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          for (final video in visibleVideos)
            InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (context) => VideoDetailScreen(
                      video: video,
                      apiClient: widget.apiClient,
                      upNextVideos: visibleVideos
                          .where((item) => item.id != video.id)
                          .toList(growable: false),
                    ),
                  ),
                );
              },
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 150,
                      child: GradientThumbnail(
                        start: video.gradientStart,
                        end: video.gradientEnd,
                        aspectRatio: 16 / 9,
                        durationLabel: video.formattedDuration,
                        thumbnailUrl: video.thumbnailUrl,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            video.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${video.channelName} . ${video.viewsLabel}',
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
        if (visibleShorts.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Shorts',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          for (final short in visibleShorts)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: ChannelAvatar(
                name: short.channelName,
                color: short.gradientStart,
                radius: 18,
              ),
              title: Text(short.title),
              subtitle: Text(short.channelName),
            ),
        ],
        if (visibleChannels.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text(
            'Channel',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          for (final channel in visibleChannels)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: ChannelAvatar(name: channel.name, color: channel.color),
              title: Text(channel.name),
              subtitle: Text(channel.subscribers),
              trailing: FilledButton(
                onPressed: () {},
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: ViseTubeTheme.background,
                ),
                child: const Text('Subscribe'),
              ),
            ),
        ],
        if (visibleVideos.isEmpty &&
            visibleShorts.isEmpty &&
            visibleChannels.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 24),
            child: Text('Tidak ada hasil untuk pencarian ini.'),
          ),
      ],
    );
  }
}
