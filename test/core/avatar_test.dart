import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nimbus/core/widgets/avatar.dart';

void main() {
  test('every account keeps one of the pictures', () {
    for (final name in avatars) {
      expect(File('assets/avatars/$name.png').existsSync(), isTrue);
    }
    // A change here would give everyone a new picture.
    expect(
      avatarOf('10a033ed-dc21-4808-9ee2-84efab5645ea'),
      'assets/avatars/bear.png',
    );
    final used = {
      for (int i = 0; i < 400; i++) avatarOf('${i * 7919}-dc21-4808-$i'),
    };
    expect(used, hasLength(avatars.length));
  });
}
