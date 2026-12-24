// #file inquiry
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeleton_auth/skeleton_auth.dart';
import 'package:skeleton_inquiry/skeleton_inquiry.dart';
import 'package:skeleton_ui/skeleton_ui.dart';

import '../l10n/l10n.dart';

/// `/settings/contact`: a message to the people who run the service.
class InquiryScreen extends ConsumerStatefulWidget {
  const InquiryScreen({super.key});

  @override
  ConsumerState<InquiryScreen> createState() => _InquiryScreenState();
}

class _InquiryScreenState extends ConsumerState<InquiryScreen> {
  /// Null until the message is stored; then whether it had an address.
  bool? _sentWithEmail;

  Key _form = UniqueKey();

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(authSessionProvider);
    // The next person must not find the words and the address of the one
    // before. Signing in keeps them: they are of the same person.
    ref.listen(authSessionProvider, (before, now) {
      if (before is! SignedIn) return;
      if (now is SignedIn &&
          now.principal.accountId == before.principal.accountId) {
        return;
      }
      setState(() {
        _sentWithEmail = null;
        _form = UniqueKey();
      });
    });
    final sentWithEmail = _sentWithEmail;
    return FormPage(
      title: context.l10n.contactTitle,
      children: [
        if (sentWithEmail != null)
          Semantics(
            liveRegion: true,
            child: EmptyState(
              title: context.l10n.contactSent,
              description: sentWithEmail
                  ? context.l10n.contactSentReply
                  : context.l10n.contactSentNoReply,
            ),
          )
        else
          // What the app must tell about the data it collects here goes in
          // `beforeSubmit`; the words are the app owner's.
          ContactForm(
            key: _form,
            labels: context.byLocale(
              const InquiryLabels.ko(),
              const InquiryLabels(),
            ),
            lang: context.byLocale('ko', 'en'),
            context: 'screen:settings',
            defaultEmail: session is SignedIn ? session.principal.email : null,
            signedIn: session is SignedIn,
            onSent: ({required hasEmail}) =>
                setState(() => _sentWithEmail = hasEmail),
          ),
      ],
    );
  }
}
