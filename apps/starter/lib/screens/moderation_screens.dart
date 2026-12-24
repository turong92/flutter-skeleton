// #file board moderation
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:skeleton_board/skeleton_board.dart';
import 'package:skeleton_moderation/skeleton_moderation.dart';

import '../l10n/l10n.dart';

/// Report and block on a post or a comment of the board. Without [comment] it
/// is about the post.
class BoardModerationMenu extends StatelessWidget {
  const BoardModerationMenu({super.key, required this.post, this.comment});

  final PostDetail post;
  final Comment? comment;

  @override
  Widget build(BuildContext context) {
    final comment = this.comment;
    final author = comment?.author ?? post.author;
    // Not `ref`: the answer may come after the post was left.
    final container = ProviderScope.containerOf(context, listen: false);
    return ModerationMenu(
      labels: context.byLocale(
        const ModerationLabels.ko(),
        const ModerationLabels(),
      ),
      target: comment == null
          ? ModerationTarget('board.post', '${post.id}')
          : ModerationTarget('board.comment', '${comment.id}'),
      canBlock: !author.guest && !author.deleted,
      onSignIn: () => context.go('/login'),
      onBlocked: () {
        _readBoardAgain(container);
        // The post itself is gone for the reader when its author is.
        // Only from the post: a page may have been opened over it meanwhile.
        if (author.id == post.author.id &&
            context.mounted &&
            GoRouter.of(context).state.uri.path == '/board/${post.id}') {
          context.pop();
        }
      },
    );
  }
}

/// `/settings/blocked`: the people I blocked, with a way to take it back.
class BlockedUsersScreen extends StatelessWidget {
  const BlockedUsersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final container = ProviderScope.containerOf(context, listen: false);
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.blockedUsersTitle)),
      body: SafeArea(
        child: BlockedUsersView(
          labels: context.byLocale(
            const ModerationLabels.ko(),
            const ModerationLabels(),
          ),
          onUnblocked: () => _readBoardAgain(container),
        ),
      ),
    );
  }
}

/// The server leaves out what blocked people wrote, so the lists are read
/// again after a change.
void _readBoardAgain(ProviderContainer container) {
  container
    ..invalidate(boardPostListProvider)
    ..invalidate(boardCommentsProvider);
}
