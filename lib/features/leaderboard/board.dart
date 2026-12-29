import 'dart:math';

import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/mock/network.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:nimbus/data/clock.dart';
import 'package:nimbus/data/time.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/features/leaderboard/podium.dart';
import 'package:nimbus/features/leaderboard/row.dart';

class Board extends ConsumerStatefulWidget {
  const Board(this.variant, {super.key, this.initialClubs = false});
  final String variant;
  final bool initialClubs;
  @override
  ConsumerState<Board> createState() => _Board();
}

class _Board extends ConsumerState<Board> with SingleTickerProviderStateMixin {
  late final animation = AnimationController(
    vsync: this,
    duration: Motion.rise,
  );
  late final progress = animation.drive(CurveTween(curve: Curves.easeOut));
  int generation = 0;

  /// The demo waits the way a slow network would.
  late final demo = ref.read(apiProvider) == null;

  /// True when the last try to reach the server failed.
  bool failed = false;
  late bool fetching = widget.variant == 'fetch';

  /// Gets the next page of students near the end of the list.
  Future<void> next() async {
    final data = ref.read(appDataProvider);
    final loaded = data.ranking.length;
    if (showClubs || loading || fetching) return;
    if (loaded >= (data.rankingTotal ?? loaded)) return;
    final token = generation;
    setState(() => fetching = true);
    await ref.read(appDataProvider.notifier).moreStudents();
    if (mounted && token == generation) setState(() => fetching = false);
  }

  bool loading = false;
  @override
  void initState() {
    super.initState();
    start();
  }

  Future<void> start() async {
    final token = ++generation;
    animation.reset();
    setState(() {
      fetching = widget.variant == 'fetch';
      loading =
          widget.variant.startsWith('loading') ||
          widget.variant.isEmpty &&
              (demo || ref.read(appDataProvider).at(part) == null);
    });
    final fresh = demo ? null : update();
    if (loading) {
      await (fresh ?? Future<void>.delayed(Motion.beat * 2));
      if (!mounted ||
          token != generation ||
          widget.variant.startsWith('loading')) {
        return;
      }
      setState(() => loading = false);
    }
    if (demo) await Future<void>.delayed(Motion.hold);
    if (mounted && generation == token) {
      await animation.forward();
    }
  }

  /// Brings the board up to date. What is on the phone shows meanwhile.
  Future<void> update() async {
    final reached = await ref.read(appDataProvider.notifier).ready(part);
    if (mounted && failed == reached) setState(() => failed = !reached);
  }

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  late bool showClubs = widget.initialClubs;
  Part get part => showClubs ? Part.clubs : Part.points;
  void select(bool value) {
    if (value == showClubs) return;
    setState(() => showClubs = value);
    start();
  }

