import 'package:flutter/material.dart';

import 'button.dart';
import 'tokens.dart';

/// A centered spinner for a screen that is waiting.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) =>
      const Center(child: CircularProgressIndicator());
}

/// A place with nothing in it yet: what it is, what will be here, and at most
/// one thing to do about it.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.title,
    this.description,
    this.icon,
    this.action,
  });

  final String title;
  final String? description;

  /// Decoration; not read out.
  final Widget? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    return _CenteredColumn(
      children: [
        if (icon != null) ...[
          ExcludeSemantics(
            child: IconTheme.merge(
              data: IconThemeData(size: 40, color: muted),
              child: icon!,
            ),
          ),
          const SizedBox(height: SkeletonSpace.sm),
        ],
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium,
          ),
        ),
        if (description != null) ...[
          const SizedBox(height: SkeletonSpace.sm),
          Text(
            description!,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: muted),
          ),
        ],
        if (action != null) ...[
          const SizedBox(height: SkeletonSpace.md),
          action!,
        ],
      ],
    );
  }
}

/// A centered message with an optional retry button. The text is a parameter:
/// the package does not translate.
class ErrorView extends StatelessWidget {
  const ErrorView({
    super.key,
    required this.message,
    this.onRetry,
    this.retryLabel = 'Retry',
    this.retrying = false,
    this.loadingLabel = 'Loading',
  });

  /// The caller picks the words: offline is not the same as a server error.
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;

  /// The retry runs: its button is busy.
  final bool retrying;
  final String loadingLabel;

  @override
  Widget build(BuildContext context) {
    return _CenteredColumn(
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
        if (onRetry != null) ...[
          const SizedBox(height: SkeletonSpace.md),
          Button(
            label: retryLabel,
            loading: retrying,
            loadingLabel: loadingLabel,
            onPressed: onRetry,
          ),
        ],
      ],
    );
  }
}

/// Something that is read from a server, in each of its states. It takes plain
/// values, so any state library fits; with a Riverpod `AsyncValue`:
///
/// ```dart
/// LoadState(
///   loading: items.isLoading,
///   failed: items.hasError,
///   message: 'Cannot load the list.',
///   onRetry: () => ref.invalidate(itemsProvider),
///   child: items.hasValue ? ItemList(items.requireValue) : null,
/// )
/// ```
///
/// What was already read stays on the screen: a later error is a strip above
/// [child], never in place of it. So [child] must be null when the value is of
/// somebody else: after another account signs in, Riverpod still holds the old
/// value while it reads again and when that fails.
class LoadState extends StatelessWidget {
  const LoadState({
    super.key,
    required this.loading,
    required this.failed,
    required this.message,
    this.onRetry,
    this.retryLabel = 'Retry',
    this.loadingLabel = 'Loading',
    required this.child,
  });

  final bool loading;
  final bool failed;

  /// The words of a failure.
  final String message;
  final VoidCallback? onRetry;
  final String retryLabel;
  final String loadingLabel;

  /// What was read. Null = nothing yet.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final child = this.child;
    if (child == null) {
      if (!failed) return const LoadingView();
      return ErrorView(
        message: message,
        onRetry: onRetry,
        retryLabel: retryLabel,
        retrying: loading,
        loadingLabel: loadingLabel,
      );
    }
    // The same column with and without the strip, so the child keeps its state
    // (where a list was scrolled to). Loose, so it also fits in a scroll view.
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (failed) _strip(context),
        Flexible(
          child: MediaQuery.removePadding(
            context: context,
            removeTop: failed, // the strip has it
            child: child,
          ),
        ),
      ],
    );
  }

  Widget _strip(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.errorContainer,
      child: SafeArea(
        bottom: false,
        minimum: const EdgeInsets.symmetric(horizontal: SkeletonSpace.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: SkeletonSpace.sm),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    message,
                    style: TextStyle(color: scheme.onErrorContainer),
                  ),
                ),
              ),
              if (onRetry != null) ...[
                const SizedBox(width: SkeletonSpace.sm),
                Button(
                  label: retryLabel,
                  variant: ButtonVariant.secondary,
                  size: ButtonSize.sm,
                  loading: loading,
                  loadingLabel: loadingLabel,
                  onPressed: onRetry,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// In the middle of its place, scrolling when the place is too low for it.
class _CenteredColumn extends StatelessWidget {
  const _CenteredColumn({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      primary: false,
      padding: const EdgeInsets.all(SkeletonSpace.lg),
      child: Column(mainAxisSize: MainAxisSize.min, children: children),
    ),
  );
}
