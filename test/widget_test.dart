import 'package:beat_royale/presentation/screens/boot/boot_screen.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('boot loads required assets before routing to the lobby', (
    tester,
  ) async {
    final router = GoRouter(
      initialLocation: '/boot',
      routes: [
        GoRoute(path: '/boot', builder: (context, state) => const BootScreen()),
        GoRoute(
          path: '/',
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('LOBBY READY'))),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pump();
    expect(find.text('BEAT FIRE'), findsOneWidget);
    await tester.pumpAndSettle(const Duration(seconds: 10));
    expect(find.text('LOBBY READY'), findsOneWidget);
  });
}
