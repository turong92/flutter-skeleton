import 'package:flutter/material.dart';

import 'tokens.dart';

/// A titled page with one form in the middle. What does not fit scrolls.
class FormPage extends StatefulWidget {
  const FormPage({
    super.key,
    required this.title,
    required this.children,
    this.bottom,
  });

  final String title;
  final List<Widget> children;

  /// Stays in view under the form, above the keyboard: the button that sends a
  /// long form.
  final Widget? bottom;

  /// Below this height [bottom] would leave no room for the fields (a phone on
  /// its side with the keyboard up), so it scrolls with them.
  static const double _roomForBottom = 160;

  @override
  State<FormPage> createState() => _FormPageState();
}

class _FormPageState extends State<FormPage> {
  /// Keeps the state of [FormPage.bottom] when it changes its place.
  final _bottomKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final bottom = widget.bottom == null
        ? null
        : KeyedSubtree(key: _bottomKey, child: widget.bottom!);
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final pinned = box.maxHeight >= FormPage._roomForBottom;
            return Column(
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(SkeletonSpace.lg),
                      child: _Narrow(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            ...widget.children,
                            if (bottom != null && !pinned) ...[
                              const SizedBox(height: SkeletonSpace.md),
                              bottom,
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (bottom != null && pinned)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: SkeletonSpace.lg,
                      vertical: SkeletonSpace.sm,
                    ),
                    child: _Narrow(
                      child: SizedBox(width: double.infinity, child: bottom),
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Narrow extends StatelessWidget {
  const _Narrow({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 400),
    child: child,
  );
}
