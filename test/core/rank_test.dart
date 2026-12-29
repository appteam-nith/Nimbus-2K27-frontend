import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/data/mock/campus.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/features/leaderboard/board.dart';
import 'components_test.dart' show loadFonts;

class _Semester extends Campus {
  _Semester(this.rank);
  final int rank;
  static const name = 'A student with a long name that spans multiple lines';
  @override
  User get student => (
    id: '',
    name: name,
    roll: '22BCS045',
    course: 'CSE',
    points: rank == 1 ? 600 : 0,
    rank: rank,
    attended: rank == 1 ? 60 : 0,
    clubs: [],
  );
  @override
  List<LeaderEntry> get ranking => [
    if (rank != 0) ...[
      const LeaderEntry(name, 600),
      const LeaderEntry('B', 520),
      const LeaderEntry('C', 480),
      const LeaderEntry(name, 300),
    ],
  ];
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadFonts);
  for (final rank in [0, 1, 320]) {
    testWidgets('Short board, student rank $rank', (tester) async {
      addTearDown(tester.view.reset);
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [campusProvider.overrideWithValue(_Semester(rank))],
          child: MaterialApp(
            theme: NimbusTheme.build(false),
            home: const Scaffold(body: Board('loaded')),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();
      expect(
        find.text(switch (rank) {
          0 => 'NOT RANKED YET',
          1 => 'TOP RANK',
          _ => '#320 · 0 PTS',
        }),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
