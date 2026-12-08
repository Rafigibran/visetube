import 'package:flutter/material.dart';

import '../models.dart';

/// Error berbahasa Indonesia dari lapisan Innertube.
///
/// Dipindah ke file ini agar ekstraksi stream bisa dipakai tanpa
/// bergantung pada client HTTP di `newpipe_api.dart`.
class YoutubeApiException implements Exception {
  const YoutubeApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'YoutubeApiException: $message';
}

/// Satu format dari `streamingData`, dibaca terpisah antara daftar
/// progresif (`formats`) dan daftar adaptive (`adaptiveFormats`).
class StreamFormat {
  const StreamFormat({
    required this.itag,
    required this.mimeType,
    required this.url,
    required this.bitrate,
    required this.hasCipher,
    required this.isProgressive,
    required this.isVideoOnly,
    required this.isAudioOnly,
  });

  final int? itag;
  final String mimeType;
  final String? url;
  final int bitrate;
  final bool hasCipher;
  final bool isProgressive;
  final bool isVideoOnly;
  final bool isAudioOnly;

  bool get hasDirectUrl => url != null && url!.isNotEmpty;
  bool get isMp4 => mimeType.contains('video/mp4');

  factory StreamFormat.fromJson(
    Map<String, dynamic> json, {
    required bool fromProgressiveList,
  }) {
    final mimeType = (json['mimeType'] as String?) ?? '';
    final isAudio = mimeType.startsWith('audio/');
    final isVideo = mimeType.startsWith('video/');
    return StreamFormat(
      itag: int.tryParse('${json['itag'] ?? ''}'),
      mimeType: mimeType,
      url: json['url'] as String?,
      bitrate: int.tryParse('${json['bitrate'] ?? 0}') ?? 0,
      hasCipher:
          json.containsKey('signatureCipher') || json.containsKey('cipher'),
      // Daftar `formats` YouTube berisi file progresif (video+audio).
      // Daftar `adaptiveFormats` berisi video-only atau audio-only.
      isProgressive: fromProgressiveList && !isAudio,
      isVideoOnly: !fromProgressiveList && isVideo,
      isAudioOnly: isAudio,
    );
  }

  /// Peringkat pemilihan: itag 18, lalu 22, lalu mp4 progresif lain,
  /// lalu progresif lain. Di dalam peringkat yang sama, bitrate yang
  /// lebih besar (kualitas lebih tinggi) didahulukan.
  int get selectionRank {
    if (itag == 18) {
      return 0;
    }
    if (itag == 22) {
      return 1;
    }
    if (isMp4) {
      return 2;
    }
    return 3;
  }
}

/// Hasil ekstraksi stream dari satu respons player.
class ExtractedStreams {
  const ExtractedStreams({
    required this.streamUrl,
    required this.cipheredOnly,
    required this.adaptiveOnly,
    required this.progressive,
    required this.videoOnly,
    required this.audioOnly,
  });

  final String? streamUrl;
  final bool cipheredOnly;
  final bool adaptiveOnly;
  final List<StreamFormat> progressive;
  final List<StreamFormat> videoOnly;
  final List<StreamFormat> audioOnly;

  bool get hasPlayableStream => streamUrl != null && streamUrl!.isNotEmpty;

  /// Memilih stream yang bisa diputar `video_player` di Android.
  ///
  /// Urutan: progresif ber-URL langsung, lalu HLS, lalu DASH. Format
  /// adaptive video-only tidak pernah dipilih sebagai stream utama,
  /// karena hasilnya video tanpa suara.
  static ExtractedStreams extract(Map<String, dynamic> streamingData) {
    final progressive = _formatsOf(streamingData, 'formats', true);
    final adaptive = _formatsOf(streamingData, 'adaptiveFormats', false);
    final videoOnly = adaptive.where((format) => format.isVideoOnly).toList();
    final audioOnly = adaptive.where((format) => format.isAudioOnly).toList();

    final playable = progressive.where((format) => format.hasDirectUrl).toList()
      ..sort((a, b) {
        final rank = a.selectionRank.compareTo(b.selectionRank);
        if (rank != 0) {
          return rank;
        }
        return b.bitrate.compareTo(a.bitrate);
      });
    String? streamUrl = playable.isEmpty ? null : playable.first.url;

    streamUrl ??= _manifestUrl(streamingData, 'hlsManifestUrl');
    streamUrl ??= _manifestUrl(streamingData, 'dashManifestUrl');

    final hasAdaptiveUrl = adaptive.any((format) => format.hasDirectUrl);
    final hasCipher = <StreamFormat>[
      ...progressive,
      ...adaptive,
    ].any((format) => format.hasCipher);
    return ExtractedStreams(
      streamUrl: streamUrl,
      cipheredOnly: streamUrl == null && !hasAdaptiveUrl && hasCipher,
      adaptiveOnly: streamUrl == null && hasAdaptiveUrl,
      progressive: progressive,
      videoOnly: videoOnly,
      audioOnly: audioOnly,
    );
  }

  static List<StreamFormat> _formatsOf(
    Map<String, dynamic> streamingData,
    String key,
    bool fromProgressiveList,
  ) {
    final list = streamingData[key];
    if (list is! List) {
      return const <StreamFormat>[];
    }
    final formats = <StreamFormat>[];
    for (final entry in list) {
      if (entry is Map<String, dynamic>) {
        formats.add(
          StreamFormat.fromJson(
            entry,
            fromProgressiveList: fromProgressiveList,
          ),
        );
      }
    }
    return formats;
  }

