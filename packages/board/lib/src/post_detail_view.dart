import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'board_labels.dart';
import 'board_parts.dart';
import 'board_providers.dart';
import 'comment_composer.dart';
import 'comment_thread.dart';
import 'models.dart';
import 'reaction_bar.dart';

/// One post with its reactions and comment threads, and the comment box.
///
/// Opening it reads the post once (the server counts a view). A reaction on
/// the post puts the server's answer in place; a comment or a reaction on a
/// comment reads the comment list again. Neither reads the post again.
/// Navigation is the app's: [onEdit] (my post only) gets the post, [onDeleted]
/// is called after the delete went through.
class PostDetailView extends ConsumerStatefulWidget {
  const PostDetailView({
    super.key,
    required this.board,
    required this.postId,
    required this.onEdit,
    required this.onDeleted,
    this.labels = const BoardLabels(),
    this.reactionStyles = defaultBoardReactionStyles,
    this.attachmentBuilder,
    this.postActions,
    this.commentActions,
  });

  final String board;
  final int postId;

  /// Draws one photo of the post (the app uses `StoredImage` of
  /// `skeleton_storage`). Called per photo, in order, under the text; without
  /// it the post shows no photos.
  final Widget Function(BuildContext context, PostAttachment attachment)?
  attachmentBuilder;

  /// A small button next to the title of a post somebody else wrote, such as
  /// the report and block menu of `skeleton_moderation`. Not called for mine.
  final Widget Function(BuildContext context, PostDetail post)? postActions;

  /// The same next to the name on a comment somebody else wrote. Not called
  /// for one without a text (deleted, hidden, waiting, blocked).
  final Widget Function(BuildContext context, PostDetail post, Comment comment)?
  commentActions;
  final void Function(PostDetail post) onEdit;
  final VoidCallback onDeleted;
  final BoardLabels labels;

  /// Name and icon per reaction type code.
  final Map<String, BoardReactionStyle> reactionStyles;

  @override
  ConsumerState<PostDetailView> createState() => _PostDetailViewState();
}

class _PostDetailViewState extends ConsumerState<PostDetailView> {
  bool _busy = false;
  Comment? _replyTo;

  BoardLabels get labels => widget.labels;
  BoardPostRef get _ref => (board: widget.board, postId: widget.postId);

