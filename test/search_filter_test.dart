import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visetube/screens/search_screen.dart';

void main() {
  testWidgets('pencarian memfilter berdasarkan judul', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SearchScreen()),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Uji Coba Robot Pembersih Buatan Sendiri'),
      findsOneWidget,
    );

    await tester.enterText(find.byType(TextField), 'Robot');
    await tester.pumpAndSettle();

    expect(
      find.text('Uji Coba Robot Pembersih Buatan Sendiri'),
      findsOneWidget,
    );
    expect(
      find.text('Turnamen Mini: Strategi Awal untuk Pemain Baru'),
      findsNothing,
    );
  });

  testWidgets('chip Channel menyembunyikan daftar video', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: SearchScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Channel').first);
    await tester.pumpAndSettle();

    expect(
      find.text('Turnamen Mini: Strategi Awal untuk Pemain Baru'),
      findsNothing,
    );
    expect(find.text('Lab Game Nusantara'), findsWidgets);
  });
}
