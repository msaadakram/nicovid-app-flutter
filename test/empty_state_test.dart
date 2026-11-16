import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nicovid/widgets/empty_state.dart';

void main() {
  testWidgets('EmptyState renders icon, title and message', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: EmptyState(
            icon: Icons.download_rounded,
            title: 'No downloads yet',
            message: 'Videos you save will appear here.',
          ),
        ),
      ),
    );

    expect(find.text('No downloads yet'), findsOneWidget);
    expect(find.text('Videos you save will appear here.'), findsOneWidget);
    expect(find.byIcon(Icons.download_rounded), findsOneWidget);
  });

  testWidgets('EmptyState fires the action callback', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmptyState(
            icon: Icons.bookmark_rounded,
            title: 'Empty',
            message: 'Nothing here.',
            action: TextButton(
              onPressed: () => taps++,
              child: const Text('Browse'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Browse'));
    expect(taps, 1);
  });
}
