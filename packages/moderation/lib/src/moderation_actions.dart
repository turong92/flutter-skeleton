import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeleton_ui/skeleton_ui.dart';

import 'moderation_api.dart';
import 'moderation_labels.dart';
import 'moderation_providers.dart';
import 'report_sheet.dart';

enum _Action { report, block }

/// The "more" button on something another person wrote: report it, block its
/// author. The app leaves it out on what is the person's own.
class ModerationMenu extends ConsumerWidget {
  const ModerationMenu({
    super.key,
    required this.target,
    required this.onBlocked,
    required this.onSignIn,
    this.canBlock = true,
    this.labels = const ModerationLabels(),
  });

  final ModerationTarget target;

  /// The author was blocked: the app reads again what it shows of them. Called
  /// also when the person went to another page meanwhile, so hold on to what
  /// it needs instead of a `BuildContext`.
  final VoidCallback onBlocked;

  /// Chosen while signed out: the app goes to its sign-in.
  final VoidCallback onSignIn;

  /// False for a guest or somebody who left: there is no account to block.
  final bool canBlock;
  final ModerationLabels labels;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return PopupMenuButton<_Action>(
      tooltip: labels.menu,
      onSelected: (action) async {
        if (ref.read(moderationAccountProvider) == null) {
          onSignIn();
          return;
        }
        final blocked = await switch (action) {
          _Action.report => reportContent(
            context,
            target,
            labels: labels,
            canBlock: canBlock,
          ),
          _Action.block => blockAuthor(context, target, labels: labels),
        };
        if (blocked) onBlocked();
      },
      itemBuilder: (context) => [
        PopupMenuItem(value: _Action.report, child: Text(labels.report)),
        if (canBlock)
          PopupMenuItem(value: _Action.block, child: Text(labels.block)),
      ],
    );
  }
}

/// The report sheet, then the thanks with one offer to block the author too.
/// True when the author was blocked.
Future<bool> reportContent(
  BuildContext context,
  ModerationTarget target, {
  ModerationLabels labels = const ModerationLabels(),
  bool canBlock = true,
}) async {
  final sent = await showReportSheet(context, target, labels: labels);
  if (!sent || !context.mounted) return false;
  // Another screen came on top meanwhile: do not ask over it.
  if (!(ModalRoute.of(context)?.isCurrent ?? true)) return false;
  if (!canBlock) {
    _say(context, labels.reported);
    return false;
  }
  return _block(
    context,
    target,
    labels,
    title: labels.reported,
    description: labels.blockAfterReport,
    cancelLabel: labels.notNow,
    goneText: labels.errorGoneAfterReport,
  );
}

/// Asks, then blocks the author of [target]. True when they were blocked.
Future<bool> blockAuthor(
  BuildContext context,
  ModerationTarget target, {
  ModerationLabels labels = const ModerationLabels(),
}) => _block(
  context,
  target,
  labels,
  title: labels.blockTitle,
  description: labels.blockDescription,
  cancelLabel: labels.cancel,
);

Future<bool> _block(
  BuildContext context,
  ModerationTarget target,
  ModerationLabels labels, {
  required String title,
  required String description,
  required String cancelLabel,
  String? goneText,
}) async {
  final container = ProviderScope.containerOf(context, listen: false);
  final done = await askUntilDone(
    context,
    labels,
    title: title,
    description: description,
    confirmLabel: labels.blockConfirm,
    cancelLabel: cancelLabel,
    // Under the thanks for a report, a failure would read as one of the report.
    failedTitle: labels.blockTitle,
    goneText: goneText,
    work: () => container.read(moderationApiProvider).block(target),
  );
  if (!done) return false;
  container.invalidate(blockedUsersProvider);
  if (context.mounted) _say(context, labels.blocked);
  return true;
}

/// The confirm dialog around [work]. A failure that may pass brings it back
/// with the reason and a "try again", under [failedTitle] when there is one;
/// any other is told in a snack bar. [goneText] is said instead of the usual
/// words when the target is not there any more.
Future<bool> askUntilDone(
  BuildContext context,
  ModerationLabels labels, {
  required String title,
  required String description,
  required String confirmLabel,
  required String cancelLabel,
  required Future<void> Function() work,
  ConfirmTone tone = ConfirmTone.danger,
  String? failedTitle,
  String? goneText,
}) async {
  var heading = title;
  var text = description;
  var confirm = confirmLabel;
  while (true) {
    final ModerationProblem problem;
    try {
      return await showConfirmDialog(
        context,
        title: heading,
        description: text,
        confirmLabel: confirm,
        cancelLabel: cancelLabel,
        loadingLabel: labels.working,
        tone: tone,
        onConfirm: work,
      );
    } on Object catch (error) {
      problem = moderationProblem(error);
    }
    if (!context.mounted) return false;
    final reason = problem == ModerationProblem.gone && goneText != null
        ? goneText
        : labels.problemText(problem);
    if (!problem.retryable) {
      _say(context, reason);
      return false;
    }
    heading = failedTitle ?? title;
    text = reason;
    confirm = labels.retry;
  }
}

void _say(BuildContext context, String text) =>
    ScaffoldMessenger.maybeOf(context)
        ?.showSnackBar(SnackBar(content: Text(text)));
