import 'package:flutter/material.dart';

import '../app_version.dart';
import '../data/sample_data.dart';
import '../data/youtube_api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'video_detail_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _notificationsEnabled = true;

  @override
  Widget build(BuildContext context) {
    final history = sampleVideos.take(3).toList();
    return Scaffold(
      appBar: AppBar(title: const ViseTubeWordmark(fontSize: 17)),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const ChannelAvatar(
                  name: 'Kamu',
                  color: Color(0xFF2E5A8A),
                  radius: 32,
                ),
                const SizedBox(width: 16),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Kamu',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '@kamu . Belum login',
                        style: TextStyle(color: ViseTubeTheme.textSecondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: const [
                _Stat(label: 'Video', value: '12'),
                _Stat(label: 'Subscriber', value: '1.240'),
                _Stat(label: 'Tayangan', value: '48.300'),
              ],
            ),
            const SizedBox(height: 20),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Notifikasi'),
              subtitle: const Text(
                'Terima kabar video baru dari channel yang diikuti.',
              ),
              value: _notificationsEnabled,
              onChanged: (value) {
                setState(() {
                  _notificationsEnabled = value;
                });
              },
            ),
            const Divider(color: ViseTubeTheme.surfaceLight),
            const Text(
              'Riwayat Tontonan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            for (final video in history)
              InkWell(
                onTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (context) => VideoDetailScreen(video: video),
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 120,
                        child: GradientThumbnail(
                          start: video.gradientStart,
                          end: video.gradientEnd,
                          aspectRatio: 16 / 9,
                          durationLabel: video.formattedDuration,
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
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              video.channelName,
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
            const SizedBox(height: 20),
            const Text(
              'Tentang ViseTube',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'ViseTube $kAppVersion adalah aplikasi video original tanpa login dan tanpa iklan. '
              'Mode saat ini: ${ApiClient.modeLabel}. '
              'Semua judul, channel, dan komentar di layar ini adalah data contoh karangan, bukan konten YouTube asli. '
              'Video Live diambil tanpa akun lewat Innertube, dengan cara yang dijelaskan di README proyek. '
              'Bila Live gagal, Beranda menampilkan alasannya dan tombol Coba lagi.',
              style: const TextStyle(color: ViseTubeTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        Text(label, style: const TextStyle(color: ViseTubeTheme.textSecondary)),
      ],
    );
  }
}
