# starter

The app a new project takes along: sign up (with the legal consent boxes) and confirm the mailed code, sign in, see `GET /api/v1/auth/me`, reset a forgotten password, delete the account, sign out. A `403 LEGAL.RECONSENT_REQUIRED` opens the consent screen without ending the session. An expired access token is renewed silently; when the renewal fails the app returns to the sign-in screen. Backend: kotlin-skeleton `apps/api`.

```
lib/main.dart          ProviderScope (overrides: auth config, secure token store) + MaterialApp.router + themes
lib/config.dart        AppConfig.apiBaseUrl = String.fromEnvironment('API_BASE_URL')
lib/router.dart        routes, redirect = auth gate then consent gate, reconsent interceptor, consent state cleared on sign-out
lib/wiring.dart        where auth and legal meet (legalApiProvider on the auth ApiClient)
lib/screens/           login · sign-up · verify · forgot/reset password · account (delete) · me
env/dev.json.example   the dart-define file to copy
```

## Screens of the optional packages

The starter also carries the default screens of `board`, `storage` (the photo field of the board), `push`, `notifications`, `realtime`, `iap` and `inquiry` (the contact form at `/settings/contact`; it opens for signed-in people, add the path to `publicPaths` to open it to everyone). `moderation` adds report and block to the board (the menu on a post and a comment of somebody else, and the people I blocked at `/settings/blocked`); it does something only together with `board`, so a board for the app stores is `--packages board,moderation`. In the skeleton they are all there and compiled (so analyze and the tests cover them); `scripts/new-project.sh --packages ...` keeps only the ones picked and removes the rest (screens, routes, wiring, dependencies, native settings). What belongs to a package sits between two marker lines in any text file of the app: `// #if board storage` … `// #endif` (yaml: `# #if`, xml and plist: `<!-- #if ... -->`). The block stays when every id after `#if` is kept (`a|b` = either); `// #file board` on one of the first 3 lines means the whole file goes with the package. Ids are catalog ids: the package folder name with hyphens (`board`, `social-login`), lower case. Rules: no nesting, no "not kept" (in the skeleton the code of all blocks is there together), and a line that looks like a marker but is not well formed, or a marker in a file type the stamp does not read, stops the stamp. Entry points are on the account screen (`/me`): Board, Notifications (unread badge), Notification settings, Store, Blocked people, Contact us. Firebase values for push come from `env/dev.json` (`FIREBASE_*`, see `lib/config.dart`); on iOS push needs the Push Notifications capability on your App ID (add it in Xcode, like the Associated Domains note below). The board code is `BOARD_CODE` (default `general`); a server whose board needs an author profile also needs `boardAuthorResolverProvider` in `lib/wiring.dart`. Social sign-in (`social-login-google|apple|kakao|naver`): the buttons on the sign-in page, a provider's SDK sign-out with the app's, the proof for deleting an account that has no password or address, and Apple's revoke before a delete. A provider shows only with its values: Google (`GOOGLE_SERVER_CLIENT_ID`, `GOOGLE_IOS_CLIENT_ID`) and Kakao (`KAKAO_NATIVE_APP_KEY`) from `env/dev.json`, and the native files `ios/Flutter/Social.xcconfig` and `android/social.properties` (copy the `.example` files; git-ignored); Apple is shown on iOS and Naver always, once the server lists them. Sign in with Apple needs the capability on your App ID (`Runner.entitlements` is not linked, like Associated Domains). Not in the starter: linking a provider to a signed-in account (the sample's Social sign-in page), the board's account gates.

## Error reports

`main.dart` hands framework errors, uncaught platform errors and zone errors to an `ErrorReporter` (`skeleton_error_report`). It reports nowhere unless the build has `ERROR_REPORT=true` (in `env/dev.json` or `--dart-define`), which sends them to `<API_BASE_URL>/client-errors` with the screen, `APP_RELEASE` (e.g. `1.4.2+7`) and the trace id of the last API request. Turn it on together with the server's `skeleton.alert.client-errors.enabled=true` (both off by default). To use another service, return your own `ErrorReporter` from `_errorReporter()`.

## Languages

The texts are in `lib/l10n/app_ko.arb` (template) and `app_en.arb` (gen_l10n; `flutter pub get` writes the Dart files, which are git-ignored). The app follows the device language and falls back to Korean. A package's texts come from its `*Labels`: `context.byLocale(const LoginLabels.ko(), const LoginLabels())`. With the `i18n` package the app also keeps the language the person picked (device only) and shows a menu on the account page. The default language is Korean, and the `legal`, `board` and `storage` Labels have a Korean set too (`.ko()`), which the starter does not hand them yet; `iap` has no Labels (its texts are in the app's ARB files). A new text goes into both ARB files; `skeleton_i18n/testing.dart` has `arbProblems` to check that they match.

