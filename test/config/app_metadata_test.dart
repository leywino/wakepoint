import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wakepoint/config/constants.dart';

void main() {
  test('kAppVersion matches the pubspec version', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final match = RegExp(r'^version:\s*(\S+)\+', multiLine: true)
        .firstMatch(pubspec);

    expect(match, isNotNull, reason: 'pubspec.yaml has no version line');

    final pubspecVersion = match!.group(1)!;
    expect(
      kAppVersion,
      pubspecVersion,
      reason: 'kAppVersion ($kAppVersion) drifted from pubspec '
          '($pubspecVersion); update one of them.',
    );
  });
}
