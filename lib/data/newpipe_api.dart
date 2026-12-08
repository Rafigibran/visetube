import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../models.dart';
import 'youtube_api.dart';

class YoutubeApiException implements Exception {
  const YoutubeApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => 'YoutubeApiException: $message';
}

class InnertubeClient {
  InnertubeClient({http.Client? client, String? clientVersion, Duration? timeout})
      : _client = client ?? http.Client(),
        _overrideVersion = clientVersion,
        _timeout = timeout ?? const Duration(seconds: 15);

  static const String baseUrl = 'https://www.youtube.com/youtubei/v1/';
  static const String fallbackClientVersion = '2.20260805.01.00';
  static const String clientName = 'WEB';
  static const String clientNameId = '1';

  final http.Client _client;
  final String? _overrideVersion;
  final Duration _timeout;
  String? _resolvedVersion;
  Future<String>? _resolvingVersion;

  Future<String> clientVersion() {
    final override = _overrideVersion;
    if (override != null && override.isNotEmpty) {
      return Future<String>.value(override);
    }
    if (_resolvedVersion != null) {
      return Future<String>.value(_resolvedVersion);
    }
    _resolvingVersion ??= _extractClientVersion().then((version) {
      _resolvedVersion = version;
      return version;
    });
    return _resolvingVersion!;
  }

  Future<String> _extractClientVersion() async {
    try {
      final response = await _client
          .get(
            Uri.parse('https://www.youtube.com/sw.js_data'),
            headers: <String, String>{
              'Origin': 'https://www.youtube.com',
              'Referer': 'https://www.youtube.com',
            },
          )
          .timeout(_timeout);
      if (response.statusCode == 200) {
        final version = _versionFromSwJsData(response.body);
        if (version != null && version.isNotEmpty) {
          return version;
        }
      }
    } catch (_) {
      // Fall through to the hardcoded fallback below.
    }
    return fallbackClientVersion;
  }

  static String? _versionFromSwJsData(String body) {
    var text = body;
    if (text.startsWith(")]}'")) {
      text = text.substring(4);
    }
    try {
      final decoded = jsonDecode(text);
      final version = _navigateIndices(decoded, const <int>[0, 2, 0, 0, 16]);
      if (version is String && version.isNotEmpty) {
        return version;
      }
    } catch (_) {
      return null;
    }
    return null;
  }

  static dynamic _navigateIndices(dynamic value, List<int> indices) {
    var current = value;
    for (final index in indices) {
      if (current is List && index < current.length) {
        current = current[index];
      } else {
        return null;
      }
    }
    return current;
  }

  Map<String, String> clientHeaders(String version) {
    return <String, String>{
      'Content-Type': 'application/json',
      'Origin': 'https://www.youtube.com',
      'Referer': 'https://www.youtube.com',
      'X-YouTube-Client-Name': clientNameId,
      'X-YouTube-Client-Version': version,
      'Cookie': 'SOCS=CAE=',
    };
  }

  Future<Map<String, dynamic>> postJson(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    final version = await clientVersion();
    final uri = Uri.parse('$baseUrl$endpoint?prettyPrint=false');
    http.Response response;
    try {
      response = await _client
          .post(uri, headers: clientHeaders(version), body: jsonEncode(body))
          .timeout(_timeout);
    } on YoutubeApiException {
      rethrow;
    } catch (error) {
      throw YoutubeApiException(
        'Tidak bisa terhubung ke YouTube: $error. Periksa koneksi internet, lalu coba lagi.',
      );
    }
    return _decodeResponse(response);
  }

