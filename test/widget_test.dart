import 'package:beat_royale/main.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('the Beat Royale home screen loads', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: BeatRoyaleApp()));
    await tester.pumpAndSettle();

    expect(find.text('BEAT ROYALE'), findsOneWidget);
    expect(find.text('ENTRAR A LA ARENA'), findsOneWidget);
  });
}
