import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/core/app_theme.dart';
import 'package:nicovid/screens/transcripts_screen.dart';
import 'package:nicovid/services/download_service.dart';
import 'package:nicovid/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  testWidgets('new transcript button opens a link dialog', (tester) async {
    final preferences = await PreferencesService.load();
    final service = DownloadService();

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Scaffold(
          backgroundColor: const Color(0xFFF4F6F3),
          body: TranscriptsScreen(
            preferences: preferences,
            downloadService: service,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No transcripts yet'), findsOneWidget);

    await tester.tap(find.text('New transcript'));
    await tester.pumpAndSettle();

    expect(find.text('New transcript'), findsWidgets);
    expect(_linkField(), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    expect(_linkField(), findsNothing);
  });
}

/// The link field inside the "New transcript" dialog.
Finder _linkField() => find.byWidgetPredicate(
      (widget) =>
          widget is TextField &&
          widget.decoration?.hintText?.contains('nicovideo') == true,
    );
