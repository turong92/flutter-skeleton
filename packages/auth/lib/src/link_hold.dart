import 'dart:async';

import 'package:go_router/go_router.dart';

/// Remembers the link the app was opened with while other pages stand before
/// it (the splash, a welcome page, the login), and goes there once the way is
/// free. Without it the redirect to the splash loses the link and the person
/// lands on the home page.
///
/// ```dart
/// final link = LinkHold(
///   isLink: (uri) => uri.path.startsWith('/posts/'),
///   homePath: '/me',
///   waitPaths: {'/splash', '/login', '/sign-up', '/verify'},
/// );
/// GoRouter(redirect: link.wrap(authRedirect(ref)), ...);
/// ```
///
/// A link is held only until it was shown once: signing out on that page does
/// not bring the next person back to it. Going to a page that is not one of
/// [waitPaths] forgets it, so name every page on the way in: with a sign-up
/// also `/sign-up` and `/verify`. When a session can end on one of them (a
/// consent page), call [forget] as it goes from signed in to signed out.
/// The `#fragment` of a link is not kept, and with an asynchronous redirect a
/// navigation that overlaps the first one can lose the link (home instead).
class LinkHold {
  LinkHold({
    required this.isLink,
    required this.homePath,
    required this.waitPaths,
  });

  /// The addresses that are opened from outside (the App Links paths).
  final bool Function(Uri uri) isLink;

  /// Where the redirects end when nothing is held.
  final String homePath;

  /// The pages that may stand between a link and its page.
  final Set<String> waitPaths;

  String? _held;

  /// The links that were open since the last waiting page; more than one when
  /// pages are pushed over each other.
  final _shown = <String>{};

  /// The app's own redirect, with the link put in the place of [homePath].
  GoRouterRedirect wrap(GoRouterRedirect inner) => (context, state) {
    final target = inner(context, state);
    return target is Future<String?>
        ? target.then((path) => resolve(state.uri, path))
        : resolve(state.uri, target);
  };

  /// [target] is what the app's own redirect answered for [uri] (null = stay).
  String? resolve(Uri uri, String? target) {
    if (isLink(uri)) {
      final link = _inApp(uri);
      if (target == null) {
        _held = null;
        _shown.add(link);
      } else if (Uri.parse(target).path == homePath) {
        // the app turned the link away: bringing it back would never end
        _held = null;
      } else if (!_shown.contains(link)) {
        _held = link;
      }
      return target;
    }
    final waiting = waitPaths.contains(uri.path);
    if (waiting) _shown.clear();
    if (_held != null && (target ?? uri.path) == homePath) {
      final link = _held;
      _held = null;
      return link;
    }
    if (!waiting) _held = null;
    return target;
  }

  /// Call it before leaving for [homePath] from `GoRouter.onException`.
  void forget() => _held = null;

  static String _inApp(Uri uri) =>
      uri.hasQuery ? '${uri.path}?${uri.query}' : uri.path;
}
