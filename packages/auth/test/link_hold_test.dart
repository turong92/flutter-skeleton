import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:skeleton_auth/skeleton_auth.dart';

const _principal = Principal(accountId: 'acc_user', roles: ['USER']);

void main() {
  late AuthState auth;
  late ValueNotifier<int> changed;
  late LinkHold link;

  setUp(() {
    auth = const AuthChecking();
    changed = ValueNotifier(0);
    link = LinkHold(
      isLink: (uri) => uri.path.startsWith('/posts/'),
      homePath: '/me',
      waitPaths: {'/splash', '/login'},
    );
  });

  Future<GoRouter> start(WidgetTester tester, String location) async {
    final router = GoRouter(
      initialLocation: location,
      refreshListenable: changed,
      redirect: link.wrap(
        (context, state) => authRedirectFor(auth, state.matchedLocation),
      ),
      onException: (context, state, router) {
        link.forget();
        router.go('/me');
      },
      routes: [
        for (final path in ['/splash', '/login', '/me', '/help', '/posts/:id'])
          GoRoute(
            path: path,
            builder: (context, state) => Text('at ${state.uri}'),
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    return router;
  }

  Future<void> become(WidgetTester tester, AuthState next) async {
    auth = next;
    changed.value++;
    await tester.pumpAndSettle();
  }

  testWidgets('a link waits for the splash and the login', (tester) async {
    await start(tester, 'https://app.example.com/posts/7?tab=2');
    expect(find.text('at /splash'), findsOneWidget);

    await become(tester, const SignedOut());
    expect(find.text('at /login'), findsOneWidget);

    await become(tester, const SignedIn(_principal));
    expect(find.text('at /posts/7?tab=2'), findsOneWidget);
  });

  testWidgets('the next person is not sent to the page the last one was on', (
    tester,
  ) async {
    auth = const SignedIn(_principal);
    final router = await start(tester, '/me');
    router.go('/posts/7');
    await tester.pumpAndSettle();

    await become(tester, const SignedOut());
    await become(tester, const SignedIn(_principal));
    expect(find.text('at /me'), findsOneWidget);

    // also with another page over it
    router.go('/posts/7');
    await tester.pumpAndSettle();
    router.push('/help').ignore();
    await tester.pumpAndSettle();
    await become(tester, const SignedOut());
    await become(tester, const SignedIn(_principal));
    expect(find.text('at /me'), findsOneWidget);

    // unless the link itself is opened again
    router.go('/posts/7');
    await tester.pumpAndSettle();
    await become(tester, const SignedOut());
    router.go('/posts/7');
    await tester.pumpAndSettle();
    expect(find.text('at /login'), findsOneWidget);
    await become(tester, const SignedIn(_principal));
    expect(find.text('at /posts/7'), findsOneWidget);
  });

  testWidgets('a link is used once', (tester) async {
    final router = await start(tester, '/posts/7');
    await become(tester, const SignedIn(_principal));
    expect(find.text('at /posts/7'), findsOneWidget);

    router.go('/me');
    await tester.pumpAndSettle();
    expect(find.text('at /me'), findsOneWidget);
  });

  testWidgets('a link with no page here ends at the home', (tester) async {
    await start(tester, '/posts/7/unknown');
    await become(tester, const SignedIn(_principal));
    expect(find.text('at /me'), findsOneWidget);
  });

  test('a link the app turns away to the home is not brought back', () {
    expect(link.resolve(Uri.parse('/posts/7'), '/me'), '/me');
    expect(link.resolve(Uri.parse('/me'), null), isNull);
    link.resolve(Uri.parse('/posts/7'), '/me?denied=1');
    expect(link.resolve(Uri.parse('/me?denied=1'), null), isNull);
  });

  test('going to another page forgets the link', () {
    expect(link.resolve(Uri.parse('/posts/7'), '/login'), '/login');
    expect(link.resolve(Uri.parse('/help'), null), isNull);
    expect(link.resolve(Uri.parse('/login'), '/me'), '/me');
  });
}
