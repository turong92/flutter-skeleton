import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:skeleton_auth/skeleton_auth.dart';
// #if app-control
import 'package:skeleton_app_control/skeleton_app_control.dart';
// #endif
// #if ads iap
import 'package:skeleton_ads/skeleton_ads.dart';
// #endif
// #if board
import 'package:skeleton_board/skeleton_board.dart';
// #endif
// #if iap
import 'package:skeleton_iap/skeleton_iap.dart';
// #endif
// #if inquiry
import 'package:skeleton_inquiry/skeleton_inquiry.dart';
// #endif
import 'package:skeleton_legal/skeleton_legal.dart';
// #if board moderation
import 'package:skeleton_moderation/skeleton_moderation.dart';
// #endif
// #if notifications
import 'package:skeleton_notifications/skeleton_notifications.dart';
// #endif
// #if push
import 'package:skeleton_push/advertising.dart';
import 'package:skeleton_push/skeleton_push.dart';
// #endif
// #if storage
import 'package:skeleton_storage/skeleton_storage.dart';
// #endif
// #if video
import 'package:skeleton_video/skeleton_video.dart';
// #endif

// #if ads iap
import 'ads_removal.dart';
import 'config.dart';
// #endif
// #if notifications|push
import 'router.dart';

// #endif

/// Where the packages meet. `auth` and `legal` do not know each other; the app
/// gives `legal` the one `ApiClient` that `auth` builds, so its calls carry the
/// token and a `403 LEGAL.RECONSENT_REQUIRED` reaches the interceptor.
final starterWiring = <Override>[
  legalApiProvider.overrideWith(
    (ref) => LegalApi(ref.watch(apiClientProvider)),
  ),
  // #if app-control
  appControlApiProvider.overrideWith((ref) {
    final client = ref.watch(apiClientProvider);
    // Any request that gets the 503 maintenance answer reads the config again
    // at once, so the maintenance screen does not wait for the next resume.
    installMaintenanceWatch(
      client,
      () => ref.read(appConfigProvider.notifier).refresh(),
    );
    return AppControlApi(client);
  }),
  // #endif
  // #if board
  // A server whose config says `authorRequired` also needs
  // `boardAuthorResolverProvider` (the id of the author profile to write as).
  boardApiProvider.overrideWith(
    (ref) => BoardApi(ref.watch(apiClientProvider)),
  ),
  // #endif
  // #if iap
  iapApiProvider.overrideWith((ref) => IapApi(ref.watch(apiClientProvider))),
  // true only once the stored session is checked
  iapSignedInProvider.overrideWith(
    (ref) => ref.watch(authSessionProvider) is SignedIn,
  ),
  // #endif
  // #if ads iap
  // Bought the ad removal: no banner, no interstitial.
  adsRemovedProvider.overrideWith(
    (ref) => adsRemovedFor(
      ref,
      itemType: AppConfig.adsRemovalItemType,
      itemRef: AppConfig.adsRemovalItemRef,
      planCode: AppConfig.adsRemovalPlanCode,
    ),
  ),
  // #endif
  // #if inquiry
  inquiryApiProvider.overrideWith(
    (ref) => InquiryApi(ref.watch(apiClientProvider)),
  ),
  // #endif
  // #if board moderation
  moderationApiProvider.overrideWith(
    (ref) => ModerationApi(ref.watch(apiClientProvider)),
  ),
  // The block list is keyed by this, so another account never sees the
  // previous one's.
  moderationAccountProvider.overrideWith((ref) {
    final session = ref.watch(authSessionProvider);
    return session is SignedIn ? session.principal.accountId : null;
  }),
  // #endif
  // #if push
  pushApiProvider.overrideWith((ref) => PushApi(ref.watch(apiClientProvider))),
  // true only once the stored session is checked: a tap that started the app
  // waits until then
  pushSignedInProvider.overrideWith(
    (ref) => ref.watch(authSessionProvider) is SignedIn,
  ),
  pushOpenLinkProvider.overrideWith(
    (ref) =>
        (link) => ref.read(routerProvider).go(link),
  ),
  advertisingApiProvider.overrideWith(
    (ref) => AdvertisingApi(ref.watch(apiClientProvider)),
  ),
  // #endif
  // #if notifications push
  // A tapped push without a link lands on the inbox.
  pushFallbackLinkProvider.overrideWithValue('/notifications'),
  // #endif
  // #if notifications
  notificationsApiProvider.overrideWith(
    (ref) => NotificationsApi(ref.watch(apiClientProvider)),
  ),
  // Everything of the inbox is keyed by this, so another account never sees
  // the previous one's rows.
  notificationsAccountProvider.overrideWith((ref) {
    final session = ref.watch(authSessionProvider);
    return session is SignedIn ? session.principal.accountId : null;
  }),
  notificationOpenProvider.overrideWith(
    (ref) => (item) {
      String? path = item.safeLink;
      // #endif
      // #if notifications board
      // The board's comment rows have no link, only the post id.
      final postId = int.tryParse('${item.payload['postId']}');
      if (path == null && postId != null) path = '/board/$postId';
      // #endif
      // #if notifications
      if (path != null) ref.read(routerProvider).go(path);
    },
  ),
  // #endif
  // #if storage
  storageApiProvider.overrideWith(
    (ref) => StorageApi(ref.watch(apiClientProvider)),
  ),
  // #endif
  // #if video
  videoApiProvider.overrideWith(
    (ref) => VideoApi(ref.watch(apiClientProvider)),
  ),
  // #endif
];
