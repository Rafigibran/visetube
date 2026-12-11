import 'package:flutter/material.dart';

class Channel {
  const Channel({
    required this.id,
    required this.name,
    required this.subscribers,
    required this.color,
    this.description = '',
  });

  final String id;
  final String name;
  final String subscribers;
  final Color color;
  final String description;

  String get initials {
    final parts = name.split(' ').where((part) => part.isNotEmpty).toList();
    if (parts.isEmpty) {
      return '?';
    }
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
  }
}

class Video {
  const Video({
    required this.id,
    required this.title,
    required this.channelName,
    required this.category,
    required this.duration,
    required this.viewsLabel,
    required this.uploadedAgo,
    required this.description,
    required this.gradientStart,
    required this.gradientEnd,
    this.viewCount = 0,
    this.likeCount = 0,
    this.isLive = false,
    this.isNew = false,
    this.thumbnailUrl,
    this.channelId = '',
    this.streamUrl,
    this.httpHeaders,
    this.cipheredOnly = false,
    this.adaptiveOnly = false,
  });

  final String id;
  final String title;
  final String channelName;
  final String category;
  final Duration duration;
  final String viewsLabel;
  final String uploadedAgo;
  final String description;
  final Color gradientStart;
  final Color gradientEnd;
  final int viewCount;
  final int likeCount;
  final bool isLive;
  final bool isNew;
  final String? thumbnailUrl;
  final String channelId;
  final String? streamUrl;

  /// Header tambahan untuk pemutar, mis. User-Agent pada manifest HLS.
  final Map<String, String>? httpHeaders;
  final bool cipheredOnly;
  final bool adaptiveOnly;

  bool get hasThumbnail => thumbnailUrl != null && thumbnailUrl!.isNotEmpty;
  bool get hasStreamUrl => streamUrl != null && streamUrl!.isNotEmpty;
  bool get hasPlayableStream => hasStreamUrl;

  String get formattedDuration {
    if (isLive) {
      return 'LIVE';
    }
    return formatDuration(duration);
  }

  factory Video.fromYoutubeJson(Map<String, dynamic> json) {
    final idValue = json['id'];
    final String id;
    if (idValue is Map<String, dynamic>) {
      id = (idValue['videoId'] as String?) ?? '';
    } else {
      id = (idValue as String?) ?? '';
    }
    final snippet = (json['snippet'] as Map<String, dynamic>?) ?? {};
    final statistics = (json['statistics'] as Map<String, dynamic>?) ?? {};
    final contentDetails =
        (json['contentDetails'] as Map<String, dynamic>?) ?? {};
    final durationText = (contentDetails['duration'] as String?) ?? 'PT0S';
    final viewCount = int.tryParse('${statistics['viewCount'] ?? 0}') ?? 0;
    final likeCount = int.tryParse('${statistics['likeCount'] ?? 0}') ?? 0;
    final publishedAt = (snippet['publishedAt'] as String?) ?? '';
    return Video(
      id: id,
      title: (snippet['title'] as String?) ?? 'Tanpa judul',
      channelName: (snippet['channelTitle'] as String?) ?? 'Channel',
      category: 'Semua',
      duration: parseIso8601Duration(durationText),
      viewsLabel: viewCount == 0
          ? 'Belum ada data tayang'
          : '$viewCount x ditonton',
      uploadedAgo: publishedAt.isEmpty ? '' : publishedAt,
      description: (snippet['description'] as String?) ?? '',
      gradientStart: const Color(0xFF1B3049),
      gradientEnd: const Color(0xFF0A1828),
      viewCount: viewCount,
      likeCount: likeCount,
    );
  }
}

class ShortItem {
  const ShortItem({
    required this.id,
    required this.title,
    required this.channelName,
    required this.category,
    required this.likes,
    required this.commentsCount,
    required this.gradientStart,
    required this.gradientEnd,
    this.thumbnailUrl,
  });

  final String id;
  final String title;
  final String channelName;
  final String category;
  final int likes;
  final int commentsCount;
  final Color gradientStart;
  final Color gradientEnd;
  final String? thumbnailUrl;

  bool get hasThumbnail => thumbnailUrl != null && thumbnailUrl!.isNotEmpty;
}

class Comment {
  const Comment({
    required this.id,
    required this.author,
    required this.text,
    required this.likes,
    required this.timeAgo,
  });

  final String id;
  final String author;
  final String text;
  final int likes;
  final String timeAgo;
}

Duration parseIso8601Duration(String input) {
  final text = input.trim();
  if (text.isEmpty) {
    return Duration.zero;
  }
  final pattern = RegExp(
    r'^P(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:(\d+(?:\.\d+)?)S)?)?$',
  );
  final match = pattern.firstMatch(text);
  if (match == null) {
    return Duration.zero;
  }
  final days = int.tryParse(match.group(1) ?? '') ?? 0;
  final hours = int.tryParse(match.group(2) ?? '') ?? 0;
  final minutes = int.tryParse(match.group(3) ?? '') ?? 0;
  final secondsText = match.group(4) ?? '';
  final seconds = double.tryParse(secondsText) ?? 0;
  return Duration(
    days: days,
    hours: hours,
    minutes: minutes,
    seconds: seconds.truncate(),
    milliseconds: ((seconds - seconds.truncate()) * 1000).round(),
  );
}

String formatDuration(Duration duration) {
  final totalSeconds = duration.inSeconds;
  final hours = totalSeconds ~/ 3600;
  final minutes = (totalSeconds % 3600) ~/ 60;
  final seconds = totalSeconds % 60;
  final minuteText = minutes.toString().padLeft(2, '0');
  final secondText = seconds.toString().padLeft(2, '0');
  if (hours > 0) {
    return '$hours:$minuteText:$secondText';
  }
  return '$minutes:$secondText';
}

List<Video> filterVideosByCategory(List<Video> videos, String category) {
  if (category == 'Semua') {
    return List<Video>.of(videos);
  }
  if (category == 'Baru diupload') {
    return videos.where((video) => video.isNew).toList();
  }
  if (category == 'Live') {
    return videos.where((video) => video.isLive).toList();
  }
  return videos.where((video) => video.category == category).toList();
}

List<Video> filterVideosByQuery(List<Video> videos, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) {
    return List<Video>.of(videos);
  }
  return videos
      .where(
        (video) =>
            video.title.toLowerCase().contains(needle) ||
            video.channelName.toLowerCase().contains(needle),
      )
      .toList();
}

List<ShortItem> filterShortsByQuery(List<ShortItem> shorts, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) {
    return List<ShortItem>.of(shorts);
  }
  return shorts
      .where(
        (short) =>
            short.title.toLowerCase().contains(needle) ||
            short.channelName.toLowerCase().contains(needle),
      )
      .toList();
}
