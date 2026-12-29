import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/avatar.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/core/paint/medal.dart';

class Podium extends StatelessWidget {
  const Podium(
    this.entries, {
    super.key,
    required this.progress,
    this.clubs = false,
  });
  final List<LeaderEntry> entries;
  final bool clubs;
  final Animation<double> progress;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 190,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final rank in [2, 1, 3]) ...[
          if (rank != 2) space(7),
          Expanded(
            child: rank <= entries.length
                ? PodiumBar(
                    entries[rank - 1],
                    rank,
                    progress,
                    clubs,
                    top: entries.first.points,
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ],
    ),
  );
}

class PodiumBar extends StatelessWidget {
  const PodiumBar(
    this.entry,
    this.rank,
    this.progress,
    this.clubs, {
    super.key,
    required this.top,
  });
  final LeaderEntry entry;
  final int rank;
  final Animation<double> progress;
  final bool clubs;

  /// Points of the leader, who gets the tallest bar.
  final int top;
  @override
  Widget build(BuildContext context) {
    final height = clubs
        ? const [104.0, 80.0, 58.0][rank - 1]
        : (entry.points * 96 / (top == 0 ? 1 : top))
              .clamp(1, 96)
              .roundToDouble();
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FadeTransition(
          opacity: progress,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              children: [
                clubs
                    ? ClubLogo(entry.name, entry.logo, size: 36)
                    : Avatar(entry.id, size: 36),
                gap(4),
                InkText(
                  clubs && entry.name.length > 14
                      ? entry.name.replaceFirst(' ', '\n')
                      : entry.name,
                  size: 12,
                  center: true,
                ),
                gap(6),
                if (!clubs)
                  Caption(
                    '${entry.points}',
                    color: rank == 1 ? context.n.accent : context.n.muted,
                  ),
                gap(6),
              ],
            ),
          ),
        ),
        SizeTransition(
          sizeFactor: progress,
          axisAlignment: -1,
          child: RepaintBoundary(child: Medal(rank, height)),
        ),
      ],
    );
  }
}
