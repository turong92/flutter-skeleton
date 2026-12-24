import 'package:flutter/material.dart';

import 'button.dart';

/// The color of the confirm button: [danger] for what cannot be undone.
enum ConfirmTone { danger, primary }

/// Asks before doing something. True = confirmed; cancelled or dismissed =
/// false.
///
/// With [onConfirm] the dialog stays up while the work runs: both buttons are
/// off and it cannot be dismissed, so the work runs once. An error of the work
/// closes the dialog and is thrown to the caller, who tells the person.
Future<bool> showConfirmDialog(
  BuildContext context, {
  required String title,
  String? description,
  String confirmLabel = 'Confirm',
  String cancelLabel = 'Cancel',
  String loadingLabel = 'Loading',
  ConfirmTone tone = ConfirmTone.danger,
  Future<void> Function()? onConfirm,
}) async {
  final answer = await showDialog<_Answer>(
    context: context,
    builder: (context) => _ConfirmDialog(
      title: title,
      description: description,
      confirmLabel: confirmLabel,
      cancelLabel: cancelLabel,
      loadingLabel: loadingLabel,
      tone: tone,
      onConfirm: onConfirm,
    ),
  );
  if (answer?.failure case final failure?) {
    Error.throwWithStackTrace(failure.error, failure.stackTrace);
  }
  return answer?.confirmed ?? false;
}

typedef _Answer = ({
  bool confirmed,
  ({Object error, StackTrace stackTrace})? failure,
});

class _ConfirmDialog extends StatefulWidget {
  const _ConfirmDialog({
    required this.title,
    required this.description,
    required this.confirmLabel,
    required this.cancelLabel,
    required this.loadingLabel,
    required this.tone,
    required this.onConfirm,
  });

  final String title;
  final String? description;
  final String confirmLabel;
  final String cancelLabel;
  final String loadingLabel;
  final ConfirmTone tone;
  final Future<void> Function()? onConfirm;

  @override
  State<_ConfirmDialog> createState() => _ConfirmDialogState();
}

class _ConfirmDialogState extends State<_ConfirmDialog> {
  bool _busy = false;

  /// Set at the first press: a second one before the next frame would run the
  /// work again, or pop the page under the dialog.
  bool _pressed = false;

  void _cancel() {
    if (_pressed) return;
    _pressed = true;
    Navigator.pop<_Answer>(context, (confirmed: false, failure: null));
  }

  Future<void> _confirm() async {
    if (_pressed) return;
    _pressed = true;
    _Answer answer = (confirmed: true, failure: null);
    if (widget.onConfirm case final work?) {
      setState(() => _busy = true);
      try {
        await work();
      } catch (error, stackTrace) {
        answer = (
          confirmed: false,
          failure: (error: error, stackTrace: stackTrace),
        );
      }
    }
    if (mounted) Navigator.pop<_Answer>(context, answer);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_busy,
      child: AlertDialog(
        scrollable: true,
        title: Text(widget.title),
        content: widget.description == null ? null : Text(widget.description!),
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
