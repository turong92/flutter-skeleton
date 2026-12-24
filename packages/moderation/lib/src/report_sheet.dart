import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeleton_ui/skeleton_ui.dart';

import 'moderation_api.dart';
import 'moderation_labels.dart';
import 'moderation_providers.dart';

/// Opens the [ReportSheet]. True when the report is stored.
Future<bool> showReportSheet(
  BuildContext context,
  ModerationTarget target, {
  ModerationLabels labels = const ModerationLabels(),
}) async {
  final sent = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    useRootNavigator: true, // above a tab bar
    // A pull would close it while the report is on its way.
    enableDrag: false,
    builder: (_) => ReportSheet(target: target, labels: labels),
  );
  return sent ?? false;
}

/// A reason and a note of up to 500 characters. A report that did not go out
/// says why and stays in the sheet; it pops with `true` when it did.
class ReportSheet extends ConsumerStatefulWidget {
  const ReportSheet({
    super.key,
    required this.target,
    this.labels = const ModerationLabels(),
  });

  final ModerationTarget target;
  final ModerationLabels labels;

  static const noteKey = Key('report-note');
  static const submitKey = Key('report-submit');

  @override
  ConsumerState<ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<ReportSheet> {
  final _note = TextEditingController();
  ReportReason? _reason;
  var _reasonMissing = false;
  var _sending = false;
  ModerationProblem? _problem;

  bool get _noteTooLong => _note.text.trim().length > ModerationLimits.noteMax;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    // A second tap can come before the button is drawn as busy.
    if (_sending) return;
    final reason = _reason;
    if (reason == null || _noteTooLong) {
      setState(() => _reasonMissing = reason == null);
      return;
    }
    setState(() {
      _sending = true;
      _problem = null;
    });
    try {
      await ref
          .read(moderationApiProvider)
          .report(widget.target, reason: reason, note: _note.text);
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _problem = moderationProblem(error);
      });
      return;
    }
    if (mounted) _closeSent();
  }

  /// Closes the sheet, not a page that was opened over it meanwhile.
  void _closeSent() {
    final route = ModalRoute.of(context);
    if (route == null || !route.isActive) return;
    if (route.isCurrent) {
      Navigator.pop(context, true);
    } else {
      Navigator.removeRoute(context, route, true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final labels = widget.labels;
    final theme = Theme.of(context);
    final error = switch (_problem) {
      final problem? => labels.problemText(problem),
      null => _reasonMissing ? labels.reasonMissing : null,
    };
    return PopScope(
      canPop: !_sending,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(SkeletonSpace.lg)
            .add(MediaQuery.viewInsetsOf(context)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      labels.reportTitle,
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  tooltip: labels.close,
                  onPressed: _sending ? null : () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: SkeletonSpace.sm),
            Text(labels.reason, style: theme.textTheme.labelLarge),
            const SizedBox(height: SkeletonSpace.sm),
            Semantics(
              container: true,
              explicitChildNodes: true,
              label: labels.reason,
              child: Wrap(
                spacing: SkeletonSpace.sm,
                runSpacing: SkeletonSpace.sm,
                children: [
                  for (final reason in ReportReason.values)
                    ChoiceChip(
                      label: Text(labels.reasonText(reason)),
                      selected: reason == _reason,
                      onSelected: (_) {
                        if (_sending) return;
                        setState(() {
                          _reason = reason;
                          _reasonMissing = false;
                          _problem = null;
                        });
                      },
                    ),
                ],
              ),
            ),
            const SizedBox(height: SkeletonSpace.lg),
            TextField(
              key: ReportSheet.noteKey,
              controller: _note,
              readOnly: _sending,
              minLines: 3,
              maxLines: 6,
              keyboardType: TextInputType.multiline,
              textCapitalization: TextCapitalization.sentences,
              // The failure was about the report as it was.
              onChanged: (_) => setState(() => _problem = null),
              decoration: InputDecoration(
                labelText: labels.note,
                alignLabelWithHint: true,
                counterText: labels.noteCount(
                  _note.text.trim().length,
                  ModerationLimits.noteMax,
                ),
                errorText: _noteTooLong
                    ? labels.noteTooLong(ModerationLimits.noteMax)
                    : null,
                errorMaxLines: 3,
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: SkeletonSpace.md),
              Semantics(
                container: true,
                liveRegion: true,
                child: Text(
                  error,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ),
            ],
            const SizedBox(height: SkeletonSpace.lg),
            Button(
              key: ReportSheet.submitKey,
              label: labels.send,
              loading: _sending,
              loadingLabel: labels.working,
              onPressed: _send,
            ),
          ],
        ),
      ),
    );
  }
}
