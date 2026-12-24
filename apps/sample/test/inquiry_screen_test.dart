import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sample/screens/inquiry_screen.dart';
import 'package:skeleton_auth/skeleton_auth.dart';
import 'package:skeleton_inquiry/skeleton_inquiry.dart';

class _Session extends AuthSession {
  @override
  AuthState build() => const SignedOut();

  void set(AuthState next) => state = next;
}

void main() {
  testWidgets('the next account does not find what the one before wrote', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authSessionProvider.overrideWith(_Session.new)],
        child: const MaterialApp(home: InquiryScreen()),
      ),
    );
    final session = ProviderScope.containerOf(
      tester.element(find.byType(InquiryScreen)),
    ).read(authSessionProvider.notifier) as _Session;
    await tester.enterText(find.byKey(ContactForm.bodyKey), 'My secret');
    await tester.enterText(find.byKey(ContactForm.emailKey), 'a@example.com');

    // Signing in half way keeps the words.
    session.set(const SignedIn(Principal(accountId: 'a')));
    await tester.pumpAndSettle();
    expect(find.text('My secret'), findsOneWidget);

    session.set(const SignedOut());
    await tester.pumpAndSettle();
    expect(find.text('My secret'), findsNothing);
    expect(find.text('a@example.com'), findsNothing);
  });
}
