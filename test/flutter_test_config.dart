import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the real brand fonts into the test binding so golden renders match
/// what users see (otherwise flutter_test substitutes the Ahem test font).
Future<void> testExecutable(Future<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> loadFamily(String family, List<String> assets) async {
    final loader = FontLoader(family);
    for (final asset in assets) {
      loader.addFont(rootBundle.load(asset));
    }
    await loader.load();
  }

  await loadFamily('PlusJakartaSans', const [
    'assets/fonts/plus_jakarta_sans_regular.ttf',
    'assets/fonts/plus_jakarta_sans_medium.ttf',
    'assets/fonts/plus_jakarta_sans_semibold.ttf',
    'assets/fonts/plus_jakarta_sans_bold.ttf',
    'assets/fonts/plus_jakarta_sans_extrabold.ttf',
  ]);

  // Japanese glyphs for the language picker golden (the brand fonts are
  // latin-only, so the CJK fallback has to be loaded into the same family).
  final cjkFont =
      File('/usr/share/fonts/truetype/droid/DroidSansFallbackFull.ttf');
  if (cjkFont.existsSync()) {
    final bytes = await cjkFont.readAsBytes();
    final cjkLoader = FontLoader('Droid Sans Fallback');
    cjkLoader.addFont(Future.value(bytes.buffer.asByteData()));
    await cjkLoader.load();
  }

  await loadFamily('Fraunces', const [
    'assets/fonts/fraunces_semibold.ttf',
    'assets/fonts/fraunces_bold.ttf',
  ]);

  final iconFont = File('test/fonts/MaterialIcons-Regular.otf');
  if (iconFont.existsSync()) {
    final bytes = await iconFont.readAsBytes();
    final iconLoader = FontLoader('MaterialIcons');
    iconLoader.addFont(Future.value(bytes.buffer.asByteData()));
    await iconLoader.load();
  }

  await testMain();
}
