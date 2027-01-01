import 'package:url_launcher/url_launcher.dart';

abstract final class ErrorReportMail() {
  static const address = 'etahnp@gmail.com';

  static Future<void> openCompose({
    required String subject,
    required String body,
    String emailAddress = address,
  }) async {
    final encodedSubject = Uri.encodeComponent(subject);
    final encodedBody = Uri.encodeComponent(body);
    final gmailUri = Uri.parse(
      'googlegmail:///co?to=$emailAddress&subject=$encodedSubject&body=$encodedBody',
    );
    // Asking first (canLaunchUrl) answers false unless the host app lists the
    // scheme in its Info.plist; opening answers for itself.
    if (await launchUrl(gmailUri, mode: LaunchMode.externalApplication)) return;

    final composeLink =
        'https://mail.google.com/mail/?view=cm'
        '&to=$emailAddress&su=$encodedSubject&body=';
    await launchUrl(
      Uri.parse(
        '$composeLink'
        '${_encodedWithin(body, _webLinkLimit - composeLink.length)}',
      ),
      mode: LaunchMode.externalApplication,
    );
  }

  /// Google answers 400 to a compose link somewhere past 8,000 characters.
  static const _webLinkLimit = 8000;

  /// [body] percent-encoded in at most [length] characters. A longer one loses
  /// its end, where the log and stack trace are, and says so.
  static String _encodedWithin(String body, int length) {
    final encodedBody = Uri.encodeComponent(body);
    if (encodedBody.length <= length) return encodedBody;

    final cutNote = Uri.encodeComponent('\n\n[Cut to fit the email link]');
    final keptBody = StringBuffer();
    // By rune, so neither a %XX escape nor a surrogate pair is split.
    for (final rune in body.runes) {
      final encodedRune = Uri.encodeComponent(String.fromCharCode(rune));
      if (keptBody.length + encodedRune.length + cutNote.length > length) break;
      keptBody.write(encodedRune);
    }
    return '$keptBody$cutNote';
  }
}
