import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_programming/pages/student/student_dashboard_page.dart';

void main() {
  testWidgets('beranda shows student card, shortcuts, and today schedule', (
    tester,
  ) async {
    await tester.pumpWidget(const MaterialApp(home: StudentDashboardPage()));

    expect(find.textContaining('Semester Ganjil 2025/2026'), findsOneWidget);
    expect(find.text('AHMAD FAUZAN'), findsOneWidget);
    expect(find.text('Akademik'), findsOneWidget);
    expect(find.text('Keuangan'), findsOneWidget);
    expect(find.text('Perpus'), findsOneWidget);
    expect(find.text('Jadwal Hari Ini'), findsOneWidget);
    expect(find.text('Belum ada jadwal'), findsOneWidget);

    await tester.tap(find.text('Akademik'));
    await tester.pumpAndSettle();
    expect(find.text('Segera hadir'), findsOneWidget);

    await tester.tap(find.text('Beranda'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Absen'));
    await tester.pumpAndSettle();
    expect(find.text('Scan Absen'), findsOneWidget);
  });
}
