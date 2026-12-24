/// The texts of the contact form. The package does not translate: the app
/// passes its own (defaults are English).
class InquiryLabels {
  const InquiryLabels({
    this.kind = 'Kind',
    this.kindQuestion = 'Question',
    this.kindFeature = 'Idea',
    this.kindBug = 'Problem',
    this.kindOther = 'Other',
    this.body = 'Message',
    this.bodyHint = 'Tell us what you need — at least 10 characters.',
    this.bodyCount = _count,
    this.bodyTooShort = _tooShortEn,
    this.email = 'Email for a reply (optional)',
    this.emailHintSignedOut = 'Leave it empty and we cannot write back.',
    this.emailHintSignedIn = 'We only use it to reply to this message.',
    this.emailInvalid = 'That does not look like an email address.',
    this.submit = 'Send',
    this.sending = 'Sending',
    this.errorInvalid =
        'Some of the values are not right. Check the message and try again.',
    this.errorCaptcha = 'We could not confirm you are human. Try again.',
    this.errorTooMany =
        'You have sent a lot of messages. Please try again a little later.',
    this.errorOther = 'We could not send your message. Please try again.',
  });

  /// Korean texts, in the polite 해요 style.
  const InquiryLabels.ko()
    : this(
        kind: '종류',
        kindQuestion: '질문',
        kindFeature: '제안',
        kindBug: '오류',
        kindOther: '기타',
        body: '내용',
        bodyHint: '필요한 것을 알려 주세요. 10자 이상 적어 주세요.',
        bodyCount: _count,
        bodyTooShort: _tooShortKo,
        email: '답장 받을 이메일 (선택)',
        emailHintSignedOut: '비워 두면 답장을 드릴 수 없어요.',
        emailHintSignedIn: '이 문의에 답장하는 데만 써요.',
        emailInvalid: '이메일 주소 모양이 아니에요.',
        submit: '보내기',
        sending: '보내는 중',
        errorInvalid: '값이 올바르지 않아요. 내용을 확인하고 다시 보내 주세요.',
        errorCaptcha: '사람인지 확인하지 못했어요. 다시 시도해 주세요.',
        errorTooMany: '문의가 너무 잦아요. 잠시 뒤에 다시 보내 주세요.',
        errorOther: '문의를 보내지 못했어요. 다시 시도해 주세요.',
      );

  final String kind;
  final String kindQuestion;
  final String kindFeature;
  final String kindBug;
  final String kindOther;
  final String body;
  final String bodyHint;

  /// Under the message: how long it is, and how long it may be.
  final String Function(int length, int max) bodyCount;

  /// The message is shorter or longer than the server takes.
  final String Function(int min, int max) bodyTooShort;
  final String email;
  final String emailHintSignedOut;
  final String emailHintSignedIn;
  final String emailInvalid;
  final String submit;

  /// Read out by a screen reader while the message is sent.
  final String sending;
  final String errorInvalid;
  final String errorCaptcha;
  final String errorTooMany;
  final String errorOther;
}

String _count(int length, int max) => '$length / $max';

String _tooShortEn(int min, int max) => 'Write $min to $max characters.';

String _tooShortKo(int min, int max) => '$min~$max자로 적어 주세요.';
