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
    this.perAccount = false,
  });

  /// From a provider with `retry: (_, _) => null`: while Riverpod waits for its
  /// own next try the button would be busy, and the person could not try.
  final AsyncValue<T> value;

  /// The words when the server answered with an error.
  final String message;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  /// The provider outlives a sign-out: Riverpod keeps the value of the account
  /// before while it reads for the next one and when that fails, and which of
  /// the two it is cannot be told. So only a value without either is shown.
  final bool perAccount;

  @override
  Widget build(BuildContext context) {
    final error = value.error;
    final offline =
        error is ApiRequestError && error.code == ClientErrorCodes.networkError;
    final shown =
        value.hasValue &&
        !(perAccount && (value.isReloading || value.hasError));
    return LoadState(
      loading: value.isLoading,
      failed: value.hasError,
      message: offline ? context.l10n.offline : message,
      onRetry: onRetry,
      retryLabel: context.l10n.retry,
      loadingLabel: context.l10n.loading,
      child: shown ? builder(value.requireValue) : null,
    );
  }
}
