import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:skeleton_api_client/skeleton_api_client.dart';

/// What the message is about.
enum InquiryKind {
  question('QUESTION'),
  feature('FEATURE'),
  bug('BUG'),
  other('OTHER');

  const InquiryKind(this.wire);

  /// The value the server knows.
  final String wire;
}

/// The limits of the server. The body is measured without the space around it.
abstract final class InquiryLimits {
  static const bodyMin = 10;
  static const bodyMax = 2000;
  static const emailMax = 254;
}

/// The server's answer: the message is stored, and people will read it.
class InquiryReceipt {
  const InquiryReceipt({required this.status});

  factory InquiryReceipt.fromJson(Map<String, dynamic> json) =>
      InquiryReceipt(status: json['status'] as String);

  final String status;
}

class InquiryErrorCodes {
  InquiryErrorCodes._();

  static const invalid = 'INQUIRY.INVALID';
  static const captchaFailed = 'INQUIRY.CAPTCHA_FAILED';
  static const tooMany = 'INQUIRY.TOO_MANY';
}

/// What a person can be told about a message that did not go out.
enum InquiryProblem { invalid, captcha, tooMany, other }

InquiryProblem inquiryProblem(Object error) {
  if (error is! ApiRequestError) return InquiryProblem.other;
  return switch (error.code) {
    InquiryErrorCodes.invalid => InquiryProblem.invalid,
    InquiryErrorCodes.captchaFailed => InquiryProblem.captcha,
    InquiryErrorCodes.tooMany => InquiryProblem.tooMany,
    _ => InquiryProblem.other,
  };
}

final _emailShape = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');

/// Which of the two typed values the server would refuse. An empty address is
/// fine: it is optional.
({bool body, bool email}) inquiryFieldProblems({
  required String body,
  required String email,
}) {
  final length = body.trim().length;
  final address = email.trim();
  return (
    body: length < InquiryLimits.bodyMin || length > InquiryLimits.bodyMax,
    email:
        address.isNotEmpty &&
        (address.length > InquiryLimits.emailMax ||
            !_emailShape.hasMatch(address)),
  );
}

/// `POST /inquiries`. Open to people who are not signed in; the client adds the
/// token of those who are.
class InquiryApi {
  InquiryApi(this._client, {String basePath = '/inquiries'})
    : _path = basePath.replaceFirst(RegExp(r'/+$'), '');

  final ApiClient _client;
  final String _path;

  /// [context] is where the app was (`screen:settings`), up to 100 characters.
  /// [captchaToken] is needed only when the server checks for humans.
  Future<InquiryReceipt> send({
    required InquiryKind kind,
    required String body,
    String? lang,
    String? replyEmail,
    String? context,
    String? captchaToken,
  }) => _client.value(
    _path,
    method: 'POST',
    json: {
      'kind': kind.wire,
      'body': body.trim(),
      'lang': ?_filled(lang),
      'replyEmail': ?_filled(replyEmail?.trim()),
      'context': ?_filled(context),
      'captchaToken': ?_filled(captchaToken),
    },
    decode: (json) => InquiryReceipt.fromJson(json as Map<String, dynamic>),
  );
}

String? _filled(String? value) => value == null || value.isEmpty ? null : value;

/// The app overrides this with an [InquiryApi] on its own client.
final inquiryApiProvider = Provider<InquiryApi>(
  (ref) => throw UnimplementedError('Override inquiryApiProvider'),
);
