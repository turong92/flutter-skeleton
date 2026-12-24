import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeleton_ui/skeleton_ui.dart';

import 'inquiry_api.dart';
import 'inquiry_labels.dart';

/// A check that a person is there, made by the app (this package has none).
/// The app rebuilds the form with a new value when the check gives a token.
class InquiryCaptcha {
  const InquiryCaptcha({
    required this.token,
    required this.reset,
    required this.widget,
  });

  /// Null until the person passed the check; the form does not send before.
  final String? token;

  /// Called after a message did not go out: a token works once.
  final VoidCallback reset;

  final Widget widget;
}

/// The fields and the button of a contact screen. Put it in a `FormPage`, or in
/// anything else that scrolls.
class ContactForm extends ConsumerStatefulWidget {
  const ContactForm({
    super.key,
    this.labels = const InquiryLabels(),
    this.lang,
    this.context,
    this.defaultEmail,
    this.signedIn = false,
    this.captcha,
    this.beforeSubmit,
    required this.onSent,
  });

  final InquiryLabels labels;

  /// The language of the person (`ko`, `en`, `ja`), for the reply.
  final String? lang;

  /// Where the person came from (`screen:settings`), up to 100 characters.
  final String? context;

  /// The address of the account. It may come late, and it stops filling the
  /// field in once the person has typed there.
  final String? defaultEmail;

  /// Chooses the hint under the address.
  final bool signedIn;

  final InquiryCaptcha? captcha;

  /// Right above the button: the place for what the app has to tell about the
  /// data it collects here.
  final Widget? beforeSubmit;

  /// The message is stored. Not called when the person left before the answer.
  final void Function({required bool hasEmail}) onSent;

  static const bodyKey = Key('inquiry-body');
  static const emailKey = Key('inquiry-email');
  static const submitKey = Key('inquiry-submit');

  @override
  ConsumerState<ContactForm> createState() => _ContactFormState();
}

class _ContactFormState extends ConsumerState<ContactForm> {
  final _body = TextEditingController();
  late final _email = TextEditingController(text: widget.defaultEmail);
  final _bodyFocus = FocusNode();
  final _emailFocus = FocusNode();
  var _kind = InquiryKind.question;
  var _emailTyped = false;
  var _sending = false;

  /// Nobody is told off while still typing the first time.
  var _attempted = false;
  InquiryProblem? _problem;