  Map<String, dynamic> _decodeResponse(http.Response response) {
    if (response.statusCode == 403) {
      throw YoutubeApiException(
        'YouTube menolak permintaan ini (403). YouTube mungkin memblokir akses anonim dari alamat ini untuk sementara. Coba lagi nanti, atau pakai mode contoh.',
        statusCode: 403,
      );
    }
    if (response.statusCode == 429) {
      throw YoutubeApiException(
        'Terlalu banyak permintaan ke YouTube (429). Tunggu sebentar, lalu coba lagi, atau pakai mode contoh.',
        statusCode: 429,
      );
    }
    if (response.statusCode == 404) {
      throw const YoutubeApiException(
        'Konten tidak ditemukan (404).',
        statusCode: 404,
      );
    }
    if (response.statusCode != 200) {
      throw YoutubeApiException(
        'Permintaan ke YouTube gagal dengan status ${response.statusCode}.',
        statusCode: response.statusCode,
      );
    }
    final contentType =
        response.headers['content-type']?.toLowerCase() ?? '';
    if (contentType.contains('text/html')) {
      throw const YoutubeApiException(
        'YouTube mengembalikan halaman HTML, bukan JSON. Ini biasanya tanda pemeriksaan bot atau halaman persetujuan. Pakai mode contoh.',
      );
    }
    if (response.body.length < 50) {
      throw const YoutubeApiException(
        'Respons JSON dari YouTube terlalu pendek dan tidak dikenali.',
      );
    }
    dynamic decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      throw const YoutubeApiException(
        'Respons dari YouTube bukan JSON yang dikenali.',
      );
    }
    if (decoded is! Map<String, dynamic>) {
      throw const YoutubeApiException(
        'Respons dari YouTube bukan objek JSON yang dikenali.',
      );
    }
    _checkAlerts(decoded);
    return decoded;
  }

  void _checkAlerts(Map<String, dynamic> json) {
    final alerts = json['alerts'];
    if (alerts is! List || alerts.isEmpty) {
      return;
    }
    final first = alerts.first;
    if (first is! Map<String, dynamic>) {
      return;
    }
    final renderer = first['alertRenderer'];
    if (renderer is! Map<String, dynamic>) {
      return;
    }
    final type = (renderer['type'] as String?) ?? '';
    if (!type.toLowerCase().contains('error')) {
      return;
    }
    final text = innertubeText(renderer['text']);
    throw YoutubeApiException(
      text.isEmpty
          ? 'YouTube mengembalikan peringatan error tanpa penjelasan.'
          : 'YouTube mengembalikan error: $text',
    );
  }
}

String innertubeText(dynamic value) {
  if (value == null) {
    return '';
  }
  if (value is String) {
    return value;
  }
  if (value is Map<String, dynamic>) {
    final runs = value['runs'];
    if (runs is List) {
      final parts = <String>[];
      for (final run in runs) {
        if (run is Map<String, dynamic>) {
          final text = run['text'];
          if (text is String) {
            parts.add(text);
          }
        }
      }
      if (parts.isNotEmpty) {
        return parts.join();
      }
    }
    final simpleText = value['simpleText'];
    if (simpleText is String) {
      return simpleText;
    }
    final content = value['content'];
    if (content is String) {
      return content;
    }
  }
  return '';
}

