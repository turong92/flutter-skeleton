import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skeleton_ads/skeleton_ads.dart';
import 'package:skeleton_auth/skeleton_auth.dart';
import 'package:skeleton_i18n/skeleton_i18n.dart';
import 'package:skeleton_ui/skeleton_ui.dart';

import '../config.dart';
import '../l10n/l10n.dart';

/// Who is signed in, the way to the notification settings, social sign-in
/// links, the account page (deletion) and sign-out. Sign-out is the only path
/// that runs the sign-out hooks, so this device's push registration is removed
/// first.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(authSessionProvider);
    final fallback = session is SignedIn
        ? (session.principal.email ?? session.principal.accountId)
        : '';
    // name#tag when the server gave a tag; the address until /account/me is in.
    final who = ref.watch(accountMeProvider).value?.displayLabel ?? fallback;
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.settingsTitle),
        actions: [LanguageMenu(tooltip: context.l10n.language)],
      ),
      body: ListView(
        children: [
          SettingsGroup(
            children: [
              SettingsRow(label: who, description: context.l10n.signedIn),
              SettingsRow(
                label: context.l10n.notificationSettingsTitle,
                onTap: () => context.go('/settings/notifications'),
              ),
              SettingsRow(
                label: context.l10n.socialSignIn,
                onTap: () => context.go('/social'),
              ),
              SettingsRow(
                label: context.l10n.accountSettings,
                onTap: () => context.go('/account'),
              ),
              SettingsRow(
                label: context.l10n.blockedUsersTitle,
                onTap: () => context.go('/settings/blocked'),
              ),
              SettingsRow(
                label: context.l10n.contactTitle,
                onTap: () => context.go('/settings/contact'),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.all(SkeletonSpace.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: SkeletonSpace.sm,
              children: [
                // A rewarded ad is the person's choice: the button is on only
                // when one is loaded. The account id goes along for server-side
                // verification.
                _RewardButton(
                  ssvUserId: session is SignedIn
                      ? session.principal.accountId
                      : null,
                ),
                // Draws nothing where Google's consent policy asks for no entry.
                AdsPrivacyOptionsButton(
                  labels: context.byLocale(
                    const AdsLabels.ko(),
                    const AdsLabels(),
                  ),
                ),
                Button(
                  label: context.l10n.signOut,
                  onPressed: () =>
                      ref.read(authSessionProvider.notifier).logout(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardButton extends ConsumerWidget {
  const _RewardButton({required this.ssvUserId});

  final String? ssvUserId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final key = (
      unitId: AdUnitIds.rewarded(
        android: AppConfig.adsRewardedAndroid,
        ios: AppConfig.adsRewardedIos,
      ),
      ssvUserId: ssvUserId,
    );
    final ready = ref.watch(rewardedAdProvider(key)) == RewardedStatus.ready;
    return Button(
      variant: ButtonVariant.ghost,
      icon: const Icon(Icons.play_circle_outline, size: 18),
      label: context.l10n.watchAdForReward,
      onPressed: !ready
          ? null
          : () async {
              final reward = await ref
                  .read(rewardedAdProvider(key).notifier)
                  .show();
              if (reward == null || !context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    context.l10n.rewardEarned(
                      reward.amount.toString(),
                      reward.type,
                    ),
                  ),
                ),
              );
            },
    );
  }
}
