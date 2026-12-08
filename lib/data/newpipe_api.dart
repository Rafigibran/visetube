import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../models.dart';
import 'stream_extraction.dart';
import 'youtube_api.dart';

export 'stream_extraction.dart' show YoutubeApiException;

class InnertubeClient {
  InnertubeClient({
    http.Client? client,
    String? clientVersion,
    Duration? timeout,
  }) : _client = client ?? http.Client(),
       _overrideVersion = clientVersion,
       _timeout = timeout ?? const Duration(seconds: 15);

  static const String baseUrl = 'https://www.youtube.com/youtubei/v1/';
  static const String fallbackClientVersion = '2.20260805.01.00';
  static const String clientName = 'WEB';
  static const String clientNameId = '1';
  static const String androidClientName = 'ANDROID';
  static const String androidClientNameId = '3';
  // Versi client ANDROID yang dipin. Versi ini terverifikasi mengembalikan
  // format progresif ber-URL langsung pada 2026-12-08, tetapi bisa basi
  // bila YouTube menolaknya; saat itu player akan jatuh ke fallback WEB
  // dan, bila itu pun gagal, ke mode contoh lewat ApiClient.
  static const String androidClientVersion = '20.10.38';
  static const String androidPlatform = 'MOBILE';

  /// Client VISIONOS (YouTube untuk visionOS), seperti yang dipakai
  /// NewPipeExtractor untuk mengambil stream: nilainya dari
  /// ClientsConstants.java (VISIONOS_CLIENT_ID/NAME/VERSION,
  /// VISIONOS_DEVICE_MODEL, VISIONOS_VERSION). Client ini BUKAN
  /// dipakai extractor untuk search/browse, hanya untuk player, dan
  /// hanya memberi format adaptive + manifest HLS, bukan progresif.
  static const String visionOsClientName = 'VISIONOS';
  static const String visionOsClientNameId = '101';
  static const String visionOsClientVersion = '1.04';
  static const String visionOsDeviceModel = 'RealityDevice17,1';
  static const String visionOsOsVersion = '26.6.0.23O770';
  static const String gapisBaseUrl =
      'https://youtubei.googleapis.com/youtubei/v1/';

  /// User-Agent VISIONOS, mengikuti getVisionOsUserAgent di
  /// YoutubeParsingHelper.java: nama paket + versi client, model
  /// perangkat, versi visionOS, dan kode negara.
  static String visionOsUserAgent([String countryCode = 'GB']) {
    return 'com.google.visionos.youtube/1.04(RealityDevice17,1; '
        'U; CPU visionOS 26_6_0 like Mac OS X; $countryCode)';
  }