## Run

```bash
cp env/dev.json.example env/dev.json        # git-ignored
flutter run --dart-define-from-file=env/dev.json
```

`API_BASE_URL` is the API root with `/api/v1`. Where the app runs decides the host:

| Runs on | Host of the backend on your machine |
|---|---|
| Android emulator | `10.0.2.2` (set in `env/dev.json`; the code never branches on it) |
| iOS simulator | `localhost` |

The starter backend has no seed account: start it with `skeleton.account.seed.accounts` (see `packages/auth/README.md`).

## Android release signing

Make an upload key, keep it outside the repo, and point `ANDROID_KEY_PROPERTIES` at a properties file:

```properties
storeFile=/absolute/path/upload.jks
keyAlias=upload
storePasswordFile=/absolute/path/upload.password
```

`ANDROID_KEY_PROPERTIES=/absolute/path/key.properties flutter build appbundle`. The one password (first and last whitespace trimmed) opens both the store and the key. Without the variable the release build is signed with the debug key and Gradle warns about it; a variable that names a missing file fails the build.

With `ads`, the AdMob app id comes from `android/app/build.gradle.kts`: debug and profile builds use Google's test id, and the line in `release` is where yours goes. Ad unit ids are separate (`env/*.json`).

## iOS privacy manifest

`ios/Runner/PrivacyInfo.xcprivacy` declares only the UserDefaults reason (`CA92.1`): no tracking, no collected data. Fill those in before a release so they match your App Store privacy answers (accounts alone already collect an email address).

## Plain http is for debug builds only

- Android: `android/app/src/debug/` carries a `network_security_config` that allows cleartext for `10.0.2.2` and `localhost` only. `src/main` has no such config, so a release build is https-only. `src/main` does declare `INTERNET`.
- iOS: the Debug configuration of the Runner target uses `Runner/Info-Debug.plist`, which is `Info.plist` plus `NSAppTransportSecurity > NSAllowsLocalNetworking`. Release and Profile use `Info.plist`. When you change one plist, change the other.

## Test

```bash
flutter test      # sign in/out, sign up → code → signed in, reset, delete, re-consent 403 (fake backend)
```

## Routes

| Path | Screen | Open when signed out |
|---|---|---|
| `/login` · `/me` | sign in · who am I (link to account settings) | login only |
| `/sign-up` | email, password, consent boxes from `legal` | yes |
| `/verify` | the mailed 6-digit code; a right code signs in and goes to `/me` (the pending sign-up survives an app kill) | yes |
| `/forgot-password` | asks for a reset mail | yes |
| `/reset-password?token=` | sets the new password, then `/login` | yes |
| `/account` | delete the account (password typed again), then `/login` | no |
| `/consent` | shown while a `403 LEGAL.RECONSENT_REQUIRED` is pending; returns to where the user was | no |

`publicPaths` in `lib/router.dart` are open in every sign-in state, so each screen navigates itself when it is done.

## Reset links and App Links / Universal Links

The backend mails one https link, `https://app.example.com/reset-password?token=...` (its `link-base-url` setting). With the app installed it opens the `/reset-password` route (App Links / Universal Links); without it the same link opens the web page. The starter carries the native entries for `app.example.com`: the `intent-filter` in `AndroidManifest.xml` and `ios/Runner/Runner.entitlements` (`applinks:`; not linked to the Runner target, because a free personal team cannot sign Associated Domains. With a paid team add the capability and set `CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements`).

The project's part:

- Set the domain: `LINK_BASE_URL` in `env/*.json` (Android; the build puts its host into the `intent-filter`), `Runner.entitlements` (iOS) and the backend's `link-base-url`.
- Serve `/.well-known/assetlinks.json` (package name, signing SHA-256) and `/.well-known/apple-app-site-association` (appID, path `/reset-password*`) from that domain. An app installed from Google Play is signed with Google's key: list both SHA-256 values, that one (Play Console, app signing) and the upload key's. Put the file online before the app: Android checks it when the app is installed (again by hand: `adb shell pm verify-app-links --re-verify <package>`).
- For links to other pages (a shared post): add their paths to the `intent-filter`, and `LinkHold` of `skeleton_auth` around the router's `redirect`, or the splash loses the link. In-app browsers do not hand a link over by themselves; the web needs a button (`openInAppHref` of `@skeleton/auth/in-app-browser`).

The Android entry and host wiring opened links on an emulator in an app made from this skeleton; Universal Links are not checked on a device.
