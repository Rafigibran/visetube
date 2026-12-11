import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models.dart';
import 'extractor_api.dart';
import 'newpipe_api.dart';
import 'sample_data.dart';

abstract class VideoDataSource {
  Future<List<Video>> fetchVideos({String? query, String? category});
  Future<List<Video>> searchVideos(String query);
  Future<List<ShortItem>> fetchShorts({String? query}) async {
    return const <ShortItem>[];
  }

  Future<Video?> fetchVideoDetail(String videoId) async {
    return null;
  }

  Future<List<Video>> fetchContinuation(String token, {String? kind}) async {
    return const <Video>[];
  }

  String? get lastContinuationToken => null;
}

class SampleDataSource implements VideoDataSource {
  const SampleDataSource();

  @override
  Future<List<Video>> fetchVideos({String? query, String? category}) async {
    var result = filterVideosByCategory(sampleVideos, category ?? 'Semua');
    result = filterVideosByQuery(result, query ?? '');
    return result;
  }

  @override
  Future<List<Video>> searchVideos(String query) async {
    return filterVideosByQuery(sampleVideos, query);
  }

  @override
  Future<List<ShortItem>> fetchShorts({String? query}) async {
    return filterShortsByQuery(sampleShorts, query ?? '');
  }

  @override
  Future<Video?> fetchVideoDetail(String videoId) async {
    for (final video in sampleVideos) {
      if (video.id == videoId) {
        return video;
      }
    }
    return null;
  }

  @override
  Future<List<Video>> fetchContinuation(String token, {String? kind}) async {
    return const <Video>[];
  }

  @override
  String? get lastContinuationToken => null;
}

class YoutubeDataApiException implements Exception {
  const YoutubeDataApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  bool get isQuotaExceeded => statusCode == 403;

  @override
  String toString() => 'YoutubeDataApiException: $message';
}

class YoutubeDataApiSource implements VideoDataSource {
  YoutubeDataApiSource({http.Client? client, String? apiKey})
    : _client = client ?? http.Client(),
      _apiKey = apiKey ?? const String.fromEnvironment('YOUTUBE_API_KEY');

  static const String baseUrl = 'https://www.googleapis.com/youtube/v3';

  final http.Client _client;
  final String _apiKey;

  bool get hasApiKey => _apiKey.isNotEmpty;

  @override
  Future<List<ShortItem>> fetchShorts({String? query}) async {
    return const <ShortItem>[];
  }

  @override
  Future<Video?> fetchVideoDetail(String videoId) async {
    return null;
  }

  @override
  Future<List<Video>> fetchContinuation(String token, {String? kind}) async {
    return const <Video>[];
  }

  @override
  String? get lastContinuationToken => null;

  @override
  Future<List<Video>> fetchVideos({String? query, String? category}) async {
    if (query != null && query.trim().isNotEmpty) {
      return searchVideos(query);
    }
    return searchVideos(
      category == null || category == 'Semua' ? '' : category,
    );
  }

  @override
  Future<List<Video>> searchVideos(String query) async {
    if (!hasApiKey) {
      throw const YoutubeDataApiException(
        'API key YouTube belum diatur. Jalankan dengan --dart-define=YOUTUBE_API_KEY=...',
      );
    }
    final searchUri = Uri.parse('$baseUrl/search').replace(
      queryParameters: <String, String>{
        'part': 'snippet',
        'type': 'video',
        'maxResults': '20',
        'q': query,
        'key': _apiKey,
      },
    );
    final searchResponse = await _client.get(searchUri);
    if (searchResponse.statusCode != 200) {
      throw YoutubeDataApiException(
        'Permintaan search gagal dengan status ${searchResponse.statusCode}. '
        'Periksa API key, kuota, dan apakah YouTube Data API v3 sudah aktif.',
        statusCode: searchResponse.statusCode,
      );
    }
    final searchItems = parseSearchResponse(searchResponse.body);
    final ids = searchItems
        .map((video) => video.id)
        .where((id) => id.isNotEmpty)
        .toList();
    if (ids.isEmpty) {
      return searchItems;
    }
    final videosUri = Uri.parse('$baseUrl/videos').replace(
      queryParameters: <String, String>{
        'part': 'snippet,statistics,contentDetails',
        'id': ids.join(','),
        'key': _apiKey,
      },
    );
    final videosResponse = await _client.get(videosUri);
    if (videosResponse.statusCode != 200) {
      throw YoutubeDataApiException(
        'Permintaan videos gagal dengan status ${videosResponse.statusCode}.',
        statusCode: videosResponse.statusCode,
      );
    }
    return parseVideosResponse(videosResponse.body);
  }

