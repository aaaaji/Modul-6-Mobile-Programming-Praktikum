import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:teman_memasak/screens/timer_screen.dart';

void main() {
  testWidgets('Halaman timer menampilkan informasi dan pilihan durasi', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TimerScreen(recipes: []))),
    );

    expect(find.text('Timer Memasak'), findsOneWidget);
    expect(find.text('Info & tips timer'), findsOneWidget);
    expect(find.text('05:00'), findsOneWidget);

    await tester.ensureVisible(find.text('1 menit'));
    await tester.tap(find.text('1 menit'));
    await tester.pump();
    expect(find.text('01:00'), findsOneWidget);
  });

  testWidgets('Timer bisa dimulai, dijeda, dilanjutkan, dan direset', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TimerScreen(recipes: []))),
    );

    final primary = find.byKey(const Key('timer-primary-button'));
    await tester.ensureVisible(primary);
    await tester.tap(primary);
    await tester.pump();
    expect(find.text('Jeda'), findsOneWidget);

    await tester.tap(primary);
    await tester.pump();
    expect(find.text('Lanjutkan'), findsOneWidget);

    await tester.tap(primary);
    await tester.pump();
    expect(find.text('Jeda'), findsOneWidget);

    await tester.tap(find.byKey(const Key('timer-reset-button')));
    await tester.pump();
    expect(find.text('Mulai Timer'), findsOneWidget);
    expect(find.text('05:00'), findsOneWidget);
  });
  testWidgets('Timer menghitung waktu nyata, melewati latar belakang, dan selesai', (tester) async {
    var now = DateTime(2026, 11, 27, 10);
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: TimerScreen(
      recipes: const [], now: () => now,
    ))));
    await tester.tap(find.text('1 menit'));
    await tester.pump();
    final primary = find.byKey(const Key('timer-primary-button'));
    await tester.ensureVisible(primary);
    await tester.tap(primary);
    await tester.pump();
    now = now.add(const Duration(seconds: 7));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:53'), findsOneWidget);
    expect(find.text('Waktu terhitung: 00:07'), findsOneWidget);
    await tester.tap(primary);
    await tester.pump();
    now = now.add(const Duration(minutes: 2));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:53'), findsOneWidget);
    await tester.tap(primary);
    await tester.pump();
    now = now.add(const Duration(seconds: 54));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('00:00'), findsOneWidget);
    expect(find.text('Selesai!'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
