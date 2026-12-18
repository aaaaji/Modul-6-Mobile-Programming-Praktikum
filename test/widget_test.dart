import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:teman_memasak/app.dart';
import 'package:teman_memasak/models/recipe.dart';
import 'package:teman_memasak/screens/detail_screen.dart';
import 'package:teman_memasak/services/api_service.dart';

void main() {
  testWidgets('Login memvalidasi isian, memuat resep API, dan logout kembali ke login', (tester) async {
    final recipes = await rootBundle.loadString('assets/data/recipes.json');
    final api = ApiService(client: MockClient((request) async {
      if (request.url.path == '/api/login') {
        return http.Response('{"token":"abc","user":{"username":"chef"}}', 200);
      }
      if (request.url.path == '/api/recipes') {
        return http.Response(jsonEncode({'recipes': jsonDecode(recipes)}), 200);
      }
      return http.Response('{}', 200);
    }));
    await tester.pumpWidget(TemanMemasakApp(api: api));
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Isi username.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'chef');
    await tester.enterText(find.byType(TextFormField).at(1), 'masak123');
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.text('Halo, chef'), findsOneWidget);
    expect(find.byType(MainShell), findsOneWidget);
    await tester.tap(find.byTooltip('Keluar'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Keluar'));
    await tester.pumpAndSettle();
    expect(find.text('Masuk'), findsOneWidget);
    expect(find.byType(MainShell), findsNothing);
  });

  testWidgets('Detail resep mengarahkan Mulai Memasak ke aksi timer', (tester) async {
    // Uji hubungan tombol detail ke timer tanpa bergantung pada server.
    final raw = jsonDecode(await rootBundle.loadString('assets/data/recipes.json')) as List<dynamic>;
    var started = false;
    final favorites = ValueNotifier(<String>{});
    await tester.pumpWidget(MaterialApp(home: DetailScreen(
      recipe: Recipe.fromJson(raw.first as Map<String, dynamic>), favorites: favorites,
      onFavoriteToggle: (_) {}, onStartCooking: () => started = true,
    )));
    final start = find.text('Mulai Memasak');
    await tester.scrollUntilVisible(start, 400);
    await tester.tap(start);
    expect(started, isTrue);
    await tester.pumpWidget(const SizedBox());
    favorites.dispose();
  });
}
