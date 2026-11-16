import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/app.dart';
import 'package:nicovid/services/download_service.dart';
import 'package:nicovid/services/niconico_service.dart';
import 'package:nicovid/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('splash screen leads to the home screen', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await PreferencesService.load();

    await tester.pumpWidget(
      NicoVidApp(
        preferences: preferences,
        niconicoService: NiconicoService(),
        downloadService: DownloadService(),
      ),
    );

    expect(find.text('NicoVid'), findsOneWidget);
    expect(find.text('FROM'), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    expect(find.text('Nico'), findsOneWidget);
    expect(find.text('Vid'), findsOneWidget);
    expect(find.text('Paste'), findsOneWidget);
    expect(find.text('Find video'), findsOneWidget);
  });

  testWidgets('bottom navigation switches tabs', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await PreferencesService.load();

    await tester.pumpWidget(
      NicoVidApp(
        preferences: preferences,
        niconicoService: NiconicoService(),
        downloadService: DownloadService(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 2400));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 600));

    await tester.tap(find.text('Transcripts').first);
    await tester.pumpAndSettle();
    expect(find.text('Every word, saved.'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Account'), findsNothing); // sanity: no old layout
    expect(find.text('Niconico'), findsOneWidget);

    await tester.tap(find.text('Home').first);
    await tester.pumpAndSettle();
    expect(find.text('Keep what you love.'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.bookmark_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Your watchlist is empty'), findsOneWidget);
  });
}