  /// Header untuk request VISIONOS: User-Agent visionOS dan
  /// X-Goog-Api-Format-Version 2, seperti di YoutubeStreamHelper.java
  /// (getVisionOsPlayerResponse). Tidak ada Cookie consent di sini.
  static Map<String, String> visionOsHeaders() {
    return <String, String>{
      'Content-Type': 'application/json',
      'User-Agent': visionOsUserAgent(),
      'X-Goog-Api-Format-Version': '2',
    };
  }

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
      // Lanjut ke fallback halaman HTML di bawah.
    }
    // Fallback seperti extractor: halaman hasil search HTML, yang
    // membawa versi client di serviceTrackingParams dan regex.
    // (YoutubeParsingHelper.extractClientVersionFromHtmlSearchResultsPage)
    try {
      final htmlVersion = await _extractClientVersionFromHtml();
      if (htmlVersion != null && htmlVersion.isNotEmpty) {
        return htmlVersion;
      }
    } catch (_) {
      // Lanjut ke hardcoded fallback di bawah.
    }
    return fallbackClientVersion;
  }

  /// Ekstraksi versi client WEB dari halaman search HTML.
  ///
  /// Urutan mengikuti extractor: serviceTrackingParams service CSI
  /// key cver, lalu ECATCHER key client.version, lalu regex
  /// INNERTUBE_CONTEXT_CLIENT_VERSION. Mengembalikan null bila
  /// tidak ada yang cocok, agar pemanggil jatuh ke hardcoded.
  Future<String?> _extractClientVersionFromHtml() async {
    final response = await _client
        .get(
          Uri.parse('https://www.youtube.com/results?search_query=&ucbcb=1'),
          headers: <String, String>{'Cookie': 'SOCS=CAE='},
        )
        .timeout(_timeout);
    if (response.statusCode != 200) {
      return null;
    }
    final body = response.body;
    final initialData = _initialDataFromHtml(body);
    if (initialData != null) {
      final version = _versionFromServiceTrackingParams(initialData);
      if (version != null) {
        return version;
      }
    }
    for (final pattern in <RegExp>[
      RegExp(r'INNERTUBE_CONTEXT_CLIENT_VERSION":"([0-9.]+)"'),
      RegExp(r'innertube_context_client_version":"([0-9.]+)"'),
      RegExp(r'client\.version=([0-9.]+)'),
    ]) {
      final match = pattern.firstMatch(body);
      final candidate = match?.group(1);
      if (candidate != null && _looksLikeClientVersion(candidate)) {
        return candidate;
      }
    }
    return null;
  }

  static bool _looksLikeClientVersion(String value) {
    return RegExp(r'^\d+\.\d+(\.\d+){0,2}$').hasMatch(value);
  }

  /// Mengambil objek ytInitialData dari HTML dengan memindai kurung
  /// kurawal yang seimbang dari penanda pertama. Mengembalikan null
  /// bila penanda atau JSON-nya tidak ditemukan / tidak bisa di-parse.
  static Map<String, dynamic>? _initialDataFromHtml(String html) {
    const marker = 'ytInitialData';
    final markerIndex = html.indexOf(marker);
    if (markerIndex < 0) {
      return null;
    }
    final openIndex = html.indexOf('{', markerIndex);
    if (openIndex < 0) {
      return null;
    }
    var depth = 0;
    String? stringQuote;
    var escaped = false;
    for (var i = openIndex; i < html.length; i++) {
      final char = html[i];
      if (stringQuote != null) {
        if (escaped) {
          escaped = false;
        } else if (char == '\\') {
          escaped = true;
        } else if (char == stringQuote) {
          stringQuote = null;
        }
        continue;
      }
      if (char == '"' || char == "'") {
        stringQuote = char;
      } else if (char == '{') {
        depth++;
      } else if (char == '}') {
        depth--;
        if (depth == 0) {
          try {
            final decoded = jsonDecode(html.substring(openIndex, i + 1));
            if (decoded is Map<String, dynamic>) {
              return decoded;
            }
          } catch (_) {
            return null;
          }
          return null;
        }
      }
    }
    return null;
  }

  static String? _versionFromServiceTrackingParams(
    Map<String, dynamic> initialData,
  ) {
    final responseContext = initialData['responseContext'];
    if (responseContext is! Map<String, dynamic>) {
      return null;
    }
    final params = responseContext['serviceTrackingParams'];
    if (params is! List) {
      return null;
    }
    String? find(String service, String key) {
      for (final entry in params) {
        if (entry is! Map<String, dynamic>) {
          continue;
        }
        if (entry['service'] != service) {
          continue;
        }
        final entries = entry['params'];
        if (entries is! List) {
          continue;
        }
        for (final param in entries) {
          if (param is Map<String, dynamic> && param['key'] == key) {
            final value = param['value'];
            if (value is String && _looksLikeClientVersion(value)) {
              return value;
            }
          }
        }
      }
      return null;
    }

    return find('CSI', 'cver') ?? find('ECATCHER', 'client.version');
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
    return clientHeadersFor(
      version: version,
      clientNameId: clientNameId,
      includeConsentCookie: true,
    );
  }

  Map<String, String> clientHeadersFor({
    required String version,
    required String clientNameId,
    required bool includeConsentCookie,
  }) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Origin': 'https://www.youtube.com',
      'Referer': 'https://www.youtube.com',
      'X-YouTube-Client-Name': clientNameId,
      'X-YouTube-Client-Version': version,
    };
    if (includeConsentCookie) {
      headers['Cookie'] = 'SOCS=CAE=';
    }
    return headers;
  }

  Future<Map<String, dynamic>> postJson(
    String endpoint,
    Map<String, dynamic> body,
  ) async {
    final version = await clientVersion();
    return postJsonForClient(
      endpoint,
      body,
      clientVersion: version,
      clientNameId: clientNameId,
      includeConsentCookie: true,
    );
  }

  Future<Map<String, dynamic>> postJsonForClient(
    String endpoint,
    Map<String, dynamic> body, {
    required String clientVersion,
    required String clientNameId,
    required bool includeConsentCookie,
    String? baseUrl,
    Map<String, String>? queryParameters,
    Map<String, String>? headersOverride,
  }) async {
    final query = <String, String>{'prettyPrint': 'false'};
    if (queryParameters != null) {
      query.addAll(queryParameters);
    }
    final base = Uri.parse(baseUrl ?? InnertubeClient.baseUrl);
    final uri = base.replace(
      pathSegments: <String>[
        ...base.pathSegments.where((segment) => segment.isNotEmpty),
        endpoint,
      ],
      queryParameters: query,
    );
    http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers:
                headersOverride ??
                clientHeadersFor(
                  version: clientVersion,
                  clientNameId: clientNameId,
                  includeConsentCookie: includeConsentCookie,
                ),
            body: jsonEncode(body),
          )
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

  /// Mengambil `visitorData` dari endpoint `visitor_id`, mengikuti
  /// YoutubeParsingHelper.getVisitorDataFromInnertube: POST body
  /// context client yang sama, lalu baca
  /// `responseContext.visitorData`. Mengembalikan null bila gagal
  /// apa pun, agar pemanggil bisa tetap mencoba player tanpa
  /// visitorData (terbukti masih bekerja untuk VISIONOS dari VM
  /// pada 2026-12-08), bukan gagal total.
  Future<String?> fetchVisitorData({
    required String clientName,
    required String clientVersion,
    required Map<String, String> headers,
    Map<String, dynamic>? clientExtras,
    String? baseUrl,
  }) async {
    final client = <String, dynamic>{
      'clientName': clientName,
      'clientVersion': clientVersion,
      'hl': 'en-GB',
      'gl': 'GB',
      'utcOffsetMinutes': 0,
    };
    if (clientExtras != null) {
      client.addAll(clientExtras);
    }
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
    try {
      final uri = Uri.parse(
        '${baseUrl ?? InnertubeClient.baseUrl}visitor_id?prettyPrint=false',
      );
      final response = await _client
          .post(uri, headers: headers, body: jsonEncode(body))
          .timeout(_timeout);
      if (response.statusCode != 200) {
        return null;
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        return null;
      }
      final responseContext = decoded['responseContext'];
      if (responseContext is! Map<String, dynamic>) {
        return null;
      }
      final visitorData = responseContext['visitorData'];
      if (visitorData is String && visitorData.isNotEmpty) {
        return visitorData;
      }
    } catch (_) {
      return null;
    }
    return null;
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
    final contentType = response.headers['content-type']?.toLowerCase() ?? '';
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
  final match = RegExp(r'([\d]+(?:[.,][\d]+)*)\s*([a-z]*)').firstMatch(lower);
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
  for (final key in <String>[
    'longBylineText',
    'ownerText',
    'shortBylineText',
  ]) {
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
            return collectInnertubeItems(<String, dynamic>{
              'continuationItems': items,
            });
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
  // Delegasi ke lapisan ekstraksi di stream_extraction.dart agar
  // pemilihan stream dan pemetaan playabilityStatus tidak menumpuk
  // di fungsi parse ini.
  return parsePlayerResponse(decoded, videoId);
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

/// Nonce pemutaran konten 16 karakter (cpn), alfabet yang sama
/// seperti yang dipakai extractor untuk generateContentPlaybackNonce.
String newContentPlaybackNonce() => _randomCpn();

/// Parameter `t` untuk request player VISIONOS: string acak 12
/// karakter dari alfabet yang sama, mengikuti
/// YoutubeParsingHelper.generateTParameter.
String generateTParameter() {
  const alphabet =
      'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_';
  final random = math.Random.secure();
  final buffer = StringBuffer();
  for (var i = 0; i < 12; i++) {
    buffer.write(alphabet[random.nextInt(alphabet.length)]);
  }
  return buffer.toString();
}

/// Body request player client VISIONOS, mengikuti
/// YoutubeParsingHelper.prepareJsonBuilder +
/// YoutubeStreamHelper.getVisionOsPlayerResponse: field client
/// lengkap dengan device, clientScreen WATCH, visitorData bila ada,
/// tanpa originalUrl dan tanpa playbackContext. cpn wajib.
Map<String, dynamic> buildVisionOsPlayerBody({
  required String? visitorData,
  required String videoId,
  required String cpn,
}) {
  final client = <String, dynamic>{
    'clientName': InnertubeClient.visionOsClientName,
    'clientVersion': InnertubeClient.visionOsClientVersion,
    'clientScreen': 'WATCH',
    'platform': InnertubeClient.androidPlatform,
    'deviceMake': 'Apple',
    'deviceModel': InnertubeClient.visionOsDeviceModel,
    'osName': 'visionOS',
    'osVersion': InnertubeClient.visionOsOsVersion,
    'hl': 'en-GB',
    'gl': 'GB',
    'utcOffsetMinutes': 0,
  };
  if (visitorData != null && visitorData.isNotEmpty) {
    client['visitorData'] = visitorData;
  }
  return <String, dynamic>{
    'context': <String, dynamic>{
      'client': client,
      'request': <String, dynamic>{
        'internalExperimentFlags': <dynamic>[],
        'useSsl': true,
      },
      'user': <String, dynamic>{'lockedSafetyMode': false},
    },
    'videoId': videoId,
    'cpn': cpn,
    'contentCheckOk': true,
    'racyCheckOk': true,
  };
}

Map<String, dynamic> buildInnertubeRequestBody({
  required String clientVersion,
  String clientName = InnertubeClient.clientName,
  String platform = 'DESKTOP',
  String? query,
  String? browseId,
  String? continuation,
  String? videoId,
  bool forPlayer = false,
}) {
  final client = <String, dynamic>{
    'hl': 'id',
    'gl': 'ID',
    'clientName': clientName,
    'clientVersion': clientVersion,
    'originalUrl': 'https://www.youtube.com',
    'platform': platform,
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

/// Jenis client dalam rantai percobaan player. Setiap jenis
/// memakai URL dasar, header, dan bentuk body-nya sendiri.
enum InnertubePlayerClientKind { android, visionOs, web }

/// Satu percobaan client untuk endpoint player.
///
/// Setiap percobaan membawa context dan header client-nya sendiri,
/// mengikuti pola rantai client di NewPipe: satu client gagal, coba
/// client berikutnya dengan identitasnya sendiri.
class InnertubePlayerAttempt {
  const InnertubePlayerAttempt({
    required this.clientName,
    required this.clientNameId,
    required this.platform,
    required this.includeConsentCookie,
    required this.kind,
    this.clientVersion,
  });

  /// Client ANDROID dengan versi yang dipin. Versi yang basi ditandai
  /// oleh respons HTTP 400 dari YouTube; kegagalan itu memicu fallback,
  /// bukan crash, dan versi harus diperbarui bila 400 terjadi terus.
  ///
  /// Client ANDROID tidak ada di NewPipeExtractor versi yang dipelajari
  /// (ClientsConstants.java hanya mendefinisikan WEB, WEB_REMIX, dan
  /// VISIONOS); client ini ditambahkan karena terbukti live memberi
  /// format progresif ber-URL langsung, dan disebut apa adanya di README.
  factory InnertubePlayerAttempt.android() {
    return const InnertubePlayerAttempt(
      clientName: InnertubeClient.androidClientName,
      clientNameId: InnertubeClient.androidClientNameId,
      platform: InnertubeClient.androidPlatform,
      includeConsentCookie: false,
      kind: InnertubePlayerClientKind.android,
      clientVersion: InnertubeClient.androidClientVersion,
    );
  }

  /// Client VISIONOS, mengikuti InnertubeClientRequestInfo.ofVisionOsClient
  /// dan YoutubeStreamHelper.getVisionOsPlayerResponse.
  factory InnertubePlayerAttempt.visionOs() {
    return const InnertubePlayerAttempt(
      clientName: InnertubeClient.visionOsClientName,
      clientNameId: InnertubeClient.visionOsClientNameId,
      platform: InnertubeClient.androidPlatform,
      includeConsentCookie: false,
      kind: InnertubePlayerClientKind.visionOs,
    );
  }

  /// Client WEB. `clientVersion` null berarti versi diambil dari
  /// ekstraksi `sw.js_data` pada saat percobaan berjalan.
  factory InnertubePlayerAttempt.web() {
    return const InnertubePlayerAttempt(
      clientName: InnertubeClient.clientName,
      clientNameId: InnertubeClient.clientNameId,
      platform: 'DESKTOP',
      includeConsentCookie: true,
      kind: InnertubePlayerClientKind.web,
    );
  }

  final String clientName;
  final String clientNameId;
  final String platform;
  final bool includeConsentCookie;
  final InnertubePlayerClientKind kind;
  final String? clientVersion;
}

/// Layanan streaming: membungkus endpoint player Innertube dan mencoba
/// rantai client sampai menemukan stream yang bisa diputar.
///
/// Urutan berdasarkan bukti live 2026-12-08 untuk video yang sama
/// (dQw4w9WgXcQ): ANDROID 20.10.38 mengembalikan status OK dengan
/// itag 18 ber-URL langsung yang lolos probe Range 206; VISIONOS
/// mengembalikan status OK dengan 27 format adaptive + manifest HLS
/// yang lolos GET 200; WEB mengembalikan UNPLAYABLE tanpa
/// streamingData, bahkan dengan visitorData. WEB tetap dicoba
/// terakhir sebagai metadata. Client lain tidak ditambahkan tanpa
/// bukti live yang sama. Layanan ini tidak menyalin kode NewPipe;
/// hanya pola rantai client dan pemisahan service/extractor/info
/// yang ditiru.
class YoutubeStreamingService {
  YoutubeStreamingService(this._innertube);

  final InnertubeClient _innertube;

  Future<Video> fetchVideoDetail(String videoId) async {
    final attempts = <InnertubePlayerAttempt>[
      InnertubePlayerAttempt.android(),
      InnertubePlayerAttempt.visionOs(),
      InnertubePlayerAttempt.web(),
    ];
    Video? lastParsed;
    Object? lastError;
    for (final attempt in attempts) {
      try {
        final Video parsed;
        if (attempt.kind == InnertubePlayerClientKind.visionOs) {
          parsed = await _fetchVisionOs(videoId);
        } else {
          final version =
              attempt.clientVersion ?? await _innertube.clientVersion();
          final json = await _innertube.postJsonForClient(
            'player',
            buildInnertubeRequestBody(
              clientVersion: version,
              clientName: attempt.clientName,
              platform: attempt.platform,
              videoId: videoId,
              forPlayer: true,
            ),
            clientVersion: version,
            clientNameId: attempt.clientNameId,
            includeConsentCookie: attempt.includeConsentCookie,
          );
          parsed = parsePlayerResponse(json, videoId);
        }
        if (parsed.hasStreamUrl) {
          return parsed;
        }
        // Tidak ada stream yang bisa dipakai (mis. hanya cipher atau
        // hanya adaptive): simpan detailnya, lalu coba client berikut.
        lastParsed = parsed;
        lastError = null;
      } catch (error) {
        lastError = error;
      }
    }
    // Semua client habis. Bila ada detail tanpa stream, kembalikan
    // detail itu agar UI menampilkan catatan yang jujur. Bila tidak
    // ada, lempar error terakhir (bukan error client pertama).
    if (lastParsed != null) {
      return lastParsed;
    }
    if (lastError != null) {
      throw lastError;
    }
    throw const YoutubeApiException(
      'Detail video tidak bisa dimuat dari YouTube.',
    );
  }

  /// Percobaan player VISIONOS, mengikuti
  /// YoutubeStreamHelper.getVisionOsPlayerResponse: visitorData
  /// diambil dulu dari endpoint visitor_id (null bila gagal, tetap
  /// dilanjutkan karena terbukti bekerja tanpa visitorData dari VM),
  /// lalu POST ke URL gapis dengan parameter t dan id, header
  /// User-Agent visionOS + X-Goog-Api-Format-Version 2.
  Future<Video> _fetchVisionOs(String videoId) async {
    final visitorData = await _innertube.fetchVisitorData(
      clientName: InnertubeClient.visionOsClientName,
      clientVersion: InnertubeClient.visionOsClientVersion,
      headers: InnertubeClient.visionOsHeaders(),
      clientExtras: <String, dynamic>{
        'clientScreen': 'WATCH',
        'platform': InnertubeClient.androidPlatform,
        'deviceMake': 'Apple',
        'deviceModel': InnertubeClient.visionOsDeviceModel,
        'osName': 'visionOS',
        'osVersion': InnertubeClient.visionOsOsVersion,
      },
    );
    final json = await _innertube.postJsonForClient(
      'player',
      buildVisionOsPlayerBody(
        visitorData: visitorData,
        videoId: videoId,
        cpn: newContentPlaybackNonce(),
      ),
      clientVersion: InnertubeClient.visionOsClientVersion,
      clientNameId: InnertubeClient.visionOsClientNameId,
      includeConsentCookie: false,
      baseUrl: InnertubeClient.gapisBaseUrl,
      queryParameters: <String, String>{
        't': generateTParameter(),
        'id': videoId,
      },
      headersOverride: InnertubeClient.visionOsHeaders(),
    );
    return parsePlayerResponse(json, videoId);
  }
}

class NewPipeStyleDataSource implements VideoDataSource {
  NewPipeStyleDataSource({
    http.Client? client,
    String? clientVersion,
    InnertubeClient? innertube,
    YoutubeStreamingService? streamingService,
  }) : _innertube =
           innertube ??
           InnertubeClient(client: client, clientVersion: clientVersion) {
    _streamingService = streamingService ?? YoutubeStreamingService(_innertube);
  }

  /// Query search untuk feed Beranda. Endpoint browse FEtrending
  /// TERBUKTI mengembalikan HTTP 400 INVALID_ARGUMENT dari VM pada
  /// 2026-12-08 untuk semua varian yang dicoba (tanpa params, dengan
  /// params VIDEOS_TAB_PARAMS dari YoutubeTrendingExtractor, dengan
  /// visitorData, versi hardcoded, maupun client ANDROID), jadi feed
  /// TIDAK boleh memakai browse. Search WEB dengan query nyata
  /// terbukti mengembalikan video, jadi feed memakai search.
  static const Map<String, String> feedSearchQueries = <String, String>{
    'Semua': 'trending',
    'Baru diupload': 'video terbaru',
  };

  final InnertubeClient _innertube;
  late final YoutubeStreamingService _streamingService;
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
      (version) =>
          buildInnertubeRequestBody(clientVersion: version, query: query),
    );
    final page = collectInnertubeItems(json);
    _lastContinuationToken = page.continuationToken;
    _lastContinuationKind = 'search';
    return page;
  }

  Future<NewPipePage> _feedPage(String category) async {
    final query = feedSearchQueries[category] ?? category;
    return _searchPage(query);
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
      final page = await _feedPage(normalizedCategory);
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
    // Shorts juga memakai search WEB, bukan browse: browse FEtrending
    // terbukti 400, dan search mengembalikan reelItemRenderer.
    final page = (query != null && query.trim().isNotEmpty)
        ? await _searchPage(query)
        : await _searchPage('shorts');
    return page.shorts;
  }

  @override
  Future<Video?> fetchVideoDetail(String videoId) {
    return _streamingService.fetchVideoDetail(videoId);
  }

  @override
  Future<List<Video>> fetchContinuation(String token, {String? kind}) async {
    // Semua continuation di ViseTube berasal dari respons search,
    // jadi endpoint-nya selalu search. Parameter kind dipertahankan
    // untuk kompatibilitas pemanggil lama; nilainya tidak lagi
    // memilih endpoint browse yang terbukti mati.
    const endpoint = 'search';
    final json = await _post(
      endpoint,
      (version) => buildInnertubeRequestBody(
        clientVersion: version,
        continuation: token,
      ),
    );
    final parsed = parseInnertubeContinuationBody(jsonEncode(json));
    _lastContinuationToken = parsed.continuationToken;
    _lastContinuationKind = 'search';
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
