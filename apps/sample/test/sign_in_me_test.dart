import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sample/email_gate.dart';
import 'package:sample/login_id_gate.dart';
import 'package:sample/nickname_gate.dart';
import 'package:sample/session_scope.dart';
import 'package:sample/sign_in_me.dart';
import 'package:skeleton_api_client/skeleton_api_client.dart';
import 'package:skeleton_api_client/testing.dart';
import 'package:skeleton_auth/skeleton_auth.dart';

/// Drives the session by hand.
class _Session extends AuthSession {
  @override
  AuthState build() => const SignedOut();

  void set(AuthState next) => state = next;
}

/// `GET /account/me` of an account that lacks everything the gates ask for,
/// unless [me] says otherwise.
class _Server {
  _Server();

  Map<String, Object?> me = {
    'hasPassword': true,
    'loginId': null,
    'email': null,
    'emailRequired': true,
    'displayName': null,
  };
  bool down = false;

  /// Holds the answers back while set.
  Completer<void>? wait;
  late final adapter = FakeAdapter((options) async {
    final answer = down
        ? FakeAdapter.json(500, {'code': 'X', 'title': 'x', 'status': 500})
        : FakeAdapter.json(200, {
            'value': {...me},
            'meta': {'timestamp': '2026-01-01T00:00:00Z'},
          });
    await wait?.future;
    return answer;
  });

  int get reads => adapter.requests
      .where((RequestOptions r) => r.path == '/account/me')
      .length;
}

void main() {
  late _Server server;
  late ProviderContainer container;
  late _Session session;

  setUp(() {
    server = _Server();
    container = ProviderContainer(
      overrides: [
        authSessionProvider.overrideWith(_Session.new),
        accountApiProvider.overrideWithValue(
          AccountApi(
            ApiClient(
              baseUrl: 'http://localhost:8080/api/v1',
              adapter: server.adapter,
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    // The gates first: they bring the reset with them, whatever starts first.
    container.listen(needsLoginIdProvider, (_, _) {});
    container.listen(emailGateProvider, (_, _) {});
    container.listen(needsNicknameProvider, (_, _) {});
    container.listen(sessionResetProvider, (_, _) {});
    session = container.read(authSessionProvider.notifier) as _Session;
  });

  Future<void> settle() =>
      Future<void>.delayed(const Duration(milliseconds: 20));

  Future<void> signIn(String id) async {
    session.set(SignedIn(Principal(accountId: id)));
    await settle();
    // A busy machine needs longer than one turn for the answer.
    for (var i = 0; i < 100 && server.wait == null; i++) {
      if (!container.read(signInMeProvider).isLoading) break;
      await settle();
    }
  }

  ({bool loginId, bool email, bool nickname}) gates() => (
    loginId: container.read(needsLoginIdProvider),
    email: container.read(emailGateProvider).blocking,
    nickname: container.read(needsNicknameProvider),
  );

  test('the three gates share one read per sign-in', () async {
    await signIn('a');
    expect(gates(), (loginId: true, email: true, nickname: true));
    expect(server.reads, 1);

    session.set(const SignedOut());
    await settle();
    await signIn('a');
    expect(gates(), (loginId: true, email: true, nickname: true));
    expect(server.reads, 2);
  });

  test('the next account never gets the answer of the last one', () async {
    await signIn('a');
    session.set(const SignedOut());
    await settle();
    server.me = {
      'hasPassword': true,
      'loginId': 'bob',
      'email': 'b@example.com',
      'displayName': 'Bob',
    };
    await signIn('b');
    expect(gates(), (loginId: false, email: false, nickname: false));
    expect((await container.read(signInMeProvider.future)).displayName, 'Bob');
  });

  test('an account swapped without a sign-out drops the answer too', () async {
    await signIn('a');
    server.me = {'hasPassword': true, 'displayName': 'Bob'};
    await signIn('b');
    expect((await container.read(signInMeProvider.future)).displayName, 'Bob');
  });

  test('what a gate saved is read again', () async {
    await signIn('a');
    final saves = <void Function()>[
      container.read(needsLoginIdProvider.notifier).done,
      container.read(emailGateProvider.notifier).registered,
      container.read(needsNicknameProvider.notifier).done,
    ];
    for (final (i, save) in saves.indexed) {
      server.me['displayName'] = 'name $i';
      save();
      final me = await container.read(signInMeProvider.future);
      expect(me.displayName, 'name $i');
    }
  });

  test(
    'a save during the read does not leave the other gates waiting',
    () async {
      server.wait = Completer();
      await signIn('a');
      // The server answers the first read with what it knew before the save.
      server.me['loginId'] = 'ann';
      container.read(needsLoginIdProvider.notifier).done();
      await settle();
      server.wait!.complete();
      await settle();
      expect(gates(), (loginId: false, email: true, nickname: true));
    },
  );

  test('a failed read lets the person in and is not repeated', () async {
    server.down = true;
    await signIn('a');
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(gates(), (loginId: false, email: false, nickname: false));
    expect(server.reads, 1);
  });
}
