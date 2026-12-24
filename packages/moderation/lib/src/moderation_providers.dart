import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeleton_api_client/skeleton_api_client.dart';

import 'moderation_api.dart';

/// The app overrides this with the one `ApiClient` it uses for everything:
/// `moderationApiProvider.overrideWith((ref) => ModerationApi(ref.watch(apiClientProvider)))`.
final moderationApiProvider = Provider<ModerationApi>(
  (ref) => throw UnimplementedError(
    'Override moderationApiProvider with a ModerationApi built on the app\'s '
    'ApiClient',
  ),
);

/// The id of the signed-in account, null when signed out. The app overrides
/// it: the package does not know `auth`. The block list is keyed by it, so
/// another account never sees the one of the person before.
final moderationAccountProvider = Provider<String?>(
  (ref) => throw UnimplementedError(
    'Override moderationAccountProvider with the signed-in account id',
  ),
);

/// Pages loaded so far.
class BlockedUsersState {
  const BlockedUsersState({
    required this.items,
    required this.hasNext,
    this.loadingMore = false,
    this.loadMoreFailed = false,
  });

  final List<BlockedUser> items;
  final bool hasNext;
  final bool loadingMore;
  final bool loadMoreFailed;
}

class BlockedUsersNotifier extends AsyncNotifier<BlockedUsersState> {
  // The account is the family key: nothing of another account is kept.
  BlockedUsersNotifier(this.account);

  final String account;

  static const _size = 20;

  /// A row was taken away since the last page was asked for.
  var _taken = false;

  @override
  Future<BlockedUsersState> build() async {
    final page = await ref.read(moderationApiProvider).blocked(size: _size);
    return BlockedUsersState(
      items: page.items,
      hasNext: page.pagination.hasNext,
    );
  }

  Future<void> loadMore() async {
    final before = state.value;
    if (before == null || !before.hasNext || before.loadingMore) return;
    // The list may be read again (or dropped) while the page is on its way;
    // this ref is the one of the build that asked for it.
    final mine = ref;
    state = AsyncData(
      BlockedUsersState(items: before.items, hasNext: true, loadingMore: true),
    );
    try {
      Page<BlockedUser> page;
      do {
        _taken = false;
        // From the number of rows, not a page counter: a row that was taken
        // away moves the ones after it to an earlier page. For the same reason
        // the page is asked for again when that happened on its way.
        page = await ref
            .read(moderationApiProvider)
            .blocked(page: state.value!.items.length ~/ _size, size: _size);
        if (!mine.mounted) return;
      } while (_taken);
      final items = state.value!.items;
      final seen = {for (final item in items) item.id};
      state = AsyncData(
        BlockedUsersState(
          items: [
            ...items,
            for (final item in page.items)
              if (seen.add(item.id)) item,
          ],
          hasNext: page.pagination.hasNext,
        ),
      );
    } on ApiRequestError {
      if (!mine.mounted) return;
      state = AsyncData(
        BlockedUsersState(
          items: state.value!.items,
          hasNext: true,
          loadMoreFailed: true,
        ),
      );
    }
  }

  /// The block was taken back: its row goes, the rest stays where it is.
  void removed(String id) {
    final before = state.value;
    if (before == null) return;
    _taken = true;
    final items = [
      for (final item in before.items)
        if (item.id != id) item,
    ];
    if (items.isEmpty && before.hasNext) {
      ref.invalidateSelf();
      return;
    }
    state = AsyncData(
      BlockedUsersState(
        items: items,
        hasNext: before.hasNext,
        loadingMore: before.loadingMore,
        loadMoreFailed: before.loadMoreFailed,
      ),
    );
  }
}

/// The people one account blocked, page by page.
final blockedUsersProvider = AsyncNotifierProvider.autoDispose
    .family<BlockedUsersNotifier, BlockedUsersState, String>(
      BlockedUsersNotifier.new,
      retry: (_, _) => null,
    );