  /// One reaction or delete at a time; a failure is said in a snack bar.
  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) {
        showMessage(context, labels.errorText(e, labels.actionFailed));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _togglePostReaction(String type, {required bool picked}) =>
      _run(() async {
        final api = ref.read(boardApiProvider);
        final state = picked
            ? await api.removePostReaction(widget.board, widget.postId, type)
            : await api.reactToPost(widget.board, widget.postId, type);
        ref.read(boardPostProvider(_ref).notifier).setReactions(state);
      });

  Future<void> _toggleCommentReaction(
    Comment comment,
    String type, {
    required bool picked,
  }) => _run(() async {
    final api = ref.read(boardApiProvider);
    if (picked) {
      await api.removeCommentReaction(
        widget.board,
        widget.postId,
        comment.id,
        type,
      );
    } else {
      await api.reactToComment(widget.board, widget.postId, comment.id, type);
    }
    ref.invalidate(boardCommentsProvider(_ref));
  });

  /// True when the server took the edit, so the editor can close.
  Future<bool> _editComment(Comment comment, String body) async {
    var saved = false;
    await _run(() async {
      await ref
          .read(boardApiProvider)
          .updateComment(widget.board, widget.postId, comment.id, body: body);
      ref.invalidate(boardCommentsProvider(_ref));
      saved = true;
    });
    return saved;
  }

  Future<void> _deleteComment(Comment comment) async {
    if (!await confirmDelete(context, labels, labels.confirmDeleteComment)) {
      return;
    }
    await _run(() async {
      await ref
          .read(boardApiProvider)
          .deleteComment(widget.board, widget.postId, comment.id);
      ref.invalidate(boardCommentsProvider(_ref));
      // the list shows this post's comment count
      ref.invalidate(boardPostListProvider(widget.board));
    });
  }

  Future<void> _deletePost() async {
    if (!await confirmDelete(context, labels, labels.confirmDeletePost)) return;
    var deleted = false;
    await _run(() async {
      await ref.read(boardApiProvider).deletePost(widget.board, widget.postId);
      ref.invalidate(boardPostListProvider(widget.board));
      deleted = true;
    });
    if (deleted && mounted) widget.onDeleted();
  }

  /// The comments were read again: an answer to one that was deleted, hidden or
  /// blocked meanwhile would be refused. The words written so far stay.
  void _checkReplyTo(AsyncValue<PagedState<Comment>> comments) {
    final replyTo = _replyTo;
    final read = comments.value;
    if (replyTo == null || read == null) return;
    if (comments.isLoading || comments.hasError) return;
    final now = _find(read.items, replyTo.id);
    // Not there: gone, unless it may be on a page that is not read again yet.
    final answerable = now == null
        ? read.hasNext
        : now.status == CommentStatus.published && !now.blocked;
    if (!answerable) setState(() => _replyTo = null);
  }

  static Comment? _find(List<Comment> comments, int id) {
    for (final comment in comments) {
      if (comment.id == id) return comment;
      if (_find(comment.replies, id) case final reply?) return reply;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final post = ref.watch(boardPostProvider(_ref));
    return switch (post) {
      AsyncValue(:final value?) => _content(context, value),
      AsyncError() => LoadError(
        labels: labels,
        onRetry: () => ref.invalidate(boardPostProvider(_ref)),
      ),
      _ => const Center(child: CircularProgressIndicator()),
    };
  }

  Widget _content(BuildContext context, PostDetail post) {
    // Here, not in build: listening reads the comments, and a post that cannot
    // be read has none to ask for.
    ref.listen(boardCommentsProvider(_ref), (_, now) => _checkReplyTo(now));
    final theme = Theme.of(context);
    final config = ref.watch(boardConfigProvider).value;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      post.title,
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  if (widget.postActions case final draw? when !post.mine)
                    draw(context, post),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${labels.authorName(post.author)} · ${formatDate(post.createdAt)}',
                style: theme.textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              // plain text on purpose: no HTML, no Markdown
              Text(post.body),
              if (widget.attachmentBuilder case final draw?)
                for (final photo in post.photos)
                  Padding(
                    // by key: after an edit another photo must not reuse the
                    // state (a signed address) of the one that was here
                    key: ValueKey(photo.key),
                    padding: const EdgeInsets.only(top: 12),
                    child: draw(context, photo),
                  ),
              // 16 to look at: the buttons bring 8 (smallButtonStyle)
              const SizedBox(height: 8),
              if (config != null)
                ReactionBar(
                  keyPrefix: 'post-react',
                  types: config.reactionTypes,
                  styles: widget.reactionStyles,
                  state: post.reactions,
                  onToggle: _busy ? null : _togglePostReaction,
                ),
              if (post.mine)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Row(
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => widget.onEdit(post),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: Text(labels.edit),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _deletePost,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: Text(labels.delete),
                      ),
                    ],
                  ),
                ),
              const Divider(height: 32),
              CommentThreads(
                post: _ref,
                labels: labels,
                reactionStyles: widget.reactionStyles,
                reactionTypes: config?.reactionTypes ?? const [],
                maxDepth: config?.maxCommentDepth ?? 0,
                commentMaxLength: config?.commentMaxLength,
                busy: _busy,
                onReply: (c) => setState(() => _replyTo = c),
                onToggleReaction: _toggleCommentReaction,
                onEdit: _editComment,
                onDelete: _deleteComment,
                actions: switch (widget.commentActions) {
                  final draw? => (context, comment) => draw(
                    context,
                    post,
                    comment,
                  ),
                  null => null,
                },
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: CommentComposer(
            post: _ref,
            labels: labels,
            replyTo: _replyTo,
            onCancelReply: () => setState(() => _replyTo = null),
            onPosted: () => setState(() => _replyTo = null),
          ),
        ),
      ],
    );
  }
}
