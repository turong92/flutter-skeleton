import 'moderation_api.dart';

/// The texts of the report and block widgets. The package does not translate:
/// the app passes its own (defaults are English).
class ModerationLabels {
  const ModerationLabels({
    this.menu = 'More',
    this.report = 'Report',
    this.block = 'Block this person',
    this.reportTitle = 'Report',
    this.reason = 'What is wrong with it?',
    this.reasonSpam = 'Spam or advertising',
    this.reasonAbuse = 'Insults or harassment',
    this.reasonSexual = 'Sexual content',
    this.reasonViolence = 'Violence or danger',
    this.reasonPrivacy = 'Personal data',
    this.reasonOther = 'Other',
    this.reasonMissing = 'Choose a reason.',
    this.note = 'Anything to add? (optional)',
    this.noteCount = _count,
    this.noteTooLong = _tooLongEn,
    this.send = 'Send the report',
    this.close = 'Close',
    this.reported = 'We got your report',
    this.blockAfterReport = 'Block this person too? You will not see their posts and comments any more. You can undo it in the settings.',
    this.notNow = 'Not now',
    this.blockTitle = 'Block this person?',
    this.blockDescription = 'You will not see their posts and comments any more. They are not told, and you can undo it in the settings.',
    this.blockConfirm = 'Block',
    this.blocked = 'Blocked.',
    this.cancel = 'Cancel',
    this.working = 'Working',
    this.retry = 'Try again',
    this.empty = 'You have not blocked anyone',
    this.emptyDescription =
        'People you block on a post or a comment are listed here.',
    this.loadFailed = 'Could not load the list.',
    this.loading = 'Loading',
    this.loadMore = 'Load more',
    this.unknownUser = 'Unknown',
    this.blockedOn = _blockedOnEn,
    this.unblock = 'Unblock',
    this.unblockTitle = _unblockTitleEn,
    this.unblockDescription = 'You will see their posts and comments again.',
    this.errorOwn = 'This is your own.',
    this.errorGone = 'This is not there any more.',
    this.errorGoneAfterReport = 'This is no longer shown, so its author cannot be blocked from here. Use another post or comment of theirs.',
    this.errorNoAuthor =
        'This cannot be blocked: the author is a guest or has left.',
    this.errorBlockLimit =
        'You cannot block more people. Unblock someone in the settings first.',
    this.errorTooMany =
        'You have sent a lot of reports. Please try again a little later.',
    this.errorEmailRequired = 'Add an email address to your account first.',
    this.errorLoginIdRequired = 'Choose a login ID for your account first.',
    this.errorOffline = 'No connection. Check the network and try again.',
    this.errorOther = 'That did not work. Please try again.',
  });

  /// Korean texts, in the polite 해요 style.
  const ModerationLabels.ko()
    : this(
        menu: '더보기',
        report: '신고',
        block: '이 사람 차단',
        reportTitle: '신고',
        reason: '어떤 점이 문제인가요?',
        reasonSpam: '스팸·광고',
        reasonAbuse: '욕설·괴롭힘',
        reasonSexual: '음란물',
        reasonViolence: '폭력·위험',
        reasonPrivacy: '개인정보 노출',
        reasonOther: '기타',
        reasonMissing: '사유를 골라 주세요.',
        note: '덧붙일 말 (선택)',
        noteCount: _count,
        noteTooLong: _tooLongKo,
        send: '신고하기',
        close: '닫기',
        reported: '신고를 접수했어요',
        blockAfterReport:
            '이 사람도 차단할까요? 차단하면 이 사람의 글과 댓글이 보이지 않아요. 설정에서 풀 수 있어요.',
        notNow: '괜찮아요',
        blockTitle: '이 사람을 차단할까요?',
        blockDescription: '이 사람의 글과 댓글이 보이지 않아요. 상대에게는 알리지 않고, 설정에서 풀 수 있어요.',
        blockConfirm: '차단',
        blocked: '차단했어요.',
        cancel: '취소',
        working: '처리하는 중',
        retry: '다시 시도',
        empty: '차단한 사람이 없어요',
        emptyDescription: '글이나 댓글에서 차단한 사람이 여기에 보여요.',
        loadFailed: '목록을 불러오지 못했어요.',
        loading: '불러오는 중',
        loadMore: '더 보기',
        unknownUser: '알 수 없음',
        blockedOn: _blockedOnKo,
        unblock: '차단 풀기',
        unblockTitle: _unblockTitleKo,
        unblockDescription: '이 사람의 글과 댓글이 다시 보여요.',
        errorOwn: '내가 쓴 것이에요.',
        errorGone: '지금은 없는 글이나 댓글이에요.',
        errorGoneAfterReport:
            '지금은 볼 수 없는 글이나 댓글이라 여기서는 차단할 수 없어요. 이 사람의 다른 글이나 댓글에서 차단해 주세요.',
        errorNoAuthor: '비회원이거나 탈퇴한 사람이라 차단할 수 없어요.',
        errorBlockLimit: '더 차단할 수 없어요. 설정에서 다른 사람의 차단을 먼저 풀어 주세요.',
        errorTooMany: '신고가 너무 잦아요. 잠시 뒤에 다시 해 주세요.',
        errorEmailRequired: '먼저 계정에 이메일 주소를 추가해 주세요.',
        errorLoginIdRequired: '먼저 계정의 아이디를 정해 주세요.',
        errorOffline: '연결이 안 돼요. 네트워크를 확인하고 다시 시도해 주세요.',
        errorOther: '처리하지 못했어요. 다시 시도해 주세요.',
      );

