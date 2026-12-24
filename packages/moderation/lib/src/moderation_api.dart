import 'package:skeleton_api_client/skeleton_api_client.dart';

/// What is reported, or whose author is blocked: the `kind` a server module
/// answers for (`board.post`, `board.comment`) and the id of the thing. The
/// author is not named: the server finds them.
class ModerationTarget {
  const ModerationTarget(this.kind, this.id);

  final String kind;
  final String id;
}

/// The reasons the server takes; the name goes out as it is.
enum ReportReason { spam, abuse, sexual, violence, privacy, other }

abstract final class ModerationLimits {
  /// Of the note of a report, in UTF-16 units as the server counts them.
  static const noteMax = 500;
}

abstract final class ModerationErrorCodes {
  static const selfReport = 'MODERATION.SELF_REPORT';
  static const selfBlock = 'USER_BLOCK.SELF_BLOCK';

  /// A guest or somebody who left: there is no account to block.
  static const noAuthor = 'USER_BLOCK.NO_AUTHOR';
  static const blockLimit = 'USER_BLOCK.LIMIT_REACHED';

  /// A server may take nothing from an account that has no email address or no
  /// login id yet (the gates of the sample server).
  static const emailRequired = 'ACCOUNT.EMAIL_REQUIRED';
  static const loginIdRequired = 'ACCOUNT.LOGIN_ID_REQUIRED';
}

/// Why a call did not go through, as far as the person needs to know.
enum ModerationProblem {
  own,

  /// Deleted meanwhile, or the server has the feature off.
  gone,
  noAuthor,
  blockLimit,
  tooMany,
  emailRequired,
  loginIdRequired,
  offline,
  other;

  /// The same call may go through on another try.
  bool get retryable => this == offline || this == other;
}

ModerationProblem moderationProblem(Object error) {
  if (error is! ApiRequestError) return ModerationProblem.other;
  return switch (error.code) {
    ModerationErrorCodes.selfReport ||
    ModerationErrorCodes.selfBlock => ModerationProblem.own,
    ModerationErrorCodes.noAuthor => ModerationProblem.noAuthor,
    ModerationErrorCodes.blockLimit => ModerationProblem.blockLimit,
    ModerationErrorCodes.emailRequired => ModerationProblem.emailRequired,
    ModerationErrorCodes.loginIdRequired => ModerationProblem.loginIdRequired,
    ClientErrorCodes.networkError => ModerationProblem.offline,
    _ => switch (error.status) {
      404 => ModerationProblem.gone,
      429 => ModerationProblem.tooMany,
      _ => ModerationProblem.other,
    },
  };
}

/// A row of my block list. [id] is of the block, not of the person.
class BlockedUser {
  const BlockedUser({
    required this.id,
    required this.name,
    required this.tag,
    required this.createdAt,
  });

  factory BlockedUser.fromJson(Map<String, Object?> json) => BlockedUser(
    id: json['id']! as String,
    name: json['displayName'] as String?,
    tag: json['tag'] as String?,
    createdAt: DateTime.parse(json['createdAt']! as String),
  );

  final String id;

  /// Null when the person has no name any more.
  final String? name;
  final String? tag;
  final DateTime createdAt;
}

/// The `moderation` (reports) and `user-block` calls. All of them need a
/// signed-in account.
class ModerationApi {
  ModerationApi(
    this._client, {
    this.reportsPath = '/reports',
    this.blocksPath = '/blocks',
  });

  final ApiClient _client;
  final String reportsPath;
  final String blocksPath;

  /// Reporting the same thing again is fine: the server keeps the first.
  Future<void> report(
    ModerationTarget target, {
    required ReportReason reason,
    String note = '',
  }) {
    final words = note.trim();
    return _client.noContent(
      reportsPath,
      method: 'POST',
      json: {
        'kind': target.kind,
        'id': target.id,
        'reason': reason.name,
        if (words.isNotEmpty) 'note': words,
      },
    );
  }

  /// Blocks the author of [target]. Blocking somebody again is fine.
  Future<BlockedUser> block(ModerationTarget target) => _client.value(
    blocksPath,
    method: 'POST',
    json: {'kind': target.kind, 'id': target.id},
    decode: BlockedUser.fromJson,
  );

  /// The people I blocked, newest first.
  Future<Page<BlockedUser>> blocked({int page = 0, int size = 20}) =>
      _client.page(
        blocksPath,
        query: {'page': page, 'size': size},
        decode: BlockedUser.fromJson,
      );

  /// Takes a block back by its [BlockedUser.id].
  Future<void> unblock(String id) => _client.noContent(
    '$blocksPath/${Uri.encodeComponent(id)}',
    method: 'DELETE',
  );
}
