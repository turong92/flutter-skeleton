import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeleton_auth/skeleton_auth.dart';

/// `GET /account/me` as the gates (login ID, email, nickname) read it at
/// sign-in: one call for all of them. Kept until the session changes
/// (`session_scope.dart`) or a gate saved something ([rereadSignInMe]). A
/// failed read is not repeated: the gates let the person in. The screens use
/// `accountMeProvider`, which reads again each time it is opened.
final signInMeProvider = FutureProvider<AccountMe>(
  (ref) => ref.watch(accountApiProvider).me(),
  retry: (_, _) => null,
);

/// A gate saved something: the next look at [signInMeProvider] is a new read.
void rereadSignInMe(Ref ref) {
  final reading =
      ref.exists(signInMeProvider) && ref.read(signInMeProvider).isLoading;
  ref.invalidate(signInMeProvider);
  // Another gate may still wait for the read that was dropped here, and an
  // invalidated provider does not run until it is looked at.
  if (reading) ref.read(signInMeProvider);
}
