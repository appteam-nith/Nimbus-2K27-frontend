import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/clock.dart';
import 'package:nimbus/data/time.dart';
import 'package:go_router/go_router.dart';

class History extends ConsumerStatefulWidget {
  const History(this.variant, {super.key});
  final String variant;
  @override
  ConsumerState<History> createState() => _History();
}

class _History extends ConsumerState<History> {
  /// Months back from the newest one with a check-in.
  int month = 0;
  late final demo = ref.read(apiProvider) == null;

  /// What the app already has shows at once. The full list replaces it.
  late bool loading =
      widget.variant.startsWith('loading') ||
      widget.variant.isEmpty && (demo || items.isEmpty);
  late bool fetching = widget.variant == 'fetch',
      offline = widget.variant == 'offline';
  late List<Attendance> items = ref.read(appDataProvider).history;
  @override
  void initState() {
    super.initState();
    if (widget.variant.isEmpty) load();
  }

  Future<void> load() async {
    try {
      items = await ref.read(attendanceRepositoryProvider).history();
      offline = ref.read(demoProvider)?.network.offline ?? false;
    } on StateError {
      saved();
    } on ApiException {
      saved();
    }
    if (mounted) setState(() => loading = false);
  }

  void saved() {
    offline = true;
    if (items.isEmpty) items = ref.read(appDataProvider).history;
  }

  Future<void> older() async {
    if (!demo) {
      setState(() => month++);
      return;
    }
    setState(() => fetching = true);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (mounted) {
      setState(() {
        fetching = false;
        month++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = context.n;
    final data = ref.watch(appDataProvider), user = data.student;
    final items = widget.variant.isEmpty ? this.items : data.history;
    final months = {
      for (final a in items) DateTime(a.at.year, a.at.month),
    }.toList();
    final empty = widget.variant == 'empty' || items.isEmpty;
    final open = empty
        ? DateTime(0)
        : months[month.clamp(0, months.length - 1)];
    final name = monthLabel(open).toUpperCase();
    final rows = [
      for (final a in items)
        if (a.at.year == open.year && a.at.month == open.month) a,
    ];
    final listed = !empty && !loading;
    final updated = clockLabel(
      data.at(Part.points) ?? ref.watch(nowProvider)(),
    );
    return Scaffold(
      body: Slip(
        backInset: 13,
        minHeight: 756,
        itemCount: listed ? rows.length : 0,
        itemBuilder: (_, i) {
          final a = rows[i];
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (i == 0 || !sameDay(rows[i - 1].at, a.at)) ...[
                gap(14),
                LeaderLine(dayLabel(a.at).toUpperCase(), '', n.muted, 12),
              ] else
                const DashedDivider(),
              gap(12),
              Row(
                children: [
                  Container(
                    width: 16,
                    height: 16,
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: n.bg,
                      border: Border.all(width: 1.5, color: n.ink),
                    ),
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: n.ink,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                  space(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(child: InkText(a.name)),
                            InkText('+$checkInPoints', color: n.accent),
                          ],
                        ),
                        gap(5),
                        Caption('${clockLabel(a.at)} · ${a.venue}'),
                      ],
                    ),
                  ),
                ],
              ),
              gap(8),
            ],
          );
        },
        after: [
          if (listed) ...[
            gap(16),
            if ((widget.variant.isEmpty ||
                    widget.variant == 'more' ||
                    fetching) &&
                month < months.length - 1)
              SecondaryButton(
                fetching ? 'LOADING …' : 'LOAD OLDER EVENTS',
                fetching ? null : older,
              )
            else
              const Caption("Missed it? There's always the next one."),
          ],
        ],
        children: [
          BackLink(
            () => context.canPop() ? context.pop() : context.go('/profile'),
            inset: 13,
          ),
          const InkText('ATTENDANCE', size: 36),
          gap(6),
          Caption(
            loading
                ? 'Loading your attendance .'
                : empty
                ? '0 events · 0 points'
                : offline
                ? 'OFFLINE · SAVED COPY FROM $updated'
                : '${user.attended} event${user.attended == 1 ? '' : 's'} · ${user.points} points',
          ),
          gap(12),
          if (empty && !loading) ...[
            gap(84),
            const BlankReceipt(
              'NOTHING\nCOUNTED YET.',
              'Every event you check in to shows up here, with the points it earned.',
            ),
            gap(56),
            PrimaryButton(
              'SEE TODAY’S EVENTS',
              () => context.go('/events'),
              height: 48,
            ),
          ] else if (loading)
            ShimmerController(
              reverse: widget.variant == 'loading2',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Skeleton(height: 44),
                  for (int j = 0; j < 6; j++) ...[
                    gap(30),
                    const Skeleton(width: 100, height: 12),
                    gap(12),
                    Skeleton(width: 230, alt: j.isEven),
                    gap(8),
                    const Skeleton(width: 150, height: 10, alt: true),
                  ],
                ],
              ),
            )
          else ...[
            Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 2),
              foregroundDecoration: BoxDecoration(
                border: Border.all(color: n.ink, width: 2),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final step in [1, 0, -1])
                    if (step == 0)
                      InkText(name)
                    else
                      Semantics(
                        button: true,
                        label: step > 0 ? 'Previous month' : 'Next month',
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => setState(
                            () => month = (month + step).clamp(
                              0,
                              months.length - 1,
                            ),
                          ),
                          child: SizedBox(
                            width: 44,
                            child: Center(
                              child: glyph(
                                step > 0 ? Mark.back : Mark.next,
                                n.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                ],
              ),
            ),
            gap(12),
            Container(
              color: n.ink,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Caption(name, color: n.paper, bold: true, tracking: 1),
                  Caption(
                    '${rows.length} EVENT${rows.length == 1 ? '' : 'S'} · +${rows.length * checkInPoints} PTS',
                    color: n.paper,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
