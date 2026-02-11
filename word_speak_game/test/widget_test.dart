import 'package:flutter_test/flutter_test.dart';

import 'package:word_speak_game/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const WordSpeakGameApp());
    await tester.pumpAndSettle();

    expect(find.text('Word Speak Game'), findsOneWidget);
  });
}
