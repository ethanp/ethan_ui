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
    if (await canLaunchUrl(gmailUri)) {
      await launchUrl(gmailUri, mode: LaunchMode.externalApplication);
      return;
    }

    final webUri = Uri.parse(
      'https://mail.google.com/mail/?view=cm'
      '&to=$emailAddress&su=$encodedSubject&body=$encodedBody',
    );
    await launchUrl(webUri, mode: LaunchMode.externalApplication);
  }
}
