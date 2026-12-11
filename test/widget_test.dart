import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visetube/data/sample_data.dart';
import 'package:visetube/models.dart';
import 'package:visetube/screens/home_screen.dart';
import 'package:visetube/screens/profile_screen.dart';
import 'package:visetube/screens/video_detail_screen.dart';

void main() {
  testWidgets('chip Game memfilter feed Beranda', (tester) async {
    await tester.pumpWidget(MaterialApp(home: HomeScreen(onOpenSearch: () {})));
    await tester.pumpAndSettle();

    expect(
      find.text('Turnamen Mini: Strategi Awal untuk Pemain Baru'),
      findsOneWidget,
    );
    expect(
      find.text('Cerita Pagi: Belajar Fokus di Tengah Notifikasi'),
      findsOneWidget,
    );

    await tester.tap(find.text('Game'));
    await tester.pumpAndSettle();

    expect(
      find.text('Turnamen Mini: Strategi Awal untuk Pemain Baru'),
      findsOneWidget,
    );
    expect(
      find.text('Membuat Level Pertama di Game Platformer Sederhana'),
      findsOneWidget,
    );
    expect(
      find.text('Cerita Pagi: Belajar Fokus di Tengah Notifikasi'),
      findsNothing,
    );
    expect(
      find.text('Musik Santai untuk Belajar, 30 Menit Tanpa Lirik'),
      findsNothing,
    );
  });

  testWidgets('Up Next memakai daftar yang diteruskan, bukan selalu contoh', (
    tester,
  ) async {
    const liveNext = Video(
      id: 'livekhusus01',
      title: 'Video Live Khusus Untuk Up Next',
      channelName: 'Channel Live',
      category: 'Semua',
      duration: Duration(minutes: 5),
      viewsLabel: '1 rb x ditonton',
      uploadedAgo: '1 jam lalu',
      description: 'Deskripsi Live.',
      gradientStart: Color(0xFF1B3049),
      gradientEnd: Color(0xFF0A1828),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: VideoDetailScreen(
          video: sampleVideos.first,
          upNextVideos: const <Video>[liveNext],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Video Live Khusus Untuk Up Next'), findsOneWidget);
    expect(
      find.text('Turnamen Mini: Strategi Awal untuk Pemain Baru'),
      findsOneWidget,
    );
    // Judul contoh lain tidak boleh muncul sebagai Up Next.
    expect(find.text('Uji Coba Robot Pembersih Buatan Sendiri'), findsNothing);
  });

  testWidgets('layar Profil menampilkan versi aplikasi', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ProfileScreen()));
    await tester.pumpAndSettle();

    expect(find.textContaining('1.5.0+6'), findsWidgets);
  });
}
