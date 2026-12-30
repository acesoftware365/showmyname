import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:showmyname/services/share/app_share_message.dart';

void main() {
  test('iOS share message includes only the App Store link', () {
    final message = AppShareMessage.forPlatform(TargetPlatform.iOS);

    expect(message, contains(AppShareMessage.appleUrl));
    expect(message, isNot(contains(AppShareMessage.googleUrl)));
  });

  test('Android share message includes both store links', () {
    final message = AppShareMessage.forPlatform(TargetPlatform.android);

    expect(message, contains(AppShareMessage.appleUrl));
    expect(message, contains(AppShareMessage.googleUrl));
  });
}
