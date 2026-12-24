import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skeleton_auth/skeleton_auth.dart';
// #if ads
import 'package:skeleton_ads/skeleton_ads.dart';
// #endif
// #if i18n
import 'package:skeleton_i18n/skeleton_i18n.dart';
// #endif
// #if notifications
import 'package:skeleton_notifications/skeleton_notifications.dart';
// #endif
import 'package:skeleton_ui/skeleton_ui.dart';

import '../l10n/l10n.dart';
// #if ads
import '../config.dart';
// #endif
import 'async_view.dart';

/// `GET /auth/me`, read when the screen opens.
final _meProvider = FutureProvider.autoDispose<Principal>(
  (ref) => ref.watch(authApiProvider).me(),
  // a failure shows its retry button at once
  retry: (_, _) => null,
);

class MeScreen extends ConsumerWidget {
  const MeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(_meProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.myAccount),
        actions: [
          // #if i18n
          LanguageMenu(tooltip: context.l10n.language),
          // #endif
          IconButton.outlined(
            icon: const Icon(Icons.logout),
            tooltip: context.l10n.signOut,
            onPressed: () => ref.read(authSessionProvider.notifier).logout(),
          ),
        ],
      ),
      // #if ads
      bottomNavigationBar: SafeArea(
        child: AdBanner(
          unitId: AdUnitIds.banner(
            android: AppConfig.adsBannerAndroid,
            ios: AppConfig.adsBannerIos,
          ),
        ),
      ),
      // #endif
      body: AsyncView(
        value: me,
        message: context.l10n.accountLoadFailed,
        onRetry: () => ref.invalidate(_meProvider),
        builder: (principal) => ListView(
          children: [
            SettingsRow(
              label: context.l10n.accountSettings,
              onTap: () => context.go('/account'),
            ),
            // #if push
            // No `PushPrompt` band here: right after sign-in the person has done
            // nothing yet that notifications would serve. The switch of this
            // entry asks for the permission when the person chooses it; put a
            // `PushPrompt` (with its `open` flag) where your first valuable
            // action ends (the sample shows it on the board).
            SettingsRow(
              label: context.l10n.notificationSettingsTitle,
              onTap: () => context.push('/settings/notifications'),
            ),
            // #endif
            // #if notifications
            SettingsRow(
              label: context.l10n.notificationsTitle,
              icon: const UnreadBadge(
                child: Icon(Icons.notifications_outlined),
              ),
              onTap: () => context.push('/notifications'),
            ),
            // #endif
            // #if iap
            SettingsRow(
              label: context.l10n.storeTitle,
              onTap: () => context.push('/store'),
            ),
            // #endif
            // #if board
            SettingsRow(
              label: context.l10n.boardTitle,
              onTap: () => context.push('/board'),
            ),
            // #endif
            // #if board moderation
            SettingsRow(
              label: context.l10n.blockedUsersTitle,
              onTap: () => context.push('/settings/blocked'),
            ),
            // #endif
            // #if inquiry
            SettingsRow(
              label: context.l10n.contactTitle,
              onTap: () => context.push('/settings/contact'),
            ),
            // #endif
            SettingsRow(
              label: principal.email ?? principal.accountId,
              description: context.l10n.rolesLabel(principal.roles.join(', ')),
            ),
          ],
        ),
      ),
    );
  }
}
