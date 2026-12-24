# skeleton_moderation

Report what somebody wrote and block its author, for the kotlin-skeleton `moderation` (reports) and `user-block` modules. Flutter + Riverpod 3. No web counterpart yet: react-skeleton `@skeleton/moderation` has the operators' screens only. Knows nothing of the board or of `auth`: a target is a `kind` and an `id`, and the app gives it the `ApiClient` and the account id. The app stores ask for both (App Store review guideline 1.2) of an app that shows what users write.

```dart
moderationApiProvider.overrideWith((ref) => ModerationApi(ref.watch(apiClientProvider))),
moderationAccountProvider.overrideWith((ref) {
  final session = ref.watch(authSessionProvider);
  return session is SignedIn ? session.principal.accountId : null;
}),

// next to what somebody else wrote (leave it out on the person's own)
ModerationMenu(
  target: ModerationTarget('board.post', '$postId'),
  canBlock: !author.guest && !author.deleted,
  onSignIn: () => context.go('/login'),
  onBlocked: () => container.invalidate(boardPostListProvider),
)

// in the settings
BlockedUsersView(onUnblocked: () => container.invalidate(boardPostListProvider))
```

| Export | Meaning |
|---|---|
| `ModerationApi` | `report(target, reason:, note:)` · `block(target)` · `blocked(page:)` · `unblock(id)`. Reporting or blocking the same again is fine. |
| `ModerationMenu(target:, canBlock:, onBlocked:, onSignIn:)` | The "more" button: report, block. Signed out, a choice calls `onSignIn` and nothing else. |
| `reportContent` · `blockAuthor` | What the menu does, for an app with a menu of its own. True when the author was blocked. |
| `ReportSheet` · `showReportSheet` | Six reasons and a note of up to 500 characters. True when the report is stored. |
| `BlockedUsersView(onUnblocked:)` | The people I blocked, newest first, a page at a time, each with "unblock". |
| `moderationProblem(error)` · `ModerationProblem` | Why a call failed; `retryable` when the same call may go through. |
| `ModerationLabels` | Every text; defaults are English. |
| `moderationApiProvider` · `moderationAccountProvider` · `blockedUsersProvider(accountId)` | The state. The first two are the app's to override. |

What it guards
- One tap is one request: the sheet and the dialogs are locked while a call is out and cannot be closed under it.
- After a report the person is asked once whether to block the author too; "not now" is the end of it.
- A failure says why. One that may pass (no connection, a server error) can be sent again from the same place with the words kept; one that stays (own content, a guest, the limit of blocks, an account without the email address or login id the server asks for) is told and left.
- The block list is keyed by the account: another account on the same phone never sees the one before.
- `onBlocked` and `onUnblocked` are also called when the person left the screen meanwhile. Do not use a `BuildContext` in them without `mounted`.

The server leaves out what blocked people wrote; the package only tells the app to read again. It needs `skeleton.moderation.enabled`, `skeleton.moderation.reports.enabled` and `skeleton.user-block.enabled`; a server with one of them off answers 404, which reads as "not there any more".

Not here (kept out on purpose): the operators' side (reading reports, hiding), reporting a person without something they wrote, reporting while signed out.

## Tests

```bash
cd packages/moderation && flutter test      # widget (fake backend)
```

## Korean

English is the default. Korean (polite 해요 style) is `ModerationLabels.ko()`; the app picks it by the chosen language (see `skeleton_i18n`). `test/ko_labels_test.dart` checks that a Korean set names every field.