  /// Read out for the menu button.
  final String menu;
  final String report;
  final String block;
  final String reportTitle;
  final String reason;
  final String reasonSpam;
  final String reasonAbuse;
  final String reasonSexual;
  final String reasonViolence;
  final String reasonPrivacy;
  final String reasonOther;
  final String reasonMissing;
  final String note;
  final String Function(int length, int max) noteCount;
  final String Function(int max) noteTooLong;
  final String send;
  final String close;

  /// The thanks after a report; also the title of the offer to block.
  final String reported;
  final String blockAfterReport;
  final String notNow;
  final String blockTitle;
  final String blockDescription;
  final String blockConfirm;
  final String blocked;
  final String cancel;

  /// Read out by a screen reader while a call runs.
  final String working;
  final String retry;
  final String empty;
  final String emptyDescription;
  final String loadFailed;
  final String loading;
  final String loadMore;

  /// A blocked person without a name any more.
  final String unknownUser;

  /// Under a name; the date is written for the language of the device.
  final String Function(String date) blockedOn;
  final String unblock;
  final String Function(String name) unblockTitle;
  final String unblockDescription;
  final String errorOwn;
  final String errorGone;

  /// Instead of [errorGone] when the block offered after a report finds the
  /// thing hidden or deleted.
  final String errorGoneAfterReport;
  final String errorNoAuthor;
  final String errorBlockLimit;
  final String errorTooMany;
  final String errorEmailRequired;
  final String errorLoginIdRequired;
  final String errorOffline;
  final String errorOther;

  String reasonText(ReportReason reason) => switch (reason) {
    ReportReason.spam => reasonSpam,
    ReportReason.abuse => reasonAbuse,
    ReportReason.sexual => reasonSexual,
    ReportReason.violence => reasonViolence,
    ReportReason.privacy => reasonPrivacy,
    ReportReason.other => reasonOther,
  };

  String problemText(ModerationProblem problem) => switch (problem) {
    ModerationProblem.own => errorOwn,
    ModerationProblem.gone => errorGone,
    ModerationProblem.noAuthor => errorNoAuthor,
    ModerationProblem.blockLimit => errorBlockLimit,
    ModerationProblem.tooMany => errorTooMany,
    ModerationProblem.emailRequired => errorEmailRequired,
    ModerationProblem.loginIdRequired => errorLoginIdRequired,
    ModerationProblem.offline => errorOffline,
    ModerationProblem.other => errorOther,
  };

  String userName(BlockedUser user) {
    final name = user.name ?? unknownUser;
    return user.tag == null ? name : '$name#${user.tag}';
  }
}

String _count(int length, int max) => '$length / $max';

String _tooLongEn(int max) => 'Write $max characters at most.';

String _tooLongKo(int max) => '$max자까지 적을 수 있어요.';

String _blockedOnEn(String date) => 'Blocked on $date';

String _blockedOnKo(String date) => '$date에 차단했어요';

String _unblockTitleEn(String name) => 'Unblock $name?';

String _unblockTitleKo(String name) => '$name 님의 차단을 풀까요?';