  static List<Video> parseSearchResponse(String body) {
    final decoded = jsonDecode(body) as Map<String, dynamic>;
    final items = (decoded['items'] as List<dynamic>?) ?? [];
    return items
        .map((item) => Video.fromYoutubeJson(item as Map<String, dynamic>))
        .toList();
  }

  static List<Video> parseVideosResponse(String body) {
    final decoded = jsonDecode(body) as Map<String, dynamic>;
    final items = (decoded['items'] as List<dynamic>?) ?? [];
    return items
        .map((item) => Video.fromYoutubeJson(item as Map<String, dynamic>))
        .toList();
  }
}

/// Klien data dengan rantai sumber: sumber utama, sumber kedua, lalu
/// data contoh.
///
/// Urutan bawaan tanpa API key:
/// 1. `ExtractorDataSource`, ekstraktor perangkat yang bisa memberi URL
///    stream siap putar.
/// 2. `NewPipeStyleDataSource`, pembacaan Innertube manual.
/// 3. `SampleDataSource`, data contoh lokal.
///
/// Bila `YOUTUBE_API_KEY` diisi, YouTube Data API v3 resmi dipakai lebih
/// dulu, lalu ekstraktor perangkat untuk URL stream, lalu data contoh.
class ApiClient implements VideoDataSource {
  ApiClient({
    VideoDataSource? source,
    VideoDataSource? secondary,
    VideoDataSource? fallbackSource,
  }) : _sources = _buildSources(source, secondary),
       _fallback = fallbackSource ?? const SampleDataSource();

  static bool get usesOfficialApi =>
      const String.fromEnvironment('YOUTUBE_API_KEY').isNotEmpty;

  static String get modeLabel => usesOfficialApi
      ? 'YouTube Data API v3 resmi + ekstraktor perangkat'
      : 'Ekstraktor perangkat (gaya NewPipe)';

  static List<VideoDataSource> _buildSources(
    VideoDataSource? source,
    VideoDataSource? secondary,
  ) {
    if (source != null) {
      return <VideoDataSource>[source, ?secondary];
    }
    if (usesOfficialApi) {
      return <VideoDataSource>[
        YoutubeDataApiSource(),
        secondary ?? ExtractorDataSource(),
      ];
    }
    return <VideoDataSource>[
      ExtractorDataSource(),
      secondary ?? NewPipeStyleDataSource(),
    ];
  }

  final List<VideoDataSource> _sources;
  final VideoDataSource _fallback;
  bool _usedFallback = false;
  Object? _lastError;

  VideoDataSource get _primary => _sources.first;

  bool get usedFallback => _usedFallback;
  bool get usesFallback => _usedFallback;

  /// Error terakhir dari sumber utama, bila ada. Tidak pernah
  /// ditelan diam-diam: layar memakainya untuk menampilkan alasan
  /// kegagalan Live dan tombol Coba lagi.
  Object? get lastError => _lastError;
  String? get lastErrorMessage => _lastError?.toString();

  String get lastModeLabel => _usedFallback ? 'Data contoh lokal' : modeLabel;

  VideoDataSource get source => _primary;
  VideoDataSource get primarySource => _primary;

  Future<T> _run<T>(Future<T> Function(VideoDataSource source) action) async {
    Object? firstError;
    for (final source in _sources) {
      try {
        final result = await action(source);
        _lastError = null;
        return result;
      } catch (error) {
        firstError ??= error;
      }
    }
    _lastError = firstError;
    _usedFallback = true;
    return action(_fallback);
  }

  @override
  Future<List<Video>> fetchVideos({String? query, String? category}) {
    return _run(
      (source) => source.fetchVideos(query: query, category: category),
    );
  }

  @override
  Future<List<Video>> searchVideos(String query) {
    return _run((source) => source.searchVideos(query));
  }

  @override
  Future<List<ShortItem>> fetchShorts({String? query}) {
    return _run((source) => source.fetchShorts(query: query));
  }

  @override
  Future<Video?> fetchVideoDetail(String videoId) {
    return _run((source) => source.fetchVideoDetail(videoId));
  }

  @override
  Future<List<Video>> fetchContinuation(String token, {String? kind}) {
    return _run((source) => source.fetchContinuation(token, kind: kind));
  }

  @override
  String? get lastContinuationToken => _primary.lastContinuationToken;
}