String innertubeFixThumbnailUrl(String url) {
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

String? innertubeLastThumbnailUrl(Map<String, dynamic> renderer) {
  final thumbnail = renderer['thumbnail'];
  if (thumbnail is Map<String, dynamic>) {
    final candidates = thumbnail['thumbnails'] ?? thumbnail['sources'];
    if (candidates is List && candidates.isNotEmpty) {
      final last = candidates.last;
      if (last is Map<String, dynamic>) {
        final url = last['url'];
        if (url is String && url.isNotEmpty) {
          return innertubeFixThumbnailUrl(url);
        }
      }
    }
  }
  return null;
}

int innertubeParseViewCount(String? text) {
  if (text == null) {
    return 0;
  }
  final lower = text.toLowerCase();
  if (lower.contains('no views')) {
    return 0;
  }
  final match =
      RegExp(r'([\d]+(?:[.,][\d]+)*)\s*([a-z]*)').firstMatch(lower);
  if (match == null) {
    return 0;
  }
  final numberText = match.group(1) ?? '';
  final suffix = match.group(2) ?? '';
  const multipliers = <String, double>{
    'rb': 1000,
    'ribu': 1000,
    'k': 1000,
    'jt': 1000000,
    'juta': 1000000,
    'm': 1000000,
    'mn': 1000000,
    'b': 1000000000,
    'miliar': 1000000000,
  };
  final multiplier = multipliers[suffix];
  double value;
  if (multiplier != null) {
    value = double.tryParse(numberText.replaceAll(',', '.')) ?? 0;
  } else {
    value = double.tryParse(numberText.replaceAll(',', '')) ?? 0;
  }
  return (value * (multiplier ?? 1)).round();
}

Duration innertubeParseDuration(String? text) {
  if (text == null) {
    return Duration.zero;
  }
  final trimmed = text.trim();
  if (trimmed.isEmpty || trimmed.toUpperCase() == 'SHORTS') {
    return Duration.zero;
  }
  if (RegExp(r'^\d+$').hasMatch(trimmed)) {
    return Duration(seconds: int.tryParse(trimmed) ?? 0);
  }
  final parts = trimmed.split(RegExp(r'[:.]'));
  if (parts.isEmpty || parts.any((part) => int.tryParse(part) == null)) {
    return Duration.zero;
  }
  final numbers = parts.map(int.parse).toList();
  var total = 0;
  var unit = 1;
  for (var i = numbers.length - 1; i >= 0; i--) {
    total += numbers[i] * unit;
    unit *= 60;
  }
  return Duration(seconds: total);
}

bool _rendererIsLive(Map<String, dynamic> renderer) {
  final badges = renderer['badges'];
  if (badges is List) {
    for (final badge in badges) {
      if (badge is Map<String, dynamic>) {
        final badgeRenderer = badge['metadataBadgeRenderer'];
        if (badgeRenderer is Map<String, dynamic>) {
          final style = (badgeRenderer['style'] as String?) ?? '';
          final label = (badgeRenderer['label'] as String?) ?? '';
          if (style == 'BADGE_STYLE_TYPE_LIVE_NOW' || label == 'LIVE NOW') {
            return true;
          }
        }
      }
    }
  }
  final overlays = renderer['thumbnailOverlays'];
  if (overlays is List) {
    for (final overlay in overlays) {
      if (overlay is Map<String, dynamic>) {
        final status = overlay['thumbnailOverlayTimeStatusRenderer'];
        if (status is Map<String, dynamic>) {
          if ((status['style'] as String?) == 'LIVE') {
            return true;
          }
        }
      }
    }
  }
  return false;
}

(String, String) _byline(Map<String, dynamic> renderer) {
  for (final key in <String>['longBylineText', 'ownerText', 'shortBylineText']) {
    final byline = renderer[key];
    if (byline is Map<String, dynamic>) {
      final name = innertubeText(byline);
      var channelId = '';
      final runs = byline['runs'];
      if (runs is List && runs.isNotEmpty) {
        final firstRun = runs.first;
        if (firstRun is Map<String, dynamic>) {
          final endpoint = firstRun['navigationEndpoint'];
          if (endpoint is Map<String, dynamic>) {
            final browse = endpoint['browseEndpoint'];
            if (browse is Map<String, dynamic>) {
              channelId = (browse['browseId'] as String?) ?? '';
            }
          }
        }
      }
      if (name.isNotEmpty) {
        return (name, channelId);
      }
    }
  }
  return ('Channel', '');
}

Video? parseInnertubeVideo(
  Map<String, dynamic> renderer, {
  String category = 'Semua',
}) {
  final videoId = (renderer['videoId'] as String?) ?? '';
  if (videoId.isEmpty) {
    return null;
  }
  final title = innertubeText(renderer['title']);
  final byline = _byline(renderer);
  final lengthText = innertubeText(renderer['lengthText']);
  var duration = innertubeParseDuration(lengthText);
  if (duration == Duration.zero) {
    final lengthSeconds = renderer['lengthSeconds'];
    final seconds = int.tryParse('$lengthSeconds');
    if (seconds != null) {
      duration = Duration(seconds: seconds);
    }
  }
  final viewText = innertubeText(renderer['viewCountText']).isNotEmpty
      ? innertubeText(renderer['viewCountText'])
      : innertubeText(renderer['shortViewCountText']);
  final viewCount = innertubeParseViewCount(viewText);
  final description = innertubeText(renderer['descriptionSnippet']);
  final detailed = renderer['detailedMetadataSnippets'];
  var descriptionText = description;
  if (detailed is List && detailed.isNotEmpty) {
    final first = detailed.first;
    if (first is Map<String, dynamic>) {
      final snippet = innertubeText(first['snippetText']);
      if (snippet.isNotEmpty) {
        descriptionText = snippet;
      }
    }
  }
  return Video(
    id: videoId,
    title: title.isEmpty ? 'Tanpa judul' : title,
    channelName: byline.$1,
    channelId: byline.$2,
    category: category,
    duration: duration,
    viewsLabel: viewText.isNotEmpty
        ? viewText
        : (viewCount > 0 ? '$viewCount x ditonton' : 'Belum ada data tayang'),
    uploadedAgo: innertubeText(renderer['publishedTimeText']),
    description: descriptionText,
    gradientStart: const Color(0xFF1B3049),
    gradientEnd: const Color(0xFF0A1828),
    viewCount: viewCount,
    isLive: _rendererIsLive(renderer),
    thumbnailUrl: innertubeLastThumbnailUrl(renderer),
  );
}

ShortItem? parseInnertubeReel(Map<String, dynamic> renderer) {
  final videoId = (renderer['videoId'] as String?) ?? '';
  if (videoId.isEmpty) {
    return null;
  }
  final title = innertubeText(renderer['headline']);
  return ShortItem(
    id: videoId,
    title: title.isEmpty ? 'Tanpa judul' : title,
    channelName: 'Tidak diketahui',
    category: 'Semua',
    likes: 0,
    commentsCount: 0,
    gradientStart: const Color(0xFF1B3049),
    gradientEnd: const Color(0xFF0A1828),
    thumbnailUrl: innertubeLastThumbnailUrl(renderer),
  );
}

ShortItem? parseInnertubeShortsLockup(Map<String, dynamic> model) {
  var videoId = '';
  final onTap = model['onTap'];
  if (onTap is Map<String, dynamic>) {
    final command = onTap['innertubeCommand'];
    if (command is Map<String, dynamic>) {
      final reel = command['reelWatchEndpoint'];
      if (reel is Map<String, dynamic>) {
        videoId = (reel['videoId'] as String?) ?? '';
      }
      if (videoId.isEmpty) {
        final inline = model['inlinePlayerData'];
        if (inline is Map<String, dynamic>) {
          final onVisible = inline['onVisible'];
          if (onVisible is Map<String, dynamic>) {
            final innerCommand = onVisible['innertubeCommand'];
            if (innerCommand is Map<String, dynamic>) {
              final watch = innerCommand['watchEndpoint'];
              if (watch is Map<String, dynamic>) {
                videoId = (watch['videoId'] as String?) ?? '';
              }
            }
          }
        }
      }
    }
  }
  if (videoId.isEmpty) {
    return null;
  }
  final metadata = model['overlayMetadata'];
  var title = '';
  if (metadata is Map<String, dynamic>) {
    final primary = metadata['primaryText'];
    if (primary is Map<String, dynamic>) {
      title = (primary['content'] as String?) ?? innertubeText(primary);
    }
  }
  String? thumbnailUrl;
  final thumbnail = model['thumbnail'];
  if (thumbnail is Map<String, dynamic>) {
    final sources = thumbnail['sources'];
    if (sources is List && sources.isNotEmpty) {
      final last = sources.last;
      if (last is Map<String, dynamic>) {
        final url = last['url'];
        if (url is String && url.isNotEmpty) {
          thumbnailUrl = innertubeFixThumbnailUrl(url);
        }
      }
    }
  }
  if (thumbnailUrl == null) {
    final viewModel = model['thumbnailViewModel'];
    if (viewModel is Map<String, dynamic>) {
      final inner = viewModel['thumbnailViewModel'];
      if (inner is Map<String, dynamic>) {
        thumbnailUrl = innertubeLastThumbnailUrl(<String, dynamic>{
          'thumbnail': inner['image'],
        });
      }
    }
  }
  return ShortItem(
    id: videoId,
    title: title.isEmpty ? 'Tanpa judul' : title,
    channelName: 'Tidak diketahui',
    category: 'Semua',
    likes: 0,
    commentsCount: 0,
    gradientStart: const Color(0xFF1B3049),
    gradientEnd: const Color(0xFF0A1828),
    thumbnailUrl: thumbnailUrl,
  );
}

class NewPipePage {
  const NewPipePage({
    required this.videos,
    required this.shorts,
    this.continuationToken,
  });

  final List<Video> videos;
  final List<ShortItem> shorts;
  final String? continuationToken;
}

String? _continuationTokenFrom(Map<String, dynamic> renderer) {
  final endpoint = renderer['continuationEndpoint'];
  if (endpoint is Map<String, dynamic>) {
    final command = endpoint['continuationCommand'];
    if (command is Map<String, dynamic>) {
      final token = command['token'];
      if (token is String && token.isNotEmpty) {
        return token;
      }
    }
  }
  return null;
}

void _collectFrom(
  dynamic node,
  List<Video> videos,
  List<ShortItem> shorts,
  Set<String> seenVideoIds,
  Set<String> seenShortIds,
  List<String> tokens,
) {
  if (node is Map<String, dynamic>) {
    if (node.containsKey('videoRenderer')) {
      final renderer = node['videoRenderer'];
      if (renderer is Map<String, dynamic>) {
        final video = parseInnertubeVideo(renderer);
        if (video != null && seenVideoIds.add(video.id)) {
          videos.add(video);
        }
      }
      return;
    }
    if (node.containsKey('reelItemRenderer')) {
      final renderer = node['reelItemRenderer'];
      if (renderer is Map<String, dynamic>) {
        final short = parseInnertubeReel(renderer);
        if (short != null && seenShortIds.add(short.id)) {
          shorts.add(short);
        }
      }
      return;
    }
    if (node.containsKey('shortsLockupViewModel')) {
      final model = node['shortsLockupViewModel'];
      if (model is Map<String, dynamic>) {
        final short = parseInnertubeShortsLockup(model);
        if (short != null && seenShortIds.add(short.id)) {
          shorts.add(short);
        }
      }
      return;
    }
    if (node.containsKey('continuationItemRenderer')) {
      final renderer = node['continuationItemRenderer'];
      if (renderer is Map<String, dynamic>) {
        final token = _continuationTokenFrom(renderer);
        if (token != null) {
          tokens.add(token);
        }
      }
      return;
    }
    for (final value in node.values) {
      _collectFrom(value, videos, shorts, seenVideoIds, seenShortIds, tokens);
    }
  } else if (node is List) {
    for (final value in node) {
      _collectFrom(value, videos, shorts, seenVideoIds, seenShortIds, tokens);
    }
  }
}

NewPipePage collectInnertubeItems(Map<String, dynamic> json) {
  final videos = <Video>[];
  final shorts = <ShortItem>[];
  final seenVideoIds = <String>{};
  final seenShortIds = <String>{};
  final tokens = <String>[];
  _collectFrom(json, videos, shorts, seenVideoIds, seenShortIds, tokens);
  return NewPipePage(
    videos: videos,
    shorts: shorts,
    continuationToken: tokens.isEmpty ? null : tokens.last,
  );
}

NewPipePage parseInnertubeSearchBody(String body) {
  final decoded = jsonDecode(body);
  if (decoded is! Map<String, dynamic>) {
    throw const YoutubeApiException(
      'Respons search dari YouTube bukan objek JSON yang dikenali.',
    );
  }
  return collectInnertubeItems(decoded);
}

NewPipePage parseInnertubeBrowseBody(String body) {
  final decoded = jsonDecode(body);
  if (decoded is! Map<String, dynamic>) {
    throw const YoutubeApiException(
      'Respons browse dari YouTube bukan objek JSON yang dikenali.',
    );
  }
  return collectInnertubeItems(decoded);
}

NewPipePage parseInnertubeContinuationBody(String body) {
  final decoded = jsonDecode(body);
  if (decoded is! Map<String, dynamic>) {
    throw const YoutubeApiException(
      'Respons continuation dari YouTube bukan objek JSON yang dikenali.',
    );
  }
  final commands = decoded['onResponseReceivedCommands'];
  if (commands is List) {
    for (final command in commands) {
      if (command is Map<String, dynamic>) {
        final action = command['appendContinuationItemsAction'];
        if (action is Map<String, dynamic>) {
          final items = action['continuationItems'];
          if (items is List) {
            return collectInnertubeItems(
              <String, dynamic>{'continuationItems': items},
            );
          }
        }
      }
    }
  }
  return collectInnertubeItems(decoded);
}

Video parseInnertubePlayerBody(String body, String videoId) {
  final decoded = jsonDecode(body);
  if (decoded is! Map<String, dynamic>) {
    throw const YoutubeApiException(
      'Respons player dari YouTube bukan objek JSON yang dikenali.',
    );
  }
  final playability = decoded['playabilityStatus'];
  if (playability is Map<String, dynamic>) {
    final status = (playability['status'] as String?) ?? '';
    if (status.isNotEmpty && status.toUpperCase() != 'OK') {
      final reason = (playability['reason'] as String?) ?? '';
      final lowerReason = reason.toLowerCase();
      if (lowerReason.contains('bot')) {
        throw YoutubeApiException(
          'YouTube menduga permintaan ini berasal dari bot dan meminta konfirmasi. Video tidak bisa dimuat tanpa akun. Alasan: $reason',
        );
      }
      if (lowerReason.contains('private')) {
        throw const YoutubeApiException('Video ini privat.');
      }
      throw YoutubeApiException(
        'Video tidak bisa diputar (status $status).${reason.isEmpty ? '' : ' Alasan: $reason'}',
      );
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
  final thumbnail = details['thumbnail'];
  String? thumbnailUrl;
  if (thumbnail is Map<String, dynamic>) {
    thumbnailUrl = innertubeLastThumbnailUrl(
      <String, dynamic>{'thumbnail': thumbnail},
    );
  }
  String? streamUrl;
  var cipheredOnly = false;
  final streamingData = decoded['streamingData'];
  if (streamingData is Map<String, dynamic>) {
    final formats = <Map<String, dynamic>>[];
    for (final key in <String>['formats', 'adaptiveFormats']) {
      final list = streamingData[key];
      if (list is List) {
        for (final format in list) {
          if (format is Map<String, dynamic>) {
            formats.add(format);
          }
        }
      }
    }
    for (final format in formats) {
      final url = format['url'];
      if (url is String && url.isNotEmpty) {
        final mimeType = (format['mimeType'] as String?) ?? '';
        if (mimeType.contains('video/mp4')) {
          streamUrl = url;
          break;
        }
        streamUrl ??= url;
      }
    }
    if (streamUrl == null) {
      cipheredOnly = formats.any(
        (format) =>
            format.containsKey('signatureCipher') ||
            format.containsKey('cipher'),
      );
    }
  }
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
    thumbnailUrl: thumbnailUrl,
    streamUrl: streamUrl,
    cipheredOnly: cipheredOnly,
  );
}

String _randomCpn() {
  const alphabet =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';
  final random = math.Random.secure();
  final buffer = StringBuffer();
  for (var i = 0; i < 16; i++) {
    buffer.write(alphabet[random.nextInt(alphabet.length)]);
  }
  return buffer.toString();
}

Map<String, dynamic> buildInnertubeRequestBody({
  required String clientVersion,
  String? query,
  String? browseId,
  String? continuation,
  String? videoId,
  bool forPlayer = false,
}) {
  final client = <String, dynamic>{
    'hl': 'id',
    'gl': 'ID',
    'clientName': InnertubeClient.clientName,
    'clientVersion': clientVersion,
    'originalUrl': 'https://www.youtube.com',
    'platform': 'DESKTOP',
    'utcOffsetMinutes': 0,
  };
  final body = <String, dynamic>{
    'context': <String, dynamic>{
      'client': client,
      'request': <String, dynamic>{
        'internalExperimentFlags': <dynamic>[],
        'useSsl': true,
      },
      'user': <String, dynamic>{'lockedSafetyMode': false},
    },
  };
  if (continuation != null) {
    body['continuation'] = continuation;
    return body;
  }
  if (forPlayer && videoId != null) {
    body['videoId'] = videoId;
    body['contentCheckOk'] = true;
    body['racyCheckOk'] = true;
    body['cpn'] = _randomCpn();
    body['playbackContext'] = <String, dynamic>{
      'contentPlaybackContext': <String, dynamic>{
        'referer': 'https://www.youtube.com/watch?v=$videoId',
      },
    };
    return body;
  }
  if (browseId != null) {
    body['browseId'] = browseId;
    return body;
  }
  if (query != null) {
    body['query'] = query;
    return body;
  }
  return body;
}

class NewPipeStyleDataSource implements VideoDataSource {
  NewPipeStyleDataSource({
    http.Client? client,
    String? clientVersion,
    InnertubeClient? innertube,
  }) : _innertube =
            innertube ?? InnertubeClient(client: client, clientVersion: clientVersion);

  static const String trendingBrowseId = 'FEtrending';

  final InnertubeClient _innertube;
  String? _lastContinuationToken;
  String? _lastContinuationKind;

  InnertubeClient get innertube => _innertube;

  @override
  String? get lastContinuationToken => _lastContinuationToken;

  Future<Map<String, dynamic>> _post(
    String endpoint,
    Map<String, dynamic> Function(String version) buildBody,
  ) async {
    final version = await _innertube.clientVersion();
    return _innertube.postJson(endpoint, buildBody(version));
  }

  Future<NewPipePage> _searchPage(String query) async {
    final json = await _post(
      'search',
      (version) => buildInnertubeRequestBody(
        clientVersion: version,
        query: query,
      ),
    );
    final page = collectInnertubeItems(json);
    _lastContinuationToken = page.continuationToken;
    _lastContinuationKind = 'search';
    return page;
  }

  Future<NewPipePage> _browsePage() async {
    final json = await _post(
      'browse',
      (version) => buildInnertubeRequestBody(
        clientVersion: version,
        browseId: trendingBrowseId,
      ),
    );
    final page = collectInnertubeItems(json);
    _lastContinuationToken = page.continuationToken;
    _lastContinuationKind = 'browse';
    return page;
  }

  @override
  Future<List<Video>> fetchVideos({String? query, String? category}) async {
    if (query != null && query.trim().isNotEmpty) {
      return searchVideos(query);
    }
    final normalizedCategory = (category ?? 'Semua').trim();
    if (normalizedCategory == 'Live') {
      final page = await _searchPage('live');
      return page.videos.where((video) => video.isLive).toList();
    }
    if (normalizedCategory == 'Semua' ||
        normalizedCategory == 'Baru diupload') {
      final page = await _browsePage();
      return page.videos;
    }
    final page = await _searchPage(normalizedCategory);
    return page.videos;
  }

  @override
  Future<List<Video>> searchVideos(String query) async {
    final page = await _searchPage(query);
    return page.videos;
  }

  @override
  Future<List<ShortItem>> fetchShorts({String? query}) async {
    final page = (query != null && query.trim().isNotEmpty)
        ? await _searchPage(query)
        : await _browsePage();
    return page.shorts;
  }

  @override
  Future<Video?> fetchVideoDetail(String videoId) async {
    final json = await _post(
      'player',
      (version) => buildInnertubeRequestBody(
        clientVersion: version,
        videoId: videoId,
        forPlayer: true,
      ),
    );
    final body = jsonEncode(json);
    return parseInnertubePlayerBody(body, videoId);
  }

  @override
  Future<List<Video>> fetchContinuation(
    String token, {
    String? kind,
  }) async {
    final endpointKind = kind ?? _lastContinuationKind ?? 'search';
    final endpoint = endpointKind == 'browse' ? 'browse' : 'search';
    final json = await _post(
      endpoint,
      (version) => buildInnertubeRequestBody(
        clientVersion: version,
        continuation: token,
      ),
    );
    final parsed = parseInnertubeContinuationBody(jsonEncode(json));
    _lastContinuationToken = parsed.continuationToken;
    _lastContinuationKind = endpointKind;
    return parsed.videos;
  }

  Future<List<Video>> fetchMoreVideos() async {
    final token = _lastContinuationToken;
    if (token == null || token.isEmpty) {
      return <Video>[];
    }
    return fetchContinuation(token, kind: _lastContinuationKind);
  }
}