  @override
  void didUpdateWidget(ContactForm oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_emailTyped && widget.defaultEmail != oldWidget.defaultEmail) {
      _email.text = widget.defaultEmail ?? '';
    }
  }

  @override
  void dispose() {
    _body.dispose();
    _email.dispose();
    _bodyFocus.dispose();
    _emailFocus.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    // A second tap can come before the button is drawn as busy.
    if (_sending) return;
    final wrong = inquiryFieldProblems(body: _body.text, email: _email.text);
    final captcha = widget.captcha;
    final unchecked = captcha != null && captcha.token == null;
    if (wrong.body || wrong.email || unchecked) {
      setState(() {
        _attempted = true;
        _problem = null;
      });
      if (wrong.body) {
        _bodyFocus.requestFocus();
      } else if (wrong.email) {
        _emailFocus.requestFocus();
      }
      return;
    }

    final api = ref.read(inquiryApiProvider);
    final hasEmail = _email.text.trim().isNotEmpty;
    setState(() {
      _sending = true;
      _problem = null;
    });
    try {
      await api.send(
        kind: _kind,
        body: _body.text,
        lang: widget.lang,
        replyEmail: _email.text,
        context: widget.context,
        captchaToken: captcha?.token,
      );
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _problem = inquiryProblem(error);
      });
      widget.captcha?.reset();
      return;
    }
    if (!mounted) return;
    setState(() {
      _sending = false;
      _attempted = false;
      _body.clear();
    });
    widget.onSent(hasEmail: hasEmail);
  }

  @override
  Widget build(BuildContext context) {
    final labels = widget.labels;
    final theme = Theme.of(context);
    final wrong = inquiryFieldProblems(body: _body.text, email: _email.text);
    final captcha = widget.captcha;
    // Gone as soon as the check is passed, like the errors of the fields.
    final unchecked = _attempted && captcha != null && captcha.token == null;
    final problem = _problem ?? (unchecked ? InquiryProblem.captcha : null);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(labels.kind, style: theme.textTheme.labelLarge),
        const SizedBox(height: SkeletonSpace.sm),
        Semantics(
          container: true,
          explicitChildNodes: true,
          label: labels.kind,
          child: Wrap(
            spacing: SkeletonSpace.sm,
            runSpacing: SkeletonSpace.sm,
            children: [
              for (final kind in InquiryKind.values)
                ChoiceChip(
                  label: Text(_kindLabel(labels, kind)),
                  selected: kind == _kind,
                  onSelected: (_) {
                    if (!_sending) setState(() => _kind = kind);
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: SkeletonSpace.lg),
        TextField(
          key: ContactForm.bodyKey,
          controller: _body,
          focusNode: _bodyFocus,
          readOnly: _sending,
          minLines: 5,
          maxLines: 10,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: labels.body,
            alignLabelWithHint: true,
            helperText: labels.bodyHint,
            helperMaxLines: 5,
            counterText: labels.bodyCount(
              _body.text.trim().length,
              InquiryLimits.bodyMax,
            ),
            error: _attempted && wrong.body
                ? _FieldError(
                    labels.bodyTooShort(
                      InquiryLimits.bodyMin,
                      InquiryLimits.bodyMax,
                    ),
                  )
                : null,
          ),
        ),
        const SizedBox(height: SkeletonSpace.md),
        TextField(
          key: ContactForm.emailKey,
          controller: _email,
          focusNode: _emailFocus,
          readOnly: _sending,
          keyboardType: TextInputType.emailAddress,
          autofillHints: const [AutofillHints.email],
          autocorrect: false,
          onChanged: (_) => setState(() => _emailTyped = true),
          decoration: InputDecoration(
            labelText: labels.email,
            helperText: widget.signedIn
                ? labels.emailHintSignedIn
                : labels.emailHintSignedOut,
            helperMaxLines: 5,
            error: _attempted && wrong.email
                ? _FieldError(labels.emailInvalid)
                : null,
          ),
        ),
        if (captcha != null) ...[
          const SizedBox(height: SkeletonSpace.md),
          captcha.widget,
        ],
        if (widget.beforeSubmit case final notice?) ...[
          const SizedBox(height: SkeletonSpace.md),
          notice,
        ],
        if (problem != null) ...[
          const SizedBox(height: SkeletonSpace.md),
          _FieldError(_problemLabel(labels, problem)),
        ],
        const SizedBox(height: SkeletonSpace.lg),
        Button(
          key: ContactForm.submitKey,
          label: labels.submit,
          loading: _sending,
          loadingLabel: labels.sending,
          onPressed: _send,
        ),
      ],
    );
  }
}

/// Read out when it appears.
class _FieldError extends StatelessWidget {
  const _FieldError(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      container: true,
      liveRegion: true,
      child: Text(
        text,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.error,
        ),
      ),
    );
  }
}

String _kindLabel(InquiryLabels labels, InquiryKind kind) => switch (kind) {
  InquiryKind.question => labels.kindQuestion,
  InquiryKind.feature => labels.kindFeature,
  InquiryKind.bug => labels.kindBug,
  InquiryKind.other => labels.kindOther,
};

String _problemLabel(InquiryLabels labels, InquiryProblem problem) =>
    switch (problem) {
      InquiryProblem.invalid => labels.errorInvalid,
      InquiryProblem.captcha => labels.errorCaptcha,
      InquiryProblem.tooMany => labels.errorTooMany,
      InquiryProblem.other => labels.errorOther,
    };
