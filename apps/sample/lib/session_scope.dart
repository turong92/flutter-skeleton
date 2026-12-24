import 'package:flutter_riverpod/misc.dart' show ProviderOrFamily;
import 'package:skeleton_auth/skeleton_auth.dart';

import 'sign_in_me.dart';

/// What holds one person's data beyond the screens: dropped when the session
/// ends or begins and when one account is swapped for another.
final userScopedProviders = <String, ProviderOrFamily>{
  'signInMeProvider': signInMeProvider,
};

/// Watched once at the app root, and by each gate before it listens to the
/// session: the old answer has to be dropped before the gate reads.
final sessionResetProvider = sessionResetOf(userScopedProviders);
