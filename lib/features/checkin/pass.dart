import 'package:nimbus/data/app_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:nimbus/data/clock.dart';
import 'package:nimbus/data/time.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:go_router/go_router.dart';

class Pass extends ConsumerStatefulWidget {
  const Pass(this.event, {super.key, this.freeze = false});
  final Event event;
  final bool freeze;
  @override
  ConsumerState<Pass> createState() => _Print();
}

class _Print extends ConsumerState<Pass> {
  bool ready = false;
  @override
  void initState() {
    super.initState();
    if (!widget.freeze) {
      Future<void>.delayed(const Duration(milliseconds: 50), () {
        if (mounted) setState(() => ready = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = context.n;
    final data = ref.watch(appDataProvider);
    final user = data.student, next = data.nextRank;
    final now = ref.watch(nowProvider)();
    final event = widget.event;
    return Scaffold(
      body: Slip(
        printed: ready,
        minHeight: 596,
        footer: [
          gap(24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 21),
            child: PrimaryButton('DONE', () => context.go('/events')),
          ),
          gap(6),
          TextLinkButton('View attendance', () => context.push('/history')),
        ],
        children: [
          Row(
            children: [
              const NimbusLogo(24),
              const Spacer(),
              Caption(
                'PAID IN ATTENDANCE',
                color: n.accent,
                bold: true,
                tracking: 1,
              ),
            ],
          ),
          gap(14),
          const DashedDivider(),
          gap(14),
          Row(
            children: [
              Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  border: Border.all(width: 2, color: n.ink),
                ),
                child: glyph(Mark.tick, n.ink),
              ),
              space(16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const InkText('Checked in.', size: 16),
                    gap(3),
                    Caption(
                      '${dayLabel(now)} · ${event.markedAt ?? clockLabel(now)}',
                    ),
                    Caption(event.venue),
                  ],
                ),
              ),
            ],
          ),
          gap(18),
          Row(
            children: [
              Expanded(child: InkText(event.title.toUpperCase(), size: 36)),
              Sticker('CHECKED IN.', angle: .14, stamp: true, color: n.accent),
            ],
          ),
          gap(26),
          Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              DashedDivider(color: n.ink, dots: true),
              for (final left in [true, false])
                Positioned(
                  left: left ? -32 : null,
                  right: left ? null : -32,
                  child: Container(
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: n.bg,
                    ),
                  ),
                ),
            ],
          ),
          gap(22),
          Row(
            children: [
              Expanded(
                child: StatBlock(
                  'POINTS EARNED',
                  '+$checkInPoints',
                  size: 40,
                  color: n.accent,
                ),
              ),
              Expanded(
                child: StatBlock('SEMESTER TOTAL', '${user.points}', size: 40),
              ),
            ],
          ),
          gap(16),
          const DashedDivider(),
          Row(
            children: [
              Expanded(
                child: StatBlock(
                  'RANK',
                  user.rank == 0 ? '–' : '#${user.rank}',
                  size: 40,
                ),
              ),
              Expanded(
                child: StatBlock('ATTENDED', '${user.attended}', size: 40),
              ),
            ],
          ),
          gap(21),
          const DashedDivider(solid: true),
          gap(12),
          InkText(
            user.rank == 1
                ? 'TOP RANK'
                : next == null
                ? 'KEEP SHOWING UP'
                : 'NEXT RANK #${next.rank} NEEDS ${next.gap} MORE POINTS',
            size: 12,
          ),
          gap(12),
          const DashedDivider(),
          gap(18),
          const Barcode(width: 326, height: 48),
          gap(6),
          const Caption('TXN 0038 · KEEP THIS SLIP'),
        ],
      ),
    );
  }
}
