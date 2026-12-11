import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/app.dart';
import 'package:nicovid/core/app_strings.dart';
import 'package:nicovid/services/download_service.dart';
import 'package:nicovid/services/niconico_service.dart';
import 'package:nicovid/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    AppStrings.language = AppLanguage.english;
  });

  testWidgets('splash screen leads to the home screen', (tester) async {
    SharedPreferences.setMockInitialValues({
      'app_language': 'en',
      'language_chosen': true,
    });
    final preferences = await PreferencesService.load();

    await tester.pumpWidget(
      NicoVidApp(
        preferences: preferences,
        niconicoService: NiconicoService(),
        downloadService: DownloadService(),
      ),
    );

    expect(find.text('NicoVid'), findsOneWidget);
    expect(find.text('FROM'), findsNothing);

    await tester.pump(const Duration(milliseconds: 2750));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();

    expect(find.text('Nico'), findsOneWidget);
    expect(find.text('Vid'), findsOneWidget);
    expect(find.text('Paste'), findsOneWidget);
    expect(find.text(AppStrings.findVideo), findsOneWidget);
  });

  testWidgets('bottom navigation switches tabs', (tester) async {
    SharedPreferences.setMockInitialValues({
      'app_language': 'en',
      'language_chosen': true,
    });
    final preferences = await PreferencesService.load();

    await tester.pumpWidget(
      NicoVidApp(
        preferences: preferences,
        niconicoService: NiconicoService(),
        downloadService: DownloadService(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 2750));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Transcripts').first);
    await tester.pumpAndSettle();
    expect(find.text('Every word, saved.'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Account'), findsNothing); // sanity: no old layout
    expect(find.text(AppStrings.platformNiconico), findsOneWidget);

    await tester.tap(find.text('Home').first);
    await tester.pumpAndSettle();
    expect(find.text('Keep what you love.'), findsOneWidget);
  });

  testWidgets('first launch asks for the app language', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await PreferencesService.load();

    await tester.pumpWidget(
      NicoVidApp(
        preferences: preferences,
        niconicoService: NiconicoService(),
        downloadService: DownloadService(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Choose your language'), findsOneWidget);
    expect(find.text('言語を選択してください'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('日本語'), findsOneWidget);
    expect(preferences.hasChosenLanguage, isFalse);
  });

  testWidgets('choosing Japanese switches every screen to Japanese', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final preferences = await PreferencesService.load();

    await tester.pumpWidget(
      NicoVidApp(
        preferences: preferences,
        niconicoService: NiconicoService(),
        downloadService: DownloadService(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('日本語'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('続ける'));
    await tester.pumpAndSettle();

    expect(preferences.hasChosenLanguage, isTrue);
    expect(preferences.appLanguage, AppLanguage.japanese);
    expect(AppStrings.language, AppLanguage.japanese);

    // The whole home screen is Japanese now.
    expect(find.text('好きなものを、手元に。'), findsOneWidget);
    expect(find.text(AppStrings.findVideo), findsOneWidget);
    expect(find.text('ホーム'), findsOneWidget);
    expect(find.text('Paste'), findsNothing);

    // …and so is every other tab.
    await tester.tap(find.text('設定'));
    await tester.pumpAndSettle();
    expect(find.text('アプリの言語'), findsOneWidget);
    expect(find.text('ダウンロードの既定値'), findsOneWidget);

    await tester.tap(find.text('文字起こし').last);
    await tester.pumpAndSettle();
    expect(find.text('すべての言葉を、保存。'), findsOneWidget);
  });

  testWidgets('the language choice survives a restart', (tester) async {
    SharedPreferences.setMockInitialValues({
      'app_language': 'ja',
      'language_chosen': true,
    });
    final preferences = await PreferencesService.load();

    await tester.pumpWidget(
      NicoVidApp(
        preferences: preferences,
        niconicoService: NiconicoService(),
        downloadService: DownloadService(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 2750));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();

    // No language picker on a later launch — the app opens in Japanese.
    expect(find.text('Choose your language'), findsNothing);
    expect(find.text('言語を選択してください'), findsNothing);
    expect(find.text('好きなものを、手元に。'), findsOneWidget);
  });
}
