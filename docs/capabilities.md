<!-- Generated from capabilities.json by tool/build_capabilities.dart. Do not edit by hand. -->

# Capabilities — flutter-skeleton

Flutter mobile skeleton (Pub Workspaces + Melos): encapsulated packages and a starter app a new project picks from. The backend is the sibling kotlin-skeleton, the web twin is react-skeleton.

The source is `capabilities.json` (schema `docs/capabilities.schema.json`); this file and `llms.txt` are made from it.

## new-project.sh

- `scripts/new-project.sh <target-dir> <name> [--packages a,b] [--org com.example] [--prefix acme]`

`--packages` takes ids from the table; what a package needs comes along. The backend side is built with kotlin-skeleton `new-project.sh --modules` from the modules in the Backend column.

## Entries

| id | What it gives | How to take it | Backend modules | Pairs with (react) |
|---|---|---|---|---|
| `lints` | Shared lint rules (flutter_lints plus avoid_print and unawaited_futures) every package and app includes. | in every project | — | — |
| `api-client` | One Dio-based REST client for the backend: envelope unwrapping (value, values, pagination), the standard ApiRequestError with its codes, header providers and an error hook. Pure Dart. | in every project | platform | `api-client` |
| `auth` | Email and password sign-in, account lifecycle (sign-up, email verification, password reset, account deletion), secure token storage, silent refresh on 401 with a single in-flight refresh, session state (Riverpod), go_router redirect helpers and the forms. | in every project | auth, auth-session, account | `auth`, `account-lifecycle`, `session-refresh` |
| `legal` | Legal documents and consents: the sign-up consent boxes, a document page, the re-consent screen and the 403 LEGAL.RECONSENT_REQUIRED handling (go_router redirect to /consent), and the person's consent history (agreements and withdrawals, newest first, paged). | in every project | legal, legal-jdbc | `legal`, `legal-documents` |
| `board` | Board posts, nested comments and reactions: list with paging, detail, editor, idempotent submits, delete and edit only for your own. | `--packages board` | board, board-jdbc | `board` |
| `moderation` | Report what somebody wrote and block its author: a menu for a post or a comment, the report sheet (six reasons and a note), the block question, and the list of people I blocked with unblock. The app stores ask for it of an app that shows what users write. | `--packages moderation` | moderation, moderation-jdbc, job-queue-jdbc, user-block, user-block-jdbc | `moderation` |
| `inquiry` | A contact form: what it is about, a message of 10 to 2000 characters, an optional email for the reply, a place for the app's human check and one for its notice. Works signed in and signed out; a message that did not go out stays in the form. | `--packages inquiry` | inquiry | `inquiry` |
| `push` | Push notifications through FCM: device registration, permission prompt, per-kind settings, a test notification, tapped-link handling (with a fallback path for a push without a link), removing the device on sign-out, and the consent screen for promotional push (advertising and night delivery, withdrawal, two-year reconfirmation) in package:skeleton_push/advertising.dart. The app initializes Firebase. | `--packages push` | notification-push, notification-push-jdbc, notification-fcm | `push` |
| `notifications` | The notification inbox: the list with paging and pull to refresh, unread marks, folded rows, mark one and mark all as read, an unread badge for a tab, and one "read it again" call for a realtime event, a push in front or the app coming back. Everything is keyed by the signed-in account. The app builds the tab and the route. | `--packages notifications` | notification, notification-jdbc | `notifications` |
| `realtime` | Server-sent events for the notification stream: one connection over the app's own Dio (Bearer and token refresh apply), every event but the greeting handed to the app, reopened after a drop or a silent line with a capped back-off, and not tried again after a 404. Pure Dart, no screens; the app opens it only in front and signed in. | `--packages realtime` | notification, notification-sse | `realtime` |
| `error-report` | Errors from the device go to the backend, not into the void: FlutterError.onError, PlatformDispatcher.instance.onError and the zone of main reach an ErrorReporter (the default posts to the alert module's client-errors path, off unless ERROR_REPORT=true) with the screen, the app version and the trace id of the last API request; an equal error is folded into a count, a run sends a few at most, and a failing or offline send is dropped without touching the app (no queue). A service such as Sentry replaces the reporter by implementing the interface. No screens. | in every project | alert | `api-client` |
| `app-control` | Switch things on and off without a release: AppControlGate above the app shows a maintenance screen (the operator's message, the expected end) while the server says so, a screen that cannot be closed with an Update button to the store when the installed version is below the platform's minimum, and a notice the person may close when it is below the recommended one. The config (GET /app/config, public, open during maintenance) is read at start and every time the app comes back to the front, and again by itself while maintenance is on. Versions compare as numbers (1.10 is newer than 1.9); an unreadable version, a platform without a rule or a failed read never holds the app back. featureProvider(key) reads the switches the operator made visible to clients. The app version comes from package_info_plus. | `--packages app-control` | app-control | `app-control` |
| `iap` | In-app purchase through the App Store and Google Play: the server's product list as the store prices it, buy and restore with the server's account token, every purchase checked by the server before anything opens or finishes, products bought once and kept (never consumed on Android) with the account's entitlements read from the server, left-over purchases at start, a web checkout address opened in the outside browser (only when the server's channel has the web), and the lookup that tells a person to cancel a store subscription before deleting the account. No screens. | `--packages iap` | payment, payment-iap | — |
| `storage` | Photo upload straight to the storage with a presigned address: presign, PUT with progress and cancel (no app token sent to the storage host), complete so the server checks the bytes; the app's own file rules (none by default), a photo field over image_picker and a widget that draws a stored picture from its address and one that plays an animated image as a silent looping video (still picture when there is none or it fails). | `--packages storage` | storage, storage-s3 | `storage` |
| `video` | Video upload straight to the storage in parts (start, signed part PUTs three at a time with retries, resume, complete with the ETags), the video calls of the server (status, playback grant, remove) and the choice of the playlist to play (the compat tier first for a big original, one renewal of an ended grant). No screens. | `--packages video` | video, video-jdbc | `video` |
| `ads` | Google AdMob: Google's consent flow (UMP) before the SDK starts, one anchored adaptive banner that stays empty until ads may be asked for, an interstitial kept loaded with a minimum interval between shows (also after the start), a switch (adsRemovedProvider) that turns the banner and interstitial off for a person who paid, a rewarded ad whose reward the app reads only for a non-currency gain (a server credit goes through the server-side verification callback of the ads-admob module), a button to change the ad consent where Google's policy asks for one, and ad unit ids that are Google's test units everywhere except a release build. The AdMob SDK sits behind a boundary with a test fake. A backend is needed only for server-side reward verification. | `--packages ads` |  | — |
| `audio` | Background music and sound effects for an app such as a game or a serial: each is switched on or off and has a volume from 0 to 1, kept on the device across restarts; a settings section (switch and slider for each, with Korean labels; an app without effects leaves their row out with showSfx: false); music that is an asset or a file on the device (a downloaded track) and either loops one track or plays a playlist in the order given (the next track starts when one ends, skip to the next, a track that fails is skipped, the app can read which track plays to show its name), changes track with a short fade, pauses when the app goes to the background and goes on when it returns; effects that overlap. Nothing reaches the player while a sound is off or at volume 0. The player (audioplayers) sits behind a boundary with a test fake. iOS plays as ambient: it follows the silent switch and mixes with other apps' music. The sound files are the app's; the starter picks only the settings section and plays nothing. | `--packages audio` | — | — |
| `i18n` | Language choice for the app: the saved pick (kept on the device), then the device language, then Korean; a language menu that shows each language in its own name; and a check that the ko and en ARB files have the same keys and placeholders. The texts are the app's (ARB files and gen_l10n); packages take theirs as Labels and some ship a Korean set. | `--packages i18n` | — | `i18n` |
| `social-login` | Sign in with a social provider's app SDK token, core only: the provider interface, the nonce, the server call (POST /auth/social/{provider}/token), link and re-authentication tokens for settings, the controller that signs the session in only after the server accepted the token, and which providers to show (GET /auth/methods). The provider SDKs are the social-login-* packages. No screens. | `--packages social-login` | auth-social | `social-login` |
| `social-login-google` | Google sign-in for the social login core (google_sign_in 7): returns the ID token for the web client id the server checks. | `--packages social-login-google` | auth-social-google | — |
| `social-login-apple` | Sign in with Apple for the social login core (sign_in_with_apple 8, iOS app only): the ID token with a hashed nonce, the name from the first sign-in, and the token revoke the App Store asks for before an account is deleted. | `--packages social-login-apple` | auth-social-apple | — |
| `social-login-kakao` | Kakao sign-in for the social login core (kakao_flutter_sdk_user 2): through KakaoTalk when installed, else the Kakao account page; returns the access token. | `--packages social-login-kakao` | auth-social-kakao | — |
| `social-login-naver` | Naver sign-in for the social login core (flutter_naver_login 2.1): returns the access token the server checks with Naver's profile API. The Naver SDK puts its client secret in the app. | `--packages social-login-naver` | auth-social-naver | — |
| `ui` | The web's colors and sizes as generated Dart tokens, light and dark Material 3 themes that follow the system, and the basic screen parts: button, confirm dialog, empty, error, offline and loading states, settings rows, form page. | in every project | — | `ui`, `theme`, `tokens` |
| `app-starter` | The starter app: sign up with consents, verify email, sign in, reset the password, see who you are (GET /auth/me), delete the account, sign out, agree again when a document changes, restore the session on start. It becomes the new project's app; with storage: profile picture on the account screen; with i18n: the saved language and a language menu; with social-login-*: the sign-in buttons of the picked providers and their native settings; every text is in ARB files (Korean and English); the default screens of board (with photos when storage is picked too), notifications (and the realtime stream), push, and iap come along only when those packages are picked. | in every project | auth, auth-session, account, legal, platform | `app-starter` |
| `app-sample` | The reference app: the starter's flows plus a board tab, a store tab (products, buy, restore, web checkout, my subscription, the cancel-in-the-store notice before account deletion), social sign-in buttons with linking in settings, a language menu (Korean and English, kept on the device), a notifications tab (inbox with an unread badge, realtime while in front, a push in front or a tapped push reading the inbox again), notification settings (push and promotional push consent) and a settings tab, wired the way a project would. Read it for wiring; a stamp removes it. | never stamped (reference app) | auth, auth-session, account, legal, board, moderation, user-block, inquiry, notification, notification-jdbc, notification-sse, notification-push, notification-push-legal, notification-fcm, payment, payment-iap, storage, storage-s3, platform, auth-social, auth-social-google, auth-social-apple, auth-social-kakao, auth-social-naver | `app-sample` |

### `lints` — Shared lint rules (flutter_lints plus avoid_print and unawaited_futures) every package and app includes.

- Where: `skeleton_lints` (`packages/lints`) · package
- How to take it: in every project
- Needs: —
- Backend: none (Flutter only)
- Web twin (react-skeleton): —
- Not for: Project-specific rules: add them in the app's own analysis_options.yaml
- Keywords: 린트, 정적 분석, 코드 규칙 / lints, analysis options, static analysis

### `api-client` — One Dio-based REST client for the backend: envelope unwrapping (value, values, pagination), the standard ApiRequestError with its codes, header providers and an error hook. Pure Dart.

- Where: `skeleton_api_client` (`packages/api_client`) · package
- How to take it: in every project
- Needs: —
- Backend: modules `platform` · paths `/api/v1`
- Backend docs (kotlin-skeleton): `docs/modules/platform.md` · `docs/errors.md`
- Docs: `packages/api_client/README.md`
- Web twin (react-skeleton): `api-client`
- Not for: Authentication: tokens and refresh live in auth / Streams (SSE, WebSocket): not here
- Keywords: API 호출, 백엔드 연결, 에러 처리, 에러 코드, 응답 형식 / api client, rest, http client, dio, error codes, envelope

### `auth` — Email and password sign-in, account lifecycle (sign-up, email verification, password reset, account deletion), secure token storage, silent refresh on 401 with a single in-flight refresh, session state (Riverpod), go_router redirect helpers and the forms.

- Where: `skeleton_auth` (`packages/auth`) · package
- How to take it: in every project
- Needs: `api-client`
- Backend: modules `auth` · `auth-session` · `account` · more when present `account-jdbc` · `auth-session-jdbc` · paths `/api/v1/auth` · `/api/v1/account`
- Backend docs (kotlin-skeleton): `docs/modules/auth.md` · `docs/modules/auth-session.md` · `docs/modules/account.md` · `docs/account-http-contract.md`
- Docs: `packages/auth/README.md`
- Web twin (react-skeleton): `auth` · `account-lifecycle` · `session-refresh`
- Not for: Magic link, MFA: not built yet / How the screens look: the app owns them (texts are parameters)
- Keywords: 로그인, 로그아웃, 인증, 토큰, 토큰 갱신, 세션, 리프레시 토큰, 로그인 상태, 가입, 회원가입, 비밀번호 재설정, 탈퇴, 이메일 인증 / login, logout, auth, token, session, refresh token, sign in, secure storage, sign up, password reset, account deletion, email verification

### `legal` — Legal documents and consents: the sign-up consent boxes, a document page, the re-consent screen and the 403 LEGAL.RECONSENT_REQUIRED handling (go_router redirect to /consent), and the person's consent history (agreements and withdrawals, newest first, paged).

- Where: `skeleton_legal` (`packages/legal`) · package
- How to take it: in every project
- Needs: `api-client` · `auth`
- Backend: modules `legal` · `legal-jdbc` · paths `/api/v1/legal`
- Backend docs (kotlin-skeleton): `docs/modules/legal.md` · `docs/modules/legal-jdbc.md` · `docs/legal.md` · `docs/legal-http-contract.md`
- Docs: `packages/legal/README.md`
- Web twin (react-skeleton): `legal` · `legal-documents`
- Not for: A markdown renderer: documents show as plain selectable text / Cookie banners: not an app concern
- Keywords: 약관, 동의, 재동의, 개인정보 처리방침, 법적 문서 / terms, consent, reconsent, privacy policy, legal documents

### `board` — Board posts, nested comments and reactions: list with paging, detail, editor, idempotent submits, delete and edit only for your own.

- Where: `skeleton_board` (`packages/board`) · package
- How to take it: `--packages board`
- Needs: `api-client`
- Backend: modules `board` · `board-jdbc` · more when present `author-profile` · `idempotency` · paths `/api/v1/boards`
- Backend docs (kotlin-skeleton): `docs/modules/board.md` · `docs/modules/board-jdbc.md` · `docs/board-http-contract.md`
- Docs: `packages/board/README.md`
- Web twin (react-skeleton): `board`
- Not for: Guest posts, search, drafts, photos on comments / Report and block: skeleton_moderation, put into postActions and commentActions / Uploading photos: the editor and the detail only have places for them (attachmentField, attachmentBuilder); the app fills them with skeleton_storage / Choosing an author profile: the app gives a resolver
- Keywords: 게시판, 글, 댓글, 대댓글, 반응, 좋아요 / board, posts, comments, replies, reactions, likes

### `moderation` — Report what somebody wrote and block its author: a menu for a post or a comment, the report sheet (six reasons and a note), the block question, and the list of people I blocked with unblock. The app stores ask for it of an app that shows what users write.

- Where: `skeleton_moderation` (`packages/moderation`) · package
- How to take it: `--packages moderation`
- Needs: `api-client` · `ui`
- Backend: modules `moderation` · `moderation-jdbc` · `job-queue-jdbc` · `user-block` · `user-block-jdbc` · paths `/api/v1/reports` · `/api/v1/blocks`
- Backend docs (kotlin-skeleton): `docs/modules/moderation.md` · `docs/modules/moderation-jdbc.md` · `docs/modules/job-queue-jdbc.md` · `docs/modules/user-block.md` · `docs/modules/user-block-jdbc.md`
- Docs: `packages/moderation/README.md`
- Web twin (react-skeleton): `moderation`
- Not for: The starter's screens without board: they come with --packages board,moderation / The operators' side: reading reports, hiding and restoring / Reporting while signed out
- Keywords: 신고, 차단, 차단 목록, 사용자 차단, 앱 심사 / report, block user, blocked users, moderation, user generated content, app store review

### `inquiry` — A contact form: what it is about, a message of 10 to 2000 characters, an optional email for the reply, a place for the app's human check and one for its notice. Works signed in and signed out; a message that did not go out stays in the form.

- Where: `skeleton_inquiry` (`packages/inquiry`) · package
- How to take it: `--packages inquiry`
- Needs: `api-client` · `ui`
- Backend: modules `inquiry` · more when present `inquiry-jdbc` · `captcha-turnstile` · `alert` · paths `/api/v1/inquiries`
- Backend docs (kotlin-skeleton): `docs/modules/inquiry.md` · `docs/modules/inquiry-jdbc.md`
- Docs: `packages/inquiry/README.md`
- Web twin (react-skeleton): `inquiry`
- Not for: A human check: the package has none, the app gives a widget and its token / The words of the privacy notice: the app gives them (beforeSubmit) / The list of frequent questions and the operator's screens: web only / Support tickets, conversations, attachments: one message, one way
- Keywords: 문의, 문의하기, 의견 보내기, 피드백, 기능 제안, 오류 신고 / inquiry, contact form, feedback, feature request, bug report

### `push` — Push notifications through FCM: device registration, permission prompt, per-kind settings, a test notification, tapped-link handling (with a fallback path for a push without a link), removing the device on sign-out, and the consent screen for promotional push (advertising and night delivery, withdrawal, two-year reconfirmation) in package:skeleton_push/advertising.dart. The app initializes Firebase.

- Where: `skeleton_push` (`packages/push`) · package
- How to take it: `--packages push`
- Needs: `api-client` · `legal`
- Backend: modules `notification-push` · `notification-push-jdbc` · `notification-fcm` · more when present `notification-push-legal` · paths `/api/v1/push`
- Backend docs (kotlin-skeleton): `docs/modules/notification-push.md` · `docs/modules/notification-push-jdbc.md` · `docs/modules/notification-fcm.md` · `docs/push-http-contract.md`
- Docs: `packages/push/README.md`
- Web twin (react-skeleton): `push`
- Not for: Creating the Firebase project or its config files: the project owns them (google-services.json and GoogleService-Info.plist stay out of git) / Topic or broadcast messages
- Keywords: 푸시, 알림, FCM, 기기 등록, 알림 권한 / push, notifications, fcm, device token, notification permission

### `notifications` — The notification inbox: the list with paging and pull to refresh, unread marks, folded rows, mark one and mark all as read, an unread badge for a tab, and one "read it again" call for a realtime event, a push in front or the app coming back. Everything is keyed by the signed-in account. The app builds the tab and the route.

- Where: `skeleton_notifications` (`packages/notifications`) · package
- How to take it: `--packages notifications`
- Needs: `api-client`
- Backend: modules `notification` · `notification-jdbc` · more when present `notification-sse` · `notification-push` · paths `/api/v1/notifications`
- Backend docs (kotlin-skeleton): `docs/modules/notification.md` · `docs/modules/notification-jdbc.md`
- Docs: `packages/notifications/README.md`
- Web twin (react-skeleton): `notifications`
- Not for: Sending notifications or announcements: the server's modules do that / The app icon badge number and system notifications in front: not built
- Keywords: 알림함, 알림 목록, 안 읽은 알림, 읽음 처리, 알림 배지 / notification inbox, notification list, unread badge, mark as read

### `realtime` — Server-sent events for the notification stream: one connection over the app's own Dio (Bearer and token refresh apply), every event but the greeting handed to the app, reopened after a drop or a silent line with a capped back-off, and not tried again after a 404. Pure Dart, no screens; the app opens it only in front and signed in.

- Where: `skeleton_realtime` (`packages/realtime`) · package
- How to take it: `--packages realtime`
- Needs: `api-client`
- Backend: modules `notification` · `notification-sse` · paths `/api/v1/notifications/sse`
- Backend docs (kotlin-skeleton): `docs/modules/notification-sse.md`
- Docs: `packages/realtime/README.md`
- Web twin (react-skeleton): `realtime`
- Not for: WebSocket (STOMP): only SSE is built / Delivery while the app is in the background: push does that
- Keywords: 실시간, SSE, 서버 푸시 연결, 알림 실시간 / realtime, server-sent events, sse, live notifications

### `error-report` — Errors from the device go to the backend, not into the void: FlutterError.onError, PlatformDispatcher.instance.onError and the zone of main reach an ErrorReporter (the default posts to the alert module's client-errors path, off unless ERROR_REPORT=true) with the screen, the app version and the trace id of the last API request; an equal error is folded into a count, a run sends a few at most, and a failing or offline send is dropped without touching the app (no queue). A service such as Sentry replaces the reporter by implementing the interface. No screens.

- Where: `skeleton_error_report` (`packages/error_report`) · package
- How to take it: in every project
- Needs: —
- Backend: modules `alert` · paths `/api/v1/client-errors`
- Backend docs (kotlin-skeleton): `docs/modules/alert.md` · `docs/alert.md`
- Docs: `packages/error_report/README.md`
- Web twin (react-skeleton): `api-client`
- Not for: Crash reports with symbolication, breadcrumbs or sessions: that is a service (Sentry, Crashlytics) — implement ErrorReporter for it / Native crashes that kill the process before Dart runs: only Dart-side errors are seen / Delivery when offline: the report is dropped, there is no queue
- Keywords: 오류 보고, 에러 로그, 앱 크래시, 클라이언트 오류, 예외 수집 / error reporting, crash report, client error, FlutterError.onError, sentry alternative

### `app-control` — Switch things on and off without a release: AppControlGate above the app shows a maintenance screen (the operator's message, the expected end) while the server says so, a screen that cannot be closed with an Update button to the store when the installed version is below the platform's minimum, and a notice the person may close when it is below the recommended one. The config (GET /app/config, public, open during maintenance) is read at start and every time the app comes back to the front, and again by itself while maintenance is on. Versions compare as numbers (1.10 is newer than 1.9); an unreadable version, a platform without a rule or a failed read never holds the app back. featureProvider(key) reads the switches the operator made visible to clients. The app version comes from package_info_plus.

- Where: `skeleton_app_control` (`packages/app_control`) · package
- How to take it: `--packages app-control`
- Needs: `api-client`
- Backend: modules `app-control` · more when present `app-control-jdbc` · paths `/api/v1/app/config` · `/api/v1/admin/app-control`
- Backend docs (kotlin-skeleton): `docs/modules/app-control.md` · `docs/modules/app-control-jdbc.md` · `docs/app-control-http-contract.md`
- Docs: `packages/app_control/README.md`
- Web twin (react-skeleton): `app-control`
- Not for: An operator screen to change the switches, maintenance or version rules: the server has /api/v1/admin/app-control, this package only reads / Switching a feature on for some users or a percentage: a switch is on or off for everyone / Refusing old clients on the server: the server never rejects a request for the app version, the app decides from the config / Opening the store without a link: the Update button is there only when the platform's storeUrl is set
- Keywords: 점검 모드, 점검 화면, 기능 스위치, 기능 플래그, 강제 업데이트, 최소 버전, 업데이트 안내, 재배포 없이 끄기, 킬 스위치 / maintenance mode, force update, minimum version, update prompt, feature flag, feature toggle, kill switch, remote config, package_info_plus

### `iap` — In-app purchase through the App Store and Google Play: the server's product list as the store prices it, buy and restore with the server's account token, every purchase checked by the server before anything opens or finishes, products bought once and kept (never consumed on Android) with the account's entitlements read from the server, left-over purchases at start, a web checkout address opened in the outside browser (only when the server's channel has the web), and the lookup that tells a person to cancel a store subscription before deleting the account. No screens.

- Where: `skeleton_iap` (`packages/iap`) · package
- How to take it: `--packages iap`
- Needs: `api-client`
- Backend: modules `payment` · `payment-iap` · one of `payment-appstore` | `payment-googleplay` · more when present `auth-web-handoff` · `payment-jdbc` · paths `/api/v1/payments/iap` · `/api/v1/payments/subscriptions`
- Backend docs (kotlin-skeleton): `docs/modules/payment-iap.md` · `docs/modules/payment-appstore.md` · `docs/modules/payment-googleplay.md` · `docs/modules/auth-web-handoff.md` · `docs/payment-http-contract.md`
- Docs: `packages/iap/README.md`
- Web twin (react-skeleton): —
- Not for: Creating products or store accounts: the project registers them in App Store Connect and Play Console / Card payment inside the app (WebView): the web checkout opens the outside browser / Refunds, family sharing, offer codes: not built
- Keywords: 인앱결제, 앱 결제, 구독, 구매 복원, 앱스토어, 구글 플레이, 스토어 구독 해지 / in-app purchase, iap, subscription, restore purchases, app store, google play, web checkout

### `storage` — Photo upload straight to the storage with a presigned address: presign, PUT with progress and cancel (no app token sent to the storage host), complete so the server checks the bytes; the app's own file rules (none by default), a photo field over image_picker and a widget that draws a stored picture from its address and one that plays an animated image as a silent looping video (still picture when there is none or it fails).

- Where: `skeleton_storage` (`packages/storage`) · package
- How to take it: `--packages storage`
- Needs: `api-client`
- Backend: modules `storage` · `storage-s3` · more when present `storage-image` · paths `/api/v1/storage`
- Backend docs (kotlin-skeleton): `docs/modules/storage.md` · `docs/modules/storage-s3.md` · `docs/modules/storage-image.md`
- Docs: `packages/storage/README.md`
- Web twin (react-skeleton): `storage`
- Not for: Large files and video: a photo goes in one PUT; a video goes in parts through video / Camera capture, cropping, reordering photos / Guest uploads (the guest presign path)
- Keywords: 사진 올리기, 이미지 업로드, 첨부, 프리사인, 사진 고르기 / photo upload, image upload, attachment, presigned url, image picker

### `video` — Video upload straight to the storage in parts (start, signed part PUTs three at a time with retries, resume, complete with the ETags), the video calls of the server (status, playback grant, remove) and the choice of the playlist to play (the compat tier first for a big original, one renewal of an ended grant). No screens.

- Where: `skeleton_video` (`packages/video`) · package
- How to take it: `--packages video`
- Needs: `api-client`
- Backend: modules `video` · `video-jdbc` · paths `/api/v1/videos`
- Backend docs (kotlin-skeleton): `docs/modules/video.md` · `docs/modules/video-jdbc.md`
- Docs: `packages/video/README.md`
- Web twin (react-skeleton): `video`
- Not for: A player widget: the app draws one over video_player / Resume after the app is closed (the caller keeps the session) / Poster swap, quality ladder, animated lane
- Keywords: 영상 올리기, 동영상, 멀티파트, 이어 올리기, HLS 재생 / video upload, multipart upload, resume upload, hls playback

### `ads` — Google AdMob: Google's consent flow (UMP) before the SDK starts, one anchored adaptive banner that stays empty until ads may be asked for, an interstitial kept loaded with a minimum interval between shows (also after the start), a switch (adsRemovedProvider) that turns the banner and interstitial off for a person who paid, a rewarded ad whose reward the app reads only for a non-currency gain (a server credit goes through the server-side verification callback of the ads-admob module), a button to change the ad consent where Google's policy asks for one, and ad unit ids that are Google's test units everywhere except a release build. The AdMob SDK sits behind a boundary with a test fake. A backend is needed only for server-side reward verification.

- Where: `skeleton_ads` (`packages/ads`) · package
- How to take it: `--packages ads`
- Needs: —
- Backend: more when present `ads-admob` · paths `/api/v1/ads/admob`
- Backend docs (kotlin-skeleton): `docs/modules/ads-admob.md`
- Docs: `packages/ads/README.md`
- Web twin (react-skeleton): —
- Not for: App-open, native and rewarded-interstitial ads, and mediation: banner, interstitial and rewarded are built / Selling the ad removal: the app overrides adsRemovedProvider with what its server says (the starter does it when ads and iap are both picked) / Removing ads by sign-in level / Crediting a server balance from the app: the reward is shown to the person, a server credit comes only from the server-side verification callback / Child-directed or rating-capped requests: the app sets RequestConfiguration itself / Creating the AdMob account, the consent messages in its console, app-ads.txt or the Play ads declaration (a checklist in the README)
- Keywords: 광고, 배너 광고, 전면 광고, 보상형 광고, 애드몹, 구글 광고, 광고 동의, 수익화 / ads, admob, banner ad, interstitial ad, rewarded ad, google mobile ads, ump, consent, monetization

### `audio` — Background music and sound effects for an app such as a game or a serial: each is switched on or off and has a volume from 0 to 1, kept on the device across restarts; a settings section (switch and slider for each, with Korean labels; an app without effects leaves their row out with showSfx: false); music that is an asset or a file on the device (a downloaded track) and either loops one track or plays a playlist in the order given (the next track starts when one ends, skip to the next, a track that fails is skipped, the app can read which track plays to show its name), changes track with a short fade, pauses when the app goes to the background and goes on when it returns; effects that overlap. Nothing reaches the player while a sound is off or at volume 0. The player (audioplayers) sits behind a boundary with a test fake. iOS plays as ambient: it follows the silent switch and mixes with other apps' music. The sound files are the app's; the starter picks only the settings section and plays nothing.

- Where: `skeleton_audio` (`packages/audio`) · package
- How to take it: `--packages audio`
- Needs: `ui`
- Backend: none (Flutter only)
- Docs: `packages/audio/README.md`
- Web twin (react-skeleton): —
- Not for: The sound files: the app adds them as assets / Ducking or stopping the music when another app plays: the music mixes with it (README says why and how to change it) / Playing in the background (a music player): the music pauses with the app / Shuffling or editing a playlist: the app passes the order it wants / Voice, recording, streaming from a URL, lock-screen controls, or positional sound
- Keywords: 소리, 배경음, 재생 목록, 플레이리스트, 효과음, 사운드, 볼륨, 음소거, 소리 설정, 게임 음악 / audio, sound, bgm, background music, playlist, device file, sound effects, sfx, volume, mute, audioplayers

### `i18n` — Language choice for the app: the saved pick (kept on the device), then the device language, then Korean; a language menu that shows each language in its own name; and a check that the ko and en ARB files have the same keys and placeholders. The texts are the app's (ARB files and gen_l10n); packages take theirs as Labels and some ship a Korean set.

- Where: `skeleton_i18n` (`packages/i18n`) · package
- How to take it: `--packages i18n`
- Needs: —
- Backend: none (Flutter only)
- Docs: `packages/i18n/README.md`
- Web twin (react-skeleton): `i18n`
- Not for: Translating for you: the ARB files are the project's / Dates and numbers: intl (DateFormat, NumberFormat) with the chosen locale / The account's server locale: the pick is kept on the device only
- Keywords: 다국어, 번역, 언어 전환, 한국어 영어, 국제화, 로케일, 언어 메뉴 / i18n, localization, translation, locale, language menu, arb, gen_l10n

### `social-login` — Sign in with a social provider's app SDK token, core only: the provider interface, the nonce, the server call (POST /auth/social/{provider}/token), link and re-authentication tokens for settings, the controller that signs the session in only after the server accepted the token, and which providers to show (GET /auth/methods). The provider SDKs are the social-login-* packages. No screens.

- Where: `skeleton_social_login` (`packages/social_login`) · package
- How to take it: `--packages social-login`
- Needs: `api-client` · `auth`
- Backend: modules `auth-social` · one of `auth-social-google` | `auth-social-apple` | `auth-social-kakao` | `auth-social-naver` · paths `/api/v1/auth/social` · `/api/v1/account/identities/social`
- Backend docs (kotlin-skeleton): `docs/modules/auth-social.md` · `docs/account-http-contract.md`
- Docs: `packages/social_login/README.md`
- Web twin (react-skeleton): `social-login`
- Not for: A provider's SDK: take the social-login-google, -apple, -kakao or -naver package / Browser (code flow) sign-in: that is the web twin / Button looks: the app draws them (each provider has a design guide)
- Keywords: 소셜 로그인, 간편 로그인, 계정 연결, 소셜 계정 연결, 소셜 탈퇴 / social login, social sign-in, oauth, id token, link account, app sdk token

### `social-login-google` — Google sign-in for the social login core (google_sign_in 7): returns the ID token for the web client id the server checks.

- Where: `skeleton_social_login_google` (`packages/social_login_google`) · package
- How to take it: `--packages social-login-google`
- Needs: `social-login`
- Backend: modules `auth-social-google` · paths `/api/v1/auth/social/google`
- Backend docs (kotlin-skeleton): `docs/modules/auth-social-google.md`
- Docs: `packages/social_login_google/README.md`
- Web twin (react-skeleton): —
- Not for: Registering the client ids and the package name with SHA-1 in the Google Cloud console: the project does it / Sending a nonce: google_sign_in 7 takes one only once per run
- Keywords: 구글 로그인 / google sign-in, google login

### `social-login-apple` — Sign in with Apple for the social login core (sign_in_with_apple 8, iOS app only): the ID token with a hashed nonce, the name from the first sign-in, and the token revoke the App Store asks for before an account is deleted.

- Where: `skeleton_social_login_apple` (`packages/social_login_apple`) · package
- How to take it: `--packages social-login-apple`
- Needs: `api-client` · `social-login`
- Backend: modules `auth-social-apple` · paths `/api/v1/auth/social/apple`
- Backend docs (kotlin-skeleton): `docs/modules/auth-social-apple.md`
- Docs: `packages/social_login_apple/README.md`
- Web twin (react-skeleton): —
- Not for: Android and web Apple sign-in: a later step (Services ID and callback) / The Sign in with Apple capability and the relay-mail domain: the project registers them with Apple
- Keywords: 애플 로그인, 애플로 로그인, 애플 탈퇴 철회 / sign in with apple, apple login, apple revoke

### `social-login-kakao` — Kakao sign-in for the social login core (kakao_flutter_sdk_user 2): through KakaoTalk when installed, else the Kakao account page; returns the access token.

- Where: `skeleton_social_login_kakao` (`packages/social_login_kakao`) · package
- How to take it: `--packages social-login-kakao`
- Needs: `social-login`
- Backend: modules `auth-social-kakao` · paths `/api/v1/auth/social/kakao`
- Backend docs (kotlin-skeleton): `docs/modules/auth-social-kakao.md`
- Docs: `packages/social_login_kakao/README.md`
- Web twin (react-skeleton): —
- Not for: KakaoSdk.init and the platform files (URL scheme, Android intent filter): the app does them, the README lists them / The Kakao logo: the repo ships none, see Kakao's design guide
- Keywords: 카카오 로그인, 카카오톡 로그인 / kakao login, kakaotalk login

### `social-login-naver` — Naver sign-in for the social login core (flutter_naver_login 2.1): returns the access token the server checks with Naver's profile API. The Naver SDK puts its client secret in the app.

- Where: `skeleton_social_login_naver` (`packages/social_login_naver`) · package
- How to take it: `--packages social-login-naver`
- Needs: `social-login`
- Backend: modules `auth-social-naver` · paths `/api/v1/auth/social/naver`
- Backend docs (kotlin-skeleton): `docs/modules/auth-social-naver.md`
- Docs: `packages/social_login_naver/README.md`
- Web twin (react-skeleton): —
- Not for: A check that the token was issued to this app: Naver offers none we found, the README says what that means / The platform files (meta-data, FlutterFragmentActivity, Nid keys, handleURL): the app does them / The Naver logo: the repo ships none, see Naver's design guide
- Keywords: 네이버 로그인 / naver login

### `ui` — The web's colors and sizes as generated Dart tokens, light and dark Material 3 themes that follow the system, and the basic screen parts: button, confirm dialog, empty, error, offline and loading states, settings rows, form page.

- Where: `skeleton_ui` (`packages/ui`) · package
- How to take it: in every project
- Needs: —
- Backend: none (Flutter only)
- Docs: `packages/ui/README.md`
- Web twin (react-skeleton): `ui` · `theme` · `tokens`
- Not for: A full component library: beyond the basic screen parts, Material widgets are used as they are / A stored theme switch: the theme follows the system
- Keywords: 테마, 다크 모드, 디자인 토큰, 색, 브랜드 색, 로딩, 에러 화면, 버튼, 확인 창, 빈 화면, 오프라인 화면, 설정 화면 / theme, dark mode, design tokens, colors, brand color, loading view, error view, button, confirm dialog, empty state, offline, settings row, form page

### `app-starter` — The starter app: sign up with consents, verify email, sign in, reset the password, see who you are (GET /auth/me), delete the account, sign out, agree again when a document changes, restore the session on start. It becomes the new project's app; with storage: profile picture on the account screen; with i18n: the saved language and a language menu; with social-login-*: the sign-in buttons of the picked providers and their native settings; every text is in ARB files (Korean and English); the default screens of board (with photos when storage is picked too), notifications (and the realtime stream), push, and iap come along only when those packages are picked.

- Where: `starter` (`apps/starter`) · app
- How to take it: in every project
- Needs: `api-client` · `auth` · `error-report` · `legal` · `ui`
- Backend: modules `auth` · `auth-session` · `account` · `legal` · `platform` · paths `/api/v1/auth` · `/api/v1/account` · `/api/v1/legal`
- Backend docs (kotlin-skeleton): `docs/account-http-contract.md` · `docs/legal-http-contract.md`
- Docs: `apps/starter/README.md`
- Web twin (react-skeleton): `app-starter`
- Not for: Anything beyond sign-in: delete what you do not use, the starter is the minimum
- Keywords: 스타터, 시작 템플릿, 새 앱, 모바일 시작 / starter, boilerplate, new app, mobile start

### `app-sample` — The reference app: the starter's flows plus a board tab, a store tab (products, buy, restore, web checkout, my subscription, the cancel-in-the-store notice before account deletion), social sign-in buttons with linking in settings, a language menu (Korean and English, kept on the device), a notifications tab (inbox with an unread badge, realtime while in front, a push in front or a tapped push reading the inbox again), notification settings (push and promotional push consent) and a settings tab, wired the way a project would. Read it for wiring; a stamp removes it.

- Where: `sample` (`apps/sample`) · app
- How to take it: never stamped (reference app)
- Needs: `ads` · `api-client` · `auth` · `board` · `i18n` · `iap` · `inquiry` · `legal` · `moderation` · `notifications` · `push` · `realtime` · `social-login` · `social-login-apple` · `social-login-google` · `social-login-kakao` · `social-login-naver` · `storage` · `ui`
- Backend: modules `auth` · `auth-session` · `account` · `legal` · `board` · `moderation` · `user-block` · `inquiry` · `notification` · `notification-jdbc` · `notification-sse` · `notification-push` · `notification-push-legal` · `notification-fcm` · `payment` · `payment-iap` · `storage` · `storage-s3` · `platform` · `auth-social` · `auth-social-google` · `auth-social-apple` · `auth-social-kakao` · `auth-social-naver` · one of `payment-appstore` | `payment-googleplay` · more when present `author-profile` · `idempotency` · `auth-web-handoff` · `storage-image` · paths `/api/v1/auth` · `/api/v1/account` · `/api/v1/legal` · `/api/v1/boards` · `/api/v1/reports` · `/api/v1/blocks` · `/api/v1/inquiries` · `/api/v1/push` · `/api/v1/notifications` · `/api/v1/payments/iap` · `/api/v1/payments/subscriptions` · `/api/v1/storage`
- Backend docs (kotlin-skeleton): `docs/sample.md`
- Docs: `apps/sample/README.md`
- Web twin (react-skeleton): `app-sample`
- Not for: A base to build on: start from the starter and copy what you need from here
- Keywords: 샘플 앱, 참조 앱, 연결 예시 / sample app, reference app, wiring example

