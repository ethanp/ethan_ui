import 'package:ethan_ui/ethan_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';

class _RecordingUrlLauncher({required final bool hasGmailApp})
    extends UrlLauncherPlatform
    with MockPlatformInterfaceMixin {
  final openedLinks = <String>[];

  @override
  Null get linkDelegate => null;

  /// What iOS answers for a scheme the app does not list in its Info.plist.
  @override
  Future<bool> canLaunch(String url) async => false;

  @override
  Future<bool> launchUrl(String url, LaunchOptions options) async {
    if (url.startsWith('googlegmail:') && !hasGmailApp) return false;
    openedLinks.add(url);
    return true;
  }
}

void main() {
  Future<Uri> composeLinkFor(String body, {required bool hasGmailApp}) async {
    final launcher = _RecordingUrlLauncher(hasGmailApp: hasGmailApp);
    UrlLauncherPlatform.instance = launcher;
    await ErrorReportMail.openCompose(subject: 'Viant error', body: body);
    return Uri.parse(launcher.openedLinks.single);
  }

  final longReport = 'Summary:\n${'[19:42|INFO] 100% → 🙂\n' * 600}';

  test('opens the Gmail app, with the whole report', () async {
    final link = await composeLinkFor(longReport, hasGmailApp: true);

    expect(link.scheme, 'googlegmail');
    expect(link.queryParameters['body'], longReport);
  });

  test('without the Gmail app, a long report fits a link Google takes', () async {
    final link = await composeLinkFor(longReport, hasGmailApp: false);
    final sentBody = link.queryParameters['body']!;

    expect(link.host, 'mail.google.com');
    expect('$link'.length, lessThanOrEqualTo(8000));
    expect(sentBody, endsWith('\n\n[Cut to fit the email link]'));
    expect(longReport, startsWith(sentBody.split('\n\n[Cut').first));
  });

  test('a short report goes into the web link whole', () async {
    final link = await composeLinkFor('Sync failed', hasGmailApp: false);

    expect(link.queryParameters['body'], 'Sync failed');
  });
}
