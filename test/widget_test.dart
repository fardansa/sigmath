import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sigmath/app.dart';

void main() {
  testWidgets('Alur contoh sampai hasil simulasi', (tester) async {
    await tester.pumpWidget(const SigmathApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Buat Video'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Gunakan Contoh'));
    await tester.tap(find.text('Gunakan Contoh'));
    await tester.pumpAndSettle();
    final example = find.text('y = x² - 4');
    await tester.ensureVisible(example);
    await tester.tap(example);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Periksa Soal'));
    await tester.pumpAndSettle();
    expect(find.text('Pastikan rumus benar'), findsOneWidget);

    await tester.tap(find.text('Konfirmasi Soal'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Tujuan belajar'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Substitusi nilai x'),
      200,
    );
    await tester.drag(find.byType(ListView), const Offset(0, -160));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Substitusi nilai x'));
    await tester.pumpAndSettle();
    expect(find.text('Narasi suara'), findsOneWidget);

    await tester.ensureVisible(find.text('Setujui dan Buat Video'));
    await tester.tap(find.text('Setujui dan Buat Video'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.text('Membuat Video'), findsOneWidget);
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(seconds: 3));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
    }
    expect(find.text('Simulasi selesai'), findsOneWidget);
    await tester.tap(find.text('Lihat Hasil'));
    await tester.pumpAndSettle();
    expect(find.text('Hasil simulasi'), findsOneWidget);
  });
}