  static String? _manifestUrl(Map<String, dynamic> streamingData, String key) {
    final value = streamingData[key];
    if (value is String && value.isNotEmpty) {
      return value;
    }
    return null;
  }
}

/// Memetakan `playabilityStatus` ke pesan Indonesia yang spesifik.
///
/// Dipanggil hanya setelah semua client fallback habis, agar error
/// client pertama tidak menutupi keberhasilan client berikutnya.
YoutubeApiException playabilityException(Map<String, dynamic> playability) {
  final status = (playability['status'] as String?) ?? '';
  final reason = (playability['reason'] as String?) ?? '';
  final lowerReason = reason.toLowerCase();
  if (lowerReason.contains('bot') ||
      lowerReason.contains('sign in to confirm') ||
      lowerReason.contains('confirm you are not a bot')) {
    return YoutubeApiException(
      'YouTube menduga permintaan ini berasal dari bot dan meminta konfirmasi. '
      'Video tidak bisa dimuat tanpa akun. Alasan: $reason',
    );
  }
  if (lowerReason.contains('private') || lowerReason.contains('privat')) {
    return const YoutubeApiException('Video ini privat.');
  }
  if (lowerReason.contains('age') ||
      lowerReason.contains('usia') ||
      lowerReason.contains('restricted')) {
    return YoutubeApiException(
      'Video ini dibatasi usia dan tidak bisa diputar tanpa login.'
      '${reason.isEmpty ? '' : ' Alasan: $reason'}',
    );
  }
  if (status.toUpperCase() == 'LOGIN_REQUIRED') {
    return YoutubeApiException(
      'Video ini membutuhkan login.'
      '${reason.isEmpty ? '' : ' Alasan: $reason'}',
    );
  }
  return YoutubeApiException(
    'Video tidak bisa diputar (status $status).'
    '${reason.isEmpty ? '' : ' Alasan: $reason'}',
  );
}

String _fixThumbnailUrl(String url) {
  var result = url.trim();
  if (result.startsWith('//')) {
    result = 'https:$result';
  } else if (result.startsWith('http://')) {
    result = result.replaceFirst('http://', 'https://');
  } else if (!result.startsWith('https://')) {
    result = 'https://$result';
  }
  return result;
}

String? _lastThumbnailUrl(Map<String, dynamic> details) {
  final thumbnail = details['thumbnail'];
  if (thumbnail is Map<String, dynamic>) {
    final candidates = thumbnail['thumbnails'];
    if (candidates is List && candidates.isNotEmpty) {
      final last = candidates.last;
      if (last is Map<String, dynamic>) {
        final url = last['url'];
        if (url is String && url.isNotEmpty) {
          return _fixThumbnailUrl(url);
        }
      }
    }
  }
  return null;
}

/// Mengurai satu respons player Innertube yang sudah di-decode menjadi
/// [Video]. Melempar [YoutubeApiException] bila status playability
/// bukan OK atau detail video tidak ada.
Video parsePlayerResponse(Map<String, dynamic> decoded, String videoId) {
  final playability = decoded['playabilityStatus'];
  if (playability is Map<String, dynamic>) {
    final status = (playability['status'] as String?) ?? '';
    if (status.isNotEmpty && status.toUpperCase() != 'OK') {
      throw playabilityException(playability);
    }
  }
  final details = decoded['videoDetails'];
  if (details is! Map<String, dynamic>) {
    throw const YoutubeApiException(
      'Respons player dari YouTube tidak berisi detail video.',
    );
  }
  final responseVideoId = (details['videoId'] as String?) ?? '';
  if (responseVideoId.isNotEmpty && responseVideoId != videoId) {
    throw const YoutubeApiException(
      'Respons player bukan untuk video yang diminta.',
    );
  }
  final title = (details['title'] as String?) ?? '';
  final author = (details['author'] as String?) ?? 'Channel';
  final channelId = (details['channelId'] as String?) ?? '';
  final lengthSeconds = int.tryParse('${details['lengthSeconds'] ?? ''}') ?? 0;
  final viewCount = int.tryParse('${details['viewCount'] ?? ''}') ?? 0;
  final streamingData = decoded['streamingData'];
  final streams = streamingData is Map<String, dynamic>
      ? ExtractedStreams.extract(streamingData)
      : const ExtractedStreams(
          streamUrl: null,
          cipheredOnly: false,
          adaptiveOnly: false,
          progressive: <StreamFormat>[],
          videoOnly: <StreamFormat>[],
          audioOnly: <StreamFormat>[],
        );
  return Video(
    id: videoId,
    title: title.isEmpty ? 'Tanpa judul' : title,
    channelName: author,
    channelId: channelId,
    category: 'Semua',
    duration: Duration(seconds: lengthSeconds),
    viewsLabel: viewCount > 0
        ? '$viewCount x ditonton'
        : 'Belum ada data tayang',
    uploadedAgo: '',
    description: (details['shortDescription'] as String?) ?? '',
    gradientStart: const Color(0xFF1B3049),
    gradientEnd: const Color(0xFF0A1828),
    viewCount: viewCount,
    thumbnailUrl: _lastThumbnailUrl(details),
    streamUrl: streams.streamUrl,
    cipheredOnly: streams.cipheredOnly,
    adaptiveOnly: streams.adaptiveOnly,
  );
}
