import 'package:nimbus/data/app_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/data/mock/campus.dart';
import 'package:nimbus/data/mock/network.dart';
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

  /// Rows revealed so far. Scrolling near the end reveals the next page. One
  /// page is taller than any phone, so the first load needs no second fetch.
  static const page = 40;
  int shown = page;
  late bool fetching = widget.variant == 'fetch';
  Future<void> next() async {
    final data = ref.read(appDataProvider);
    final loaded = (showClubs ? data.clubs : data.ranking).length;
    final total = showClubs ? loaded : data.rankingTotal ?? loaded;
    // Nothing loads while the podium rises: a rebuild would drop frames.
    if (loading || fetching || shown >= total || !animation.isCompleted) return;
    final token = generation;
    setState(() => fetching = true);
    if (shown + page > loaded) {
      await ref.read(appDataProvider.notifier).moreStudents();
    }
    await Future<void>.delayed(Motion.beat);
    if (!mounted || token != generation) return;
    setState(() {
      fetching = false;
      shown += page;
    });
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
      shown = page;
      fetching = widget.variant == 'fetch';
      loading = widget.variant.isEmpty || widget.variant.startsWith('loading');
    });
    if (loading) {
      await Future<void>.delayed(Motion.beat * 2);
      if (!mounted ||
          token != generation ||
          widget.variant.startsWith('loading')) {
        return;
      }
      setState(() => loading = false);
    }
    await Future<void>.delayed(Motion.hold);
    if (mounted && generation == token) {
      await animation.forward();
    }
  }

  @override
  void dispose() {
    animation.dispose();
    super.dispose();
  }

  late bool showClubs = widget.initialClubs;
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
    final updated = clockLabel(data.updatedAt ?? ref.watch(nowProvider)());
    final pinned = !loading && !(showClubs && widget.variant == 'empty');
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
                    ref.read(campusProvider).network.mode != NetworkMode.online
                ? 'OFFLINE · SAVED COPY FROM $updated'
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
      children: [
        AnimatedSwitcher(
          duration: Motion.toggle,
          child: loading
              ? skeleton()
              : KeyedSubtree(key: ValueKey(showClubs), child: content(entries)),
        ),
      ],
    );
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
  Widget content(List<LeaderEntry> entries) {
    if (showClubs && widget.variant == 'empty') {
      return Column(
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
    }
    final visible = entries.length.clamp(0, shown);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (int i = 3; i < visible; i++)
          RankRow(
            entries[i],
            showClubs ? i + 1 : rankOf(entries, i),
            progress,
            club: showClubs,
          ),
        if (fetching) ...[
          gap(12),
          const Caption('LOADING MORE ...', center: true, bold: true),
          gap(12),
        ],
      ],
    );
  }

  /// Equal points share a rank, the way the server counts: 1, 1, 3.
  static int rankOf(List<LeaderEntry> entries, int index) {
    while (index > 0 && entries[index - 1].points == entries[index].points) {
      index--;
    }
    return index + 1;
  }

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
