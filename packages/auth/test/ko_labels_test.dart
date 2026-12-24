import 'package:flutter_test/flutter_test.dart';
import 'package:skeleton_auth/skeleton_auth.dart';

import 'support_ko_labels.dart';

void main() {
  test('every Korean set names every field of its Labels class', () {
    expect(koLabelProblems('lib/src', requireAll: true), isEmpty);
  });

  test('the texts with a value in them are Korean too', () {
    const register = EmailRegisterLabels.ko();
    expect(register.codeInvalid(2), '인증번호가 맞지 않아요. 2번 더 시도할 수 있어요.');
    expect(register.resendIn(30), '30초 뒤에 다시 보낼 수 있어요');
    expect(
      const ContactEmailLabels.ko().codeInvalid(1),
      '인증번호가 맞지 않아요. 1번 더 시도할 수 있어요.',
    );
    const deletion = DeletionPendingLabels.ko();
    expect(
      deletion.scheduled('2026-12-05'),
      '이 계정은 2026-12-05에 삭제될 예정이에요. 삭제를 취소하고 계속 쓸까요?',
    );
    expect(deletion.scheduledNoDate(), '이 계정은 삭제될 예정이에요. 삭제를 취소하고 계속 쓸까요?');
  });
}
