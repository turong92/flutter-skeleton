import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeleton_api_client/skeleton_api_client.dart';
import 'package:skeleton_ui/skeleton_ui.dart';

import '../l10n/l10n.dart';

/// An [AsyncValue] in a [LoadState], with this app's words. What was already
/// read stays on the screen when a later read fails.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.value,
    required this.message,
    required this.onRetry,
    required this.builder,
  });

  final AsyncValue<T> value;

  /// The words when the server answered with an error.
  final String message;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    final error = value.error;
    return LoadState(
      loading: value.isLoading,
      failed: value.hasError,
      message: message,
      offline:
          error is ApiRequestError &&
          error.code == ClientErrorCodes.networkError,
      offlineMessage: context.l10n.offline,
      onRetry: onRetry,
      retryLabel: context.l10n.retry,
      loadingLabel: context.l10n.loading,
      child: value.hasValue ? builder(value.requireValue) : null,
    );
  }
}
