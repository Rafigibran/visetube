import 'package:flutter/material.dart';

import '../data/sample_data.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'video_detail_screen.dart';

class SubscriptionsScreen extends StatefulWidget {
  const SubscriptionsScreen({super.key});

  @override
  State<SubscriptionsScreen> createState() => _SubscriptionsScreenState();
}

class _SubscriptionsScreenState extends State<SubscriptionsScreen> {
  final Set<String> _followed = <String>{
    for (final channel in sampleChannels) channel.id,
  };

  List<Video> get _videos {
    return sampleVideos
        .where(
          (video) => _followed.contains(
            sampleChannels
                .firstWhere(
                  (channel) => channel.name == video.channelName,
                  orElse: () => sampleChannels.first,
                )
                .id,
          ),
        )
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const ViseTubeWordmark(fontSize: 17),
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(
                'Channel yang Diikuti',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            SizedBox(
              height: 86,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: sampleChannels.length,
                itemBuilder: (context, index) {
                  final channel = sampleChannels[index];
                  final followed = _followed.contains(channel.id);
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          if (followed) {
                            _followed.remove(channel.id);
                          } else {
                            _followed.add(channel.id);
                          }
                        });
                      },
                      child: Column(
                        children: [
                          ChannelAvatar(
                            name: channel.name,
                            color: followed
                                ? channel.color
                                : ViseTubeTheme.chipBackground,
                            radius: 26,
                          ),
                          const SizedBox(height: 6),
                          SizedBox(
                            width: 64,
                            child: Text(
                              channel.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const Divider(color: ViseTubeTheme.surfaceLight),
            for (final video in _videos)
              InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => VideoDetailScreen(video: video),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      GradientThumbnail(
                        start: video.gradientStart,
                        end: video.gradientEnd,
                        aspectRatio: 16 / 9,
                        durationLabel: video.formattedDuration,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ChannelAvatar(
                            name: video.channelName,
                            color: channelForVideo(video).color,
                            radius: 18,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  video.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  '${video.channelName} . ${video.viewsLabel} . ${video.uploadedAgo}',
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
                    ],
                  ),
                ),
              ),
            if (_videos.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Belum ada video. Ketuk avatar channel di atas untuk mengikuti channel lagi.',
                ),
              ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}
