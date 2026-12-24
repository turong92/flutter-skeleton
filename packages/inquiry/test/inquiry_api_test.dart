import 'package:flutter_test/flutter_test.dart';
import 'package:skeleton_api_client/skeleton_api_client.dart';
import 'package:skeleton_api_client/testing.dart';
import 'package:skeleton_inquiry/skeleton_inquiry.dart';

FakeAdapter _received() => FakeAdapter(
  (_) => FakeAdapter.json(202, {
    'value': {'status': 'RECEIVED'},
    'meta': {'timestamp': '2026-01-01T00:00:00Z'},
  }),
);

ApiClient _client(FakeAdapter adapter) =>
    ApiClient(baseUrl: 'http://x/api/v1', adapter: adapter);

ApiRequestError _error(String code, int status) =>
    ApiRequestError(ApiError(code: code, title: 'x', status: status));

void main() {
  test(
    'posts the trimmed message to /inquiries and returns the receipt',
    () async {
      final adapter = _received();

      final receipt = await InquiryApi(_client(adapter)).send(
        kind: InquiryKind.question,
        body: '  How do I export my notes?  ',
        lang: 'ko',
      );

      expect(receipt.status, 'RECEIVED');
      final request = adapter.requests.single;
      expect((request.method, request.path), ('POST', '/inquiries'));
      expect(request.data, {
        'kind': 'QUESTION',
        'body': 'How do I export my notes?',
        'lang': 'ko',
      });
      // The client adds the token of a signed-in person.
      expect(request.extra[ApiClient.skipAuthKey], isNot(true));
    },
  );

  test('leaves blank optional values out and sends the filled ones', () async {
    final adapter = _received();
    final api = InquiryApi(_client(adapter));

    await api.send(
      kind: InquiryKind.bug,
      body: 'a' * 10,
      replyEmail: '   ',
      context: '',
      captchaToken: '',
    );
    await api.send(
      kind: InquiryKind.feature,
      body: 'b' * 10,
      replyEmail: ' me@example.com ',
      context: 'screen:notes',
      captchaToken: 'tok',
    );

    expect(adapter.requests[0].data, {'kind': 'BUG', 'body': 'a' * 10});
    expect(adapter.requests[1].data, {
      'kind': 'FEATURE',
      'body': 'b' * 10,
      'replyEmail': 'me@example.com',
      'context': 'screen:notes',
      'captchaToken': 'tok',
    });
  });

  test('a different base path is used', () async {
    final adapter = _received();
    await InquiryApi(
      _client(adapter),
      basePath: '/support/',
    ).send(kind: InquiryKind.other, body: 'c' * 10);
    expect(adapter.requests.single.path, '/support');
  });

  test('the body is 10 to 2000 characters without the space around it', () {
    bool wrong(String body) => inquiryFieldProblems(body: body, email: '').body;
    expect(wrong('  ${'a' * 9}  '), isTrue);
    expect(wrong('a' * 10), isFalse);
    expect(wrong('${'a' * 2000}  '), isFalse);
    expect(wrong('a' * 2001), isTrue);
  });

  test('the email is empty or looks like one, up to 254 characters', () {
    bool wrong(String email) =>
        inquiryFieldProblems(body: 'a' * 10, email: email).email;
    expect(wrong('  '), isFalse);
    expect(wrong(' me@example.com '), isFalse);
    expect(wrong('me@example'), isTrue);
    expect(wrong('me @example.com'), isTrue);
    expect(wrong('${'a' * 242}@example.com'), isFalse);
    expect(wrong('${'a' * 243}@example.com'), isTrue);
  });

  test('a failure is one of four problems', () {
    expect(
      inquiryProblem(_error('INQUIRY.INVALID', 400)),
      InquiryProblem.invalid,
    );
    expect(
      inquiryProblem(_error('INQUIRY.CAPTCHA_FAILED', 400)),
      InquiryProblem.captcha,
    );
    expect(
      inquiryProblem(_error('INQUIRY.TOO_MANY', 429)),
      InquiryProblem.tooMany,
    );
    expect(
      inquiryProblem(_error('COMMON.INTERNAL', 500)),
      InquiryProblem.other,
    );
    expect(inquiryProblem(StateError('x')), InquiryProblem.other);
  });
}
