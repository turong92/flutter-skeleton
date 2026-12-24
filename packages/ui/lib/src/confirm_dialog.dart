import 'dart:async';

import 'package:flutter/material.dart';

import 'button.dart';
import 'design_tokens.dart';

/// The color of the confirm button: [danger] for what cannot be undone.
enum ConfirmTone { danger, primary }

/// Asks before doing something. True = confirmed; cancelled or dismissed =
/// false.
///
/// With [onConfirm] the dialog stays up while the work runs: both buttons are
/// off and it cannot be dismissed, so the work runs once. An error of the work
/// closes the dialog and is thrown to the caller, who tells the person. The
/// answer is that of the work also when the app goes to another page meanwhile
/// (a sign-out that ends at the login page).
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? description,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  String loadingLabel = 'Loading',
  ConfirmTone tone = ConfirmTone.danger,
  Future<void> Function()? onConfirm,
}) {
  final answer = _Answer();
  final closed = showDialog<void>(
    context: context,
    builder: (context) => _ConfirmDialog(
      title: title,
      description: description,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      loadingLabel: loadingLabel,
      tone: tone,
      onConfirm: onConfirm,
      answer: answer,
    ),
  );
  unawaited(
    closed.whenComplete(() {
      // Dismissed: no press counts any more. Work that runs still gives its
      // own answer.
      if (answer.pressed) return;
      answer.pressed = true;
      answer.result.complete(false);
    }),
  );
  return answer.result.future;
}

class _Answer {
  final result = Completer<bool>();

  /// Set at the first press: a second one before the next frame would run the
  /// work again, or answer twice.
  bool pressed = false;
}

class _ConfirmDialog extends StatefulWidget {
  const _ConfirmDialog({
    required this.title,
    required this.description,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.loadingLabel,
    required this.tone,
    required this.onConfirm,
    required this.answer,
  });

  final String title;
  final String? description;
  final String confirmLabel;
  final String cancelLabel;
  final String loadingLabel;
  final ConfirmTone tone;
  final Future<void> Function()? onConfirm;
  final _Answer answer;

  @override
  State<_ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends State<_ConfirmDialog> {
  bool _busy = false;

  /// Closes this dialog and nothing else: a page may have opened above it, or
  /// the app may have left it behind already.
  void _close() {
    if (!mounted) return;
    final route = ModalRoute.of(context);
    if (route == null || !route.isActive) return;
    if (route.isCurrent) {
      Navigator.pop(context);
    } else {
      Navigator.removeRoute(context, route);
    }
  }

  void _cancel() {
    if (widget.answer.pressed) return;
    widget.answer.pressed = true;
    widget.answer.result.complete(false);
    _close();
  }

  Future<void> _confirm() async {
    final answer = widget.answer;
    if (answer.pressed) return;
    answer.pressed = true;
    if (widget.onConfirm case final work?) {
      setState(() => _busy = true);
      try {
        await work();
      } catch (error, stackTrace) {
        answer.result.completeError(error, stackTrace);
        _close();
        return;
      }
    }
    answer.result.complete(true);
    _close();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(widget.title),
        content: widget.description == null ? null : Text(widget.description!),
        // Large text puts the buttons under each other.
        actionsOverflowButtonSpacing: SkeletonTokens.spaceSm,
        actions: [
          Button(
            label: widget.cancelLabel,
            variant: ButtonVariant.ghost,
            // The safe answer is the one a stray Enter gives.
            autofocus: true,
            onPressed: _busy ? null : _cancel,
          ),
          Button(
            label: widget.confirmLabel,
            variant: switch (widget.tone) {
              ConfirmTone.danger => ButtonVariant.danger,
              ConfirmTone.primary => ButtonVariant.primary,
            },
            loading: _busy,
            loadingLabel: widget.loadingLabel,
            onPressed: _confirm,
          ),
        ],
      ),
    );
  }
}
