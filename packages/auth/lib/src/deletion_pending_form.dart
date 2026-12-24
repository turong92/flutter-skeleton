import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeleton_api_client/skeleton_api_client.dart';

import 'account_models.dart';
import 'auth_session.dart';
import 'form_parts.dart';

/// The texts of [DeletionPendingForm] (defaults are English).
class DeletionPendingLabels {
  const DeletionPendingLabels({
    this.scheduled = _defaultScheduled,
    this.scheduledNoDate = _defaultScheduledNoDate,
    this.cancel = 'Cancel the deletion',
    this.keep = 'Keep it deleted',
    this.back = 'Back to sign in',
    this.noRestore =
        'The deletion cannot be cancelled here. Contact support if you want '
        'the account back.',
    this.expired = 'That took too long. Sign in again to cancel the deletion.',
    this.networkError = 'Cannot reach the server. Check your connection.',
    this.genericError = 'Something went wrong. Please try again.',
  });

  /// Korean texts, in the polite 해요 style.
  const DeletionPendingLabels.ko()
    : this(
        scheduled: _koScheduled,
        scheduledNoDate: _koScheduledNoDate,
        cancel: '삭제 취소하기',
        keep: '삭제된 채로 두기',
        back: '로그인으로 돌아가기',
        noRestore: '여기서는 삭제를 취소할 수 없어요. 계정을 되찾으려면 고객센터에 문의해 주세요.',
        expired: '시간이 너무 지났어요. 다시 로그인해서 삭제를 취소해 주세요.',
        networkError: '연결할 수 없어요. 인터넷 연결을 확인해 주세요.',
        genericError: '문제가 생겼어요. 다시 시도해 주세요.',
      );

  /// The offer, with the day the account goes.
  final String Function(String date) scheduled;

  /// The offer when the server did not say the day.
  final String Function() scheduledNoDate;
  final String cancel;
  final String keep;
  final String back;

  /// The server did not give a restore token (`deletion.self-restore` off).
  final String noRestore;

  /// `410 ACCOUNT.TOKEN_INVALID`: the token died (15 minutes by default).
  final String expired;
  final String networkError;
  final String genericError;
}

String _defaultScheduled(String date) =>
    'This account is scheduled for deletion on $date. Cancel the deletion '
    'and keep using it?';
String _defaultScheduledNoDate() =>
    'This account is scheduled for deletion. Cancel the deletion and keep '
    'using it?';
String _koScheduled(String date) => '이 계정은 $date에 삭제될 예정이에요. 삭제를 취소하고 계속 쓸까요?';
String _koScheduledNoDate() => '이 계정은 삭제될 예정이에요. 삭제를 취소하고 계속 쓸까요?';

/// The offer to cancel a deletion that follows `403
/// AUTH.ACCOUNT_DELETION_PENDING` on a sign-in with any method. It reads
/// [pendingDeletionProvider] (set by `AuthSession.login` and by the social
/// sign-in); without one it shows nothing.
///
/// "Cancel the deletion" (`POST /account/delete/cancel`) is a sign-in: the
/// session starts and the router's redirect leaves. When the person says no or
/// the token is dead the offer is dropped and [onLeave] runs. The form does not
/// navigate. The token lives in memory only: it is not in a route, a
/// log or a message.
class DeletionPendingForm extends ConsumerStatefulWidget {
  const DeletionPendingForm({
    super.key,
    this.onLeave,
    this.formatDate = _isoDate,
    this.labels = const DeletionPendingLabels(),
  });

  /// Runs after the offer was dropped (no, or the token is dead). An app that
  /// sends everyone to sign-in while no offer is held needs nothing here.
  final VoidCallback? onLeave;

  /// How the erase date reads; the default is `2026-12-05` in local time.
  final String Function(DateTime date) formatDate;
  final DeletionPendingLabels labels;

  static String _isoDate(DateTime date) {
    final local = date.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)}';
  }

  @override
  ConsumerState<DeletionPendingForm> createState() =>
      _DeletionPendingFormState();
}

class _DeletionPendingFormState extends ConsumerState<DeletionPendingForm> {
  var _busy = false;
  var _expired = false;
  String? _error;

  Future<void> _cancel() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(authSessionProvider.notifier).cancelDeletion();
    } catch (e) {
      if (!mounted) return;
      final labels = widget.labels;
      if (e is ApiRequestError && e.code == AccountErrorCodes.tokenInvalid) {
        ref.read(pendingDeletionProvider.notifier).clear();
        setState(() => _expired = true);
      } else {
        setState(
          () => _error =
              e is ApiRequestError && e.code == ClientErrorCodes.networkError
              ? labels.networkError
              : labels.genericError,
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _leave() {
    ref.read(pendingDeletionProvider.notifier).clear();
    widget.onLeave?.call();
  }

  @override
  Widget build(BuildContext context) {
    final labels = widget.labels;
    final pending = ref.watch(pendingDeletionProvider);
    final back = OutlinedButton(onPressed: _leave, child: Text(labels.back));
    if (_expired) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [Text(labels.expired), const SizedBox(height: 16), back],
      );
    }
    if (pending == null) return const SizedBox.shrink();
    final date = pending.purgeAfter;
    if (pending.restoreToken == null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [Text(labels.noRestore), const SizedBox(height: 16), back],
      );
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          date == null
              ? labels.scheduledNoDate()
              : labels.scheduled(widget.formatDate(date)),
        ),
        if (_error != null) ErrorText(_error!),
        const SizedBox(height: 16),
        SubmitButton(label: labels.cancel, busy: _busy, onPressed: _cancel),
        const SizedBox(height: 8),
        OutlinedButton(
          onPressed: _busy ? null : _leave,
          child: Text(labels.keep),
        ),
      ],
    );
  }
}
