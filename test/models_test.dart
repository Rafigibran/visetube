import 'package:flutter_test/flutter_test.dart';
import 'package:visetube/data/sample_data.dart';
import 'package:visetube/models.dart';

void main() {
  group('parseIso8601Duration', () {
    test('PT1H2M3S menjadi 1 jam 2 menit 3 detik', () {
      expect(
        parseIso8601Duration('PT1H2M3S'),
        const Duration(hours: 1, minutes: 2, seconds: 3),
      );
    });

    test('PT15M30S menjadi 15 menit 30 detik', () {
      expect(
        parseIso8601Duration('PT15M30S'),
        const Duration(minutes: 15, seconds: 30),
      );
    });

    test('PT45S menjadi 45 detik', () {
      expect(parseIso8601Duration('PT45S'), const Duration(seconds: 45));
    });

    test('PT0S dan string kosong menjadi nol', () {
      expect(parseIso8601Duration('PT0S'), Duration.zero);
      expect(parseIso8601Duration(''), Duration.zero);
    });

    test('P1DT2H menjadi 1 hari 2 jam', () {
      expect(
        parseIso8601Duration('P1DT2H'),
        const Duration(days: 1, hours: 2),
      );
    });

    test('format yang tidak dikenal menjadi nol', () {
      expect(parseIso8601Duration('bukan-durasi'), Duration.zero);
    });
  });

  group('formatDuration', () {
    test('3723 detik menjadi 1:02:03', () {
      expect(formatDuration(const Duration(seconds: 3723)), '1:02:03');
    });

    test('90 detik menjadi 1:30', () {
      expect(formatDuration(const Duration(seconds: 90)), '1:30');
    });

    test('45 detik menjadi 0:45', () {
      expect(formatDuration(const Duration(seconds: 45)), '0:45');
    });
  });

  group('Video.fromYoutubeJson', () {
    test('membaca bentuk search dengan id map', () {
      final video = Video.fromYoutubeJson(<String, dynamic>{
        'id': <String, dynamic>{'videoId': 'abc123'},
        'snippet': <String, dynamic>{
          'title': 'Judul Contoh',
          'channelTitle': 'Channel Contoh',
          'description': 'Deskripsi contoh',
          'publishedAt': '2026-12-01T00:00:00Z',
        },
      });
      expect(video.id, 'abc123');
      expect(video.title, 'Judul Contoh');
      expect(video.channelName, 'Channel Contoh');
      expect(video.duration, Duration.zero);
    });

    test('membaca statistics dan contentDetails', () {
      final video = Video.fromYoutubeJson(<String, dynamic>{
        'id': 'xyz789',
        'snippet': <String, dynamic>{
          'title': 'Judul Lengkap',
          'channelTitle': 'Channel Lengkap',
          'description': '',
          'publishedAt': '2026-12-02T00:00:00Z',
        },
        'statistics': <String, dynamic>{
          'viewCount': '1234',
          'likeCount': '56',
        },
        'contentDetails': <String, dynamic>{'duration': 'PT2M5S'},
      });
      expect(video.viewCount, 1234);
      expect(video.likeCount, 56);
      expect(video.duration, const Duration(minutes: 2, seconds: 5));
      expect(video.formattedDuration, '2:05');
    });
  });

  group('filter', () {
    test('filter kategori Game hanya mengembalikan video Game', () {
      final result = filterVideosByCategory(sampleVideos, 'Game');
      expect(result.length, 2);
      expect(result.every((video) => video.category == 'Game'), isTrue);
    });

    test('filter Baru diupload hanya mengembalikan video baru', () {
      final result = filterVideosByCategory(sampleVideos, 'Baru diupload');
      expect(result.length, 1);
      expect(result.first.isNew, isTrue);
    });

    test('filter Live hanya mengembalikan video live', () {
      final result = filterVideosByCategory(sampleVideos, 'Live');
      expect(result.length, 1);
      expect(result.first.isLive, isTrue);
    });

    test('filter query tidak peka huruf besar dan kecil', () {
      final result = filterVideosByQuery(sampleVideos, 'robot');
      expect(result.length, 1);
      expect(result.first.title, contains('Robot'));
    });

    test('filter query kosong mengembalikan semua video', () {
      expect(filterVideosByQuery(sampleVideos, '').length, sampleVideos.length);
    });
  });
}
