import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visetube/screens/home_screen.dart';

void main() {
  testWidgets('chip Game memfilter feed Beranda', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: HomeScreen(onOpenSearch: () {}),
      ),
    );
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
}
