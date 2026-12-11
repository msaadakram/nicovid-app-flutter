import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/models/media_platform.dart';
import 'package:nicovid/widgets/platform_logo.dart';

void main() {
  testWidgets('universal logo uses a globe icon instead of a missing asset', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: PlatformLogo(platform: MediaPlatforms.universal)),
      ),
    );
    await tester.pump();

    expect(find.byIcon(Icons.language_rounded), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('named platform logo renders without exception', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PlatformLogo(platform: MediaPlatforms.byId('tiktok')),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(tester.takeException(), isNull);
  });
}
