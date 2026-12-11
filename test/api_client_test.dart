import 'package:flutter_test/flutter_test.dart';
import 'package:visetube/data/extractor_api.dart';
import 'package:visetube/data/newpipe_api.dart';
import 'package:visetube/data/sample_data.dart';
import 'package:visetube/data/youtube_api.dart';
import 'package:visetube/models.dart';

class _FailingSource implements VideoDataSource {
  @override
  Future<List<Video>> fetchVideos({String? query, String? category}) {
    throw const YoutubeApiException('Gagal terhubung');
  }

  @override
  Future<List<Video>> searchVideos(String query) {
    throw const YoutubeApiException('Gagal terhubung');
  }

  @override
  Future<List<ShortItem>> fetchShorts({String? query}) {
    throw const YoutubeApiException('Gagal terhubung');
  }

  @override
  Future<Video?> fetchVideoDetail(String videoId) {
    throw const YoutubeApiException('Gagal terhubung');
  }

  @override
  Future<List<Video>> fetchContinuation(String token, {String? kind}) {
    throw const YoutubeApiException('Gagal terhubung');
  }

  @override
  String? get lastContinuationToken => null;
}

class _FlakySource implements VideoDataSource {
  var _calls = 0;

  @override
  Future<List<Video>> fetchVideos({String? query, String? category}) async {
    _calls++;
    if (_calls == 1) {
      throw const YoutubeApiException('Gagal terhubung');
    }
    return filterVideosByQuery(sampleVideos, query ?? '');
  }

  @override
  Future<List<Video>> searchVideos(String query) {
    throw const YoutubeApiException('Gagal terhubung');
  }

  @override
  Future<List<ShortItem>> fetchShorts({String? query}) {
    throw const YoutubeApiException('Gagal terhubung');
  }

  @override
  Future<Video?> fetchVideoDetail(String videoId) {
    throw const YoutubeApiException('Gagal terhubung');
  }

  @override
  Future<List<Video>> fetchContinuation(String token, {String? kind}) {
    throw const YoutubeApiException('Gagal terhubung');
  }

  @override
  String? get lastContinuationToken => null;
}

void main() {
  group('SampleDataSource', () {
    test('fetchVideos kategori Podcast mengembalikan 2 video', () async {
      const source = SampleDataSource();
      final result = await source.fetchVideos(category: 'Podcast');
      expect(result.length, 2);
    });

    test('searchVideos robot mengembalikan 1 video', () async {
      const source = SampleDataSource();
      final result = await source.searchVideos('Robot');
      expect(result.length, 1);
    });
  });

  group('ApiClient', () {
    test('tanpa API key memakai ekstraktor perangkat sebagai default', () {
      final client = ApiClient(source: const SampleDataSource());
      expect(ApiClient.usesOfficialApi, isFalse);
      expect(ApiClient.modeLabel, 'Ekstraktor perangkat (gaya NewPipe)');
      expect(client.source, isA<SampleDataSource>());
    });

    test('ApiClient default memakai ExtractorDataSource', () {
      final client = ApiClient();
      expect(client.primarySource, isA<ExtractorDataSource>());
    });

    test('fallback ke contoh bila sumber utama gagal', () async {
      final client = ApiClient(
        source: _FailingSource(),
        fallbackSource: const SampleDataSource(),
      );
      final result = await client.fetchVideos();
      expect(client.usedFallback, isTrue);
      expect(client.lastModeLabel, 'Data contoh lokal');
      expect(result.length, 8);
    });

    test('error terakhir terekspos dan tidak ditelan', () async {
      final client = ApiClient(
        source: _FailingSource(),
        fallbackSource: const SampleDataSource(),
      );
      expect(client.lastError, isNull);
      await client.fetchVideos();
      expect(client.lastError, isA<YoutubeApiException>());
      expect(client.lastErrorMessage, contains('Gagal terhubung'));
    });

    test('error terakhir dibersihkan bila sumber utama berhasil', () async {
      final client = ApiClient(
        source: _FlakySource(),
        fallbackSource: const SampleDataSource(),
      );
      await client.fetchVideos();
      expect(client.lastErrorMessage, contains('Gagal terhubung'));
      await client.fetchVideos();
      expect(client.lastError, isNull);
    });

    test('fetchVideos dari sumber contoh mengembalikan 8 video', () async {
      final client = ApiClient(source: const SampleDataSource());
      final result = await client.fetchVideos();
      expect(result.length, 8);
    });
  });

  group('YoutubeDataApiSource parsing', () {
    test('parseSearchResponse membaca id videoId', () {
      const body =
          '{"items": [{"id": {"videoId": "abc"}, "snippet": {"title": "T", "channelTitle": "C", "description": "D", "publishedAt": "2026-01-01T00:00:00Z"}}]}';
      final result = YoutubeDataApiSource.parseSearchResponse(body);
      expect(result.length, 1);
      expect(result.first.id, 'abc');
      expect(result.first.title, 'T');
    });

    test('parseVideosResponse membaca durasi ISO8601', () {
      const body =
          '{"items": [{"id": "abc", "snippet": {"title": "T", "channelTitle": "C", "description": "D", "publishedAt": "2026-01-01T00:00:00Z"}, "statistics": {"viewCount": "10", "likeCount": "2"}, "contentDetails": {"duration": "PT1M30S"}}]}';
      final result = YoutubeDataApiSource.parseVideosResponse(body);
      expect(result.first.duration.inSeconds, 90);
      expect(result.first.viewCount, 10);
    });

    test('searchVideos tanpa key melempar YoutubeDataApiException', () async {
      final source = YoutubeDataApiSource(apiKey: '');
      expect(
        source.searchVideos('test'),
        throwsA(isA<YoutubeDataApiException>()),
      );
    });
  });
}
