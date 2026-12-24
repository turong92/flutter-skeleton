# skeleton_inquiry

The contact form for the kotlin-skeleton `inquiry` module: what it is about, a message, an optional email for the reply. Flutter + Riverpod 3. Web counterpart: react-skeleton `@skeleton/inquiry` (same contract, same words). Knows nothing of the `auth` package; the app hands over the address of the account, and gives the form a new `key` when a signed-in account goes away, so the next person does not find its words (the screens of the sample and the starter do).

The app overrides one provider with the `ApiClient` it uses for everything:

```dart
inquiryApiProvider.overrideWith((ref) => InquiryApi(ref.watch(apiClientProvider)))
```

and puts the form in a screen:

```dart
FormPage(
  title: 'Contact us',
  children: [
    ContactForm(
      labels: ko ? const InquiryLabels.ko() : const InquiryLabels(),
      lang: ko ? 'ko' : 'en',
      context: 'screen:settings',
      defaultEmail: email,         // of the account; may come late
      signedIn: email != null,     // chooses the hint under the address
      beforeSubmit: myNotice,      // what the app tells about the data it collects
      onSent: ({required hasEmail}) => showThanks(hasEmail),
    ),
  ],
)
```

| Export | Meaning |
|---|---|
| `InquiryApi(client, basePath: '/inquiries')` | `send(kind:, body:, lang:, replyEmail:, context:, captchaToken:)` → `POST /inquiries` (`202`). Trims the message and the address and leaves empty values out. Works signed in and signed out: the `ApiClient` adds the token when there is one. |
| `ContactForm` | The fields and the button. Wrong values are told after the first try, and the first wrong field gets the cursor. A second tap while it sends does nothing. A message that did not go out stays in the form. `onSent` is not called when the person left before the answer. The screen after it is the app's. |
| `beforeSubmit` | Right above the button: the place for the app's notice about personal data. The package writes no such text. |
| `InquiryCaptcha(token:, reset:, widget:)` | A human check of the app. The form does not send while `token` is null, and calls `reset` after a message that did not go out (a token works once). |
| `InquiryKind` · `InquiryLimits` · `inquiryFieldProblems` | The four kinds, the limits of the server (message 10 to 2000 characters, address up to 254) and the check of the two typed values. |
| `inquiryProblem(error)` | `invalid` (`INQUIRY.INVALID`), `captcha` (`INQUIRY.CAPTCHA_FAILED`), `tooMany` (`INQUIRY.TOO_MANY`, 429) or `other`. |
| `InquiryLabels` | Every text. The package does not translate; defaults are English. |

Notes
- **The human check of the server.** By default the server lets everyone through. Once it checks people who are not signed in (`captcha-turnstile`, or an own `InquiryHumanCheck`), a signed-out message without a `captchaToken` is refused with `400 INQUIRY.CAPTCHA_FAILED`. This package has no such widget: give one as `captcha`, or offer the form only to people who are signed in (the server skips the check for them).
- A message is not sent again on its own. The server knows no idempotency key, so after a lost answer a second press can store the message twice.
- The list of frequent questions and the operator's screens are on the web only.

## Tests

```bash
cd packages/inquiry && flutter test      # unit + widget (fake backend)
```

There is no test against a running server yet.

## Korean

English is the default. Korean (polite 해요 style) is `InquiryLabels.ko()`; the app picks it by the chosen language (see `skeleton_i18n`). `test/ko_labels_test.dart` checks that a Korean set names every field.
