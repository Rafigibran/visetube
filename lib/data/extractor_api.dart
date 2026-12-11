import 'package:flutter/material.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart' as yt;

import '../models.dart';
import 'newpipe_api.dart';
import 'youtube_api.dart';

/// Sumber data dengan pembagian tugas seperti NewPipe:
///
/// 1. Daftar video, pencarian, dan Shorts memakai pembacaan Innertube
///    manual di `newpipe_api.dart`, yang sudah dipakai versi sebelumnya.
/// 2. URL stream dipakai dari `youtube_explode_dart`. Paket ini
///    memecahkan `signatureCipher` dan parameter `n`, jadi URL hasilnya
///    benar-benar bisa diputar pemutar video.
///
/// Batasan yang jujur:
/// 1. Stream gabungan (muxed) YouTube dibatasi sekitar 360p. Kualitas
///    lebih tinggi hanya tersedia sebagai video dan audio terpisah,
///    yang belum bisa digabung pemutar `video_player`.
/// 2. Di web, permintaan ekstraksi diblokir CORS. `ApiClient` lalu
///    memakai data contoh.
class ExtractorDataSource implements VideoDataSource {
  ExtractorDataSource({yt.YoutubeExplode? client, VideoDataSource? lists})
    : _client = client ?? yt.YoutubeExplode(),
      _lists = lists ?? NewPipeStyleDataSource();

  final yt.YoutubeExplode _client;
  final VideoDataSource _lists;

  static const List<Color> _palette = <Color>[
    Color(0xFF1F4E79),
    Color(0xFF2E7D6B),
    Color(0xFF7A4A1F),
    Color(0xFF5B4A8A),
    Color(0xFF1F6B6B),
    Color(0xFF7A2B4A),
    Color(0xFF2B5A3A),
    Color(0xFF1F3A6B),
  ];

  @override
  String? get lastContinuationToken => _lists.lastContinuationToken;

  @override
  Future<List<Video>> fetchVideos({String? query, String? category}) {
    return _lists.fetchVideos(query: query, category: category);
  }

  @override
  Future<List<Video>> searchVideos(String query) {
    return _lists.searchVideos(query);
  }

  @override
  Future<List<ShortItem>> fetchShorts({String? query}) {
    return _lists.fetchShorts(query: query);
  }

  @override
  Future<List<Video>> fetchContinuation(String token, {String? kind}) {
    return _lists.fetchContinuation(token, kind: kind);
  }

  /// Percobaan permintaan player, berurutan. Client bawaan tidak butuh
  /// halaman tonton, dan client IOS sering memberi manifest HLS.
  late final List<Future<yt.StreamManifest> Function(String)> _attempts =
      <Future<yt.StreamManifest> Function(String)>[
        (id) => _client.videos.streamsClient.getManifest(
          id,
          requireWatchPage: false,
        ),
        (id) => _client.videos.streamsClient.getManifest(
          id,
          ytClients: <yt.YoutubeApiClient>[yt.YoutubeApiClient.ios],
          requireWatchPage: false,
        ),
      ];

  /// Mengambil URL stream yang sudah ditandatangani untuk sebuah video.
  ///
  /// Urutan pilihan stream:
  /// 1. Muxed (video dan audio dalam satu URL), kualitas tertinggi.
  /// 2. HLS dari client IOS, bila ada.
  /// 3. Bila hanya ada stream terpisah, `adaptiveOnly` diset dan
  ///    pemutar menampilkan keterangan.
  @override
  Future<Video?> fetchVideoDetail(String videoId) async {
    final id = videoId.trim();
    if (id.isEmpty) {
      return null;
    }

    yt.StreamManifest? chosen;
    Object? lastError;
    for (final attempt in _attempts) {
      try {
        final manifest = await attempt(id);
        if (manifest.muxed.isNotEmpty) {
          chosen = manifest;
          break;
        }
        chosen ??= manifest;
        if (manifest.hls.isNotEmpty) {
          break;
        }
      } catch (error) {
        lastError = error;
      }
    }

    if (chosen == null) {
      throw ExtractorException(
        'Stream video tidak bisa diambil: ${lastError ?? 'tidak ada format'}',
      );
    }

    String? streamUrl;
    final muxed = chosen.muxed.toList()
      ..sort(
        (a, b) =>
            b.videoResolution.height.compareTo(a.videoResolution.height),
      );
    if (muxed.isNotEmpty) {
      streamUrl = muxed.first.url.toString();
    } else if (chosen.hls.isNotEmpty) {
      streamUrl = chosen.hls.first.url.toString();
    }

    return Video(
      id: id,
      title: 'Video YouTube',
      channelName: '',
      category: 'Semua',
      duration: Duration.zero,
      viewsLabel: '',
      uploadedAgo: '',
      description: '',
      gradientStart: _palette[0],
      gradientEnd: const Color(0xFF0A1828),
      streamUrl: streamUrl,
      httpHeaders: _headersFor(streamUrl),
      adaptiveOnly: streamUrl == null && chosen.videoOnly.isNotEmpty,
    );
  }

  /// Header yang dipakai pemutar. Permintaan googlevideo dengan rentang
  /// byte tidak butuh header khusus, tetapi permintaan HLS dari client
  /// IOS lebih aman dengan user agent pemutar standar.
  static Map<String, String>? _headersFor(String? url) {
    if (url == null) {
      return null;
    }
    if (url.contains('.m3u8')) {
      return const <String, String>{
        'User-Agent':
            'com.google.ios.youtube/20.10.4 (iPhone16,2; U; CPU iOS 18_3_2 like Mac OS X;)',
      };
    }
    return null;
  }
}

class ExtractorException implements Exception {
  const ExtractorException(this.message);

  final String message;

  @override
  String toString() => message;
}
