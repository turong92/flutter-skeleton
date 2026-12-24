import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeleton_ui/skeleton_ui.dart';

import 'moderation_actions.dart';
import 'moderation_api.dart';
import 'moderation_labels.dart';
import 'moderation_providers.dart';

/// The people the signed-in account blocked, newest first, each with a way to
/// take it back. Shows nothing when signed out.
class BlockedUsersView extends ConsumerWidget {
  const BlockedUsersView({
    super.key,
    this.onUnblocked,
    this.labels = const ModerationLabels(),
  });

  /// A block was taken back: the app reads again what it left out. Called also
  /// when the person went to another page meanwhile.
  final VoidCallback? onUnblocked;
  final ModerationLabels labels;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(moderationAccountProvider);
    if (account == null) return const SizedBox.shrink();
    final provider = blockedUsersProvider(account);
    final value = ref.watch(provider);
    return LoadState(
      loading: value.isLoading,
      failed: value.hasError,
      message: labels.loadFailed,
      retryLabel: labels.retry,
      loadingLabel: labels.loading,
      onRetry: () => ref.invalidate(provider),
      child: switch (value.value) {
        final state? => _list(context, ref, account, state),
        null => null,
      },
    );
  }

  Widget _list(
    BuildContext context,
    WidgetRef ref,
    String account,
    BlockedUsersState state,
  ) {
    if (state.items.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            title: labels.empty,
            description: labels.emptyDescription,
          ),
        ),
      );
    }
    return ListView.builder(
      itemCount: state.items.length + (state.hasNext ? 1 : 0),
      itemBuilder: (context, index) {
        if (index < state.items.length) {
          final user = state.items[index];
          return _Row(
            key: ValueKey(user.id),
            user: user,
            labels: labels,
            onUnblock: () => _unblock(context, account, user),
          );
        }
        return Padding(
          padding: const EdgeInsets.all(SkeletonSpace.md),
          child: Column(
            spacing: SkeletonSpace.sm,
            children: [
              if (state.loadMoreFailed) ErrorView(message: labels.loadFailed),
              Button(
                label: labels.loadMore,
                variant: ButtonVariant.secondary,
                loading: state.loadingMore,
                loadingLabel: labels.loading,
                onPressed: ref
                    .read(blockedUsersProvider(account).notifier)
                    .loadMore,
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _unblock(
    BuildContext context,
    String account,
    BlockedUser user,
  ) async {
    final container = ProviderScope.containerOf(context, listen: false);
    final done = await askUntilDone(
      context,
      labels,
      title: labels.unblockTitle(labels.userName(user)),
      description: labels.unblockDescription,
      confirmLabel: labels.unblock,
      cancelLabel: labels.cancel,
      tone: ConfirmTone.primary,
      work: () => container.read(moderationApiProvider).unblock(user.id),
    );
    if (!done) return;
    final provider = blockedUsersProvider(account);
    if (container.exists(provider)) {
      container.read(provider.notifier).removed(user.id);
    }
    onUnblocked?.call();
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.user,
    required this.labels,
    required this.onUnblock,
  });

  final BlockedUser user;
  final ModerationLabels labels;
  final VoidCallback onUnblock;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = MaterialLocalizations.of(context)
        .formatShortDate(user.createdAt.toLocal());
    final name = labels.userName(user);
    final who = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(name, style: theme.textTheme.bodyLarge),
        Text(
          labels.blockedOn(date),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
    // Read out with the name: the button of every row says the same.
    final button = MergeSemantics(
      child: Semantics(
        label: name,
        child: Button(
          label: labels.unblock,
          variant: ButtonVariant.secondary,
          size: ButtonSize.sm,
          onPressed: onUnblock,
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: SkeletonSpace.md,
        vertical: SkeletonSpace.sm,
      ),
      // Beside a long name too; under it only where large text leaves no room.
      child: MediaQuery.textScalerOf(context).scale(1) > 1.5
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: SkeletonSpace.xs,
              children: [who, button],
            )
          : Row(
              spacing: SkeletonSpace.md,
              children: [
                Expanded(child: who),
                button,
              ],
            ),
    );
  }
}