  @override
  Widget build(BuildContext context) {
    final n = context.n;
    final data = ref.watch(appDataProvider);
    final entries = showClubs ? data.clubs : data.ranking;
    final updated = clockLabel(data.at(part) ?? ref.watch(nowProvider)());
    final blank = showClubs && widget.variant == 'empty';
    final pinned = !loading && !blank;
    final ranks = showClubs ? const <int>[] : ranksOf(entries);
    return Slip(
      header: [
        const Caption('ITEMISED BILL · NIMBUS 2K27', tracking: 1),
        gap(2),
        const FittedBox(
          alignment: Alignment.centerLeft,
          fit: BoxFit.scaleDown,
          child: InkText('LEADERBOARD', size: 36),
        ),
        gap(6),
        SizedBox(
          height: 34,
          child: Caption(
            widget.variant == 'offline' ||
                    failed ||
                    demo &&
                        ref.read(demoProvider)!.network.mode !=
                            NetworkMode.online
                ? failed && data.at(part) == null
                      ? 'OFFLINE · NOTHING SAVED YET'
                      : 'OFFLINE · SAVED COPY FROM $updated'
                : showClubs
                ? 'Updated $updated'
                : 'Updated $updated · Points from attendance and event results',
          ),
        ),
        Container(
          height: 44,
          foregroundDecoration: BoxDecoration(
            border: Border.all(color: n.ink, width: 2),
          ),
          child: Row(
            children: [
              for (final value in [true, false])
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: showClubs == value,
                    child: GestureDetector(
                      onTap: () => select(value),
                      child: AnimatedContainer(
                        duration: Motion.toggle,
                        color: value == showClubs ? n.ink : n.paper,
                        alignment: Alignment.center,
                        child: InkText(
                          value ? 'CLUBS' : 'STUDENTS',
                          color: value == showClubs ? n.paper : n.ink,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        // The podium never scrolls. Ranks from 4 downwards do.
        if (pinned && entries.isNotEmpty) ...[
          gap(4),
          RepaintBoundary(
            key: ValueKey(showClubs),
            child: Podium(entries, clubs: showClubs, progress: progress),
          ),
          gap(6),
        ],
      ],
      // The student's own rank stays at the foot of the receipt.
      bottom: [
        if (!loading && !showClubs) ...[gap(14), ownRow(), gap(6)],
      ],
      onEnd: next,
      itemsKey: (showClubs, loading),
      itemCount: loading || blank ? 0 : max(0, entries.length - 3),
      itemBuilder: (_, i) => RankRow(
        entries[i + 3],
        showClubs ? i + 4 : ranks[i + 3],
        progress,
        club: showClubs,
      ),
      after: [
        if (fetching && !loading) ...[
          gap(12),
          const Caption('LOADING MORE ...', center: true, bold: true),
          gap(12),
        ],
      ],
      children: [if (loading) skeleton() else if (blank) nothing()],
    );
  }

  List<LeaderEntry>? _ranked;
  List<int> _ranks = const [];

  /// The rank of every student. Equal points share a rank, the way the server
  /// counts: 1, 1, 3.
  List<int> ranksOf(List<LeaderEntry> entries) {
    if (identical(entries, _ranked)) return _ranks;
    _ranked = entries;
    var rank = 0;
    return _ranks = [
      for (final (i, e) in entries.indexed)
        rank = i > 0 && entries[i - 1].points == e.points ? rank : i + 1,
    ];
  }

  Widget skeleton() => ShimmerController(
    reverse: widget.variant == 'loading2',
    child: Column(
      children: [
        SizedBox(
          height: 150,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final h
                  in showClubs ? [80.0, 104.0, 58.0] : [46.0, 74.0, 32.0])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Skeleton(height: 12, width: 76, alt: true),
                        gap(showClubs ? 8 : 46),
                        Skeleton(height: h),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        gap(14),
        for (int j = 0; j < 6; j++) ...[
          SizedBox(
            height: 37,
            child: Row(
              children: [
                const Skeleton(width: 8, height: 12, alt: true),
                space(18),
                Container(
                  width: 24,
                  height: 24,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(width: 2, color: context.n.skeleton),
                  ),
                ),
                space(12),
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Skeleton(width: 110 + j % 3 * 15),
                  ),
                ),
                if (!showClubs)
                  const Skeleton(width: 40, height: 12, alt: true),
              ],
            ),
          ),
          const DashedDivider(),
        ],
        gap(42),
        const Caption('LOADING BOARD .', center: true, bold: true),
        gap(10),
      ],
    ),
  );

  Widget nothing() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      gap(62),
      const BlankReceipt(
        'NO CHECK-INS\nYET.',
        'Clubs appear here after the first event of the semester is checked in.',
      ),
      gap(54),
      const Caption(
        'THIS BOARD FILLS UP AS EVENTS HAPPEN',
        center: true,
        bold: true,
      ),
      gap(12),
      PrimaryButton(
        'SEE THIS WEEK’S EVENTS',
        () => context.go('/events'),
        height: 48,
      ),
      gap(7),
    ],
  );

  Widget ownRow() {
    final data = ref.watch(appDataProvider);
    final user = data.student, next = data.nextRank;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
          decoration: BoxDecoration(
            border: Border.all(color: context.n.ink, width: 2),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkText(user.name, size: 14),
              gap(3),
              Row(
                children: [
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: InkText(
                        widget.variant == 'unranked' || user.rank <= 0
                            ? 'NOT RANKED YET'
                            : '#${user.rank} · ${user.points} PTS${switch (widget.variant) {
                                'club' => ' · DRONE CLUB',
                                'solo' => ' · NO CLUB',
                                _ => '',
                              }}',
                        bold: false,
                      ),
                    ),
                  ),
                  const Spacer(),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Caption(
                        widget.variant == 'unranked' || user.rank <= 0
                            ? 'Attend an event to join.'
                            : widget.variant == 'solo'
                            ? 'JOIN A CLUB ›'
                            : user.rank == 1
                            ? 'TOP RANK'
                            : next == null
                            ? ''
                            : '${next.gap} pts to #${next.rank}',
                        bold: true,
                        color: context.n.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const Positioned(
          right: 12,
          top: -12,
          child: Sticker('YOU', solid: true, angle: -.06),
        ),
      ],
    );
  }
}
