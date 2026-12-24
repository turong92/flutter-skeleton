import 'package:flutter/material.dart';

import 'tokens.dart';

/// One line of a settings screen: a value, a way to another screen ([onTap])
/// or something that cannot be undone ([danger]). For on/off see [SwitchRow].
///
/// It is a `ListTile`: an app changes its look through `listTileTheme`.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.label,
    this.value,
    this.description,
    this.icon,
    this.onTap,
    this.danger = false,
  });

  final String label;

  /// At the end of the line, or under [label] where both do not fit.
  final String? value;
  final String? description;

  /// A plain `Icon` is not read out; a badge with a count is.
  final Widget? icon;

  /// Null = the row only shows its [value].
  final VoidCallback? onTap;

  /// In the error color and without the chevron of a row that opens something.
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return MergeSemantics(
      child: ListTile(
        leading: icon,
        title: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: SkeletonSpace.md,
          children: [
            Text(label),
            if (value != null)
              Text(value!, style: TextStyle(color: scheme.onSurfaceVariant)),
          ],
        ),
        subtitle: description == null ? null : Text(description!),
        trailing: onTap == null || danger
            ? null
            : const Icon(Icons.chevron_right),
        textColor: danger ? scheme.error : null,
        iconColor: danger ? scheme.error : null,
        onTap: onTap,
      ),
    );
  }
}

/// A setting that is on or off; the whole line changes it.
class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    this.description,
    required this.checked,
    required this.onChanged,
  });

  final String title;
  final String? description;
  final bool checked;

  /// Null = it cannot be changed now (saving, or not allowed).
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    title: Text(title),
    subtitle: description == null ? null : Text(description!),
    value: checked,
    onChanged: onChanged,
  );
}

/// Settings that belong together: a heading and lines between the rows.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, this.title, required this.children});

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              SkeletonSpace.md,
              SkeletonSpace.md,
              SkeletonSpace.md,
              SkeletonSpace.xs,
            ),
            child: Semantics(
              header: true,
              child: Text(
                title!,
                style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
        for (final (i, row) in children.indexed) ...[
          if (i > 0) const Divider(height: 1),
          row,
        ],
      ],
    );
  }
}
