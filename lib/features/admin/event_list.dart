import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/session.dart';
import 'package:nimbus/features/admin/shell.dart';
import 'package:nimbus/features/admin/desk.dart';

class AdminEvents extends ConsumerStatefulWidget {
  const AdminEvents(this.variant, {super.key});
  final String variant;
  @override
  ConsumerState<AdminEvents> createState() => _AdminEvents();
}

class _AdminEvents extends ConsumerState<AdminEvents> {
  static const filters = ['UPCOMING', 'LIVE', 'PAST'];
  late int filter = widget.variant == 'live'
      ? 1
      : widget.variant == 'past'
      ? 2
      : 0;
  late final demo = ref.read(apiProvider) == null;

  /// Real events are already here, except right after the app opens.
  late bool loading =
      widget.variant.startsWith('loading') ||
      widget.variant.isEmpty &&
          (demo || ref.read(appDataProvider).at(Part.managed) == null);
  @override
  void initState() {
    super.initState();
    if (widget.variant.isEmpty) open();
  }

  Future<void> open() async {
    await (demo
        ? Future<void>.delayed(Motion.beat * 2)
        : ref.read(appDataProvider.notifier).ready(Part.managed));
    if (mounted && loading) setState(() => loading = false);
  }

  static const pageSize = 6;
  bool expanded = false;
  Future<void> more() async {
    if (!demo) {
      setState(() => expanded = true);
      return;
    }
    setState(() => loading = true);
    await Future<void>.delayed(Motion.beat * 2);
    if (mounted) {
      setState(() {
        expanded = true;
        loading = false;
      });
    }
  }

  /// Demo events have no date, so they keep their order.
  static DateTime _start(Event e) => e.startsAt ?? DateTime(0);

  @override
  Widget build(BuildContext context) {
    final team = ref.watch(isAppTeamProvider);
    final items = ref
        .watch(appDataProvider)
        .managed
        .where(
          (e) => switch (filter) {
            1 => e.status == Status.live,
            2 => e.status == Status.ended || e.status == Status.cancelled,
            _ => e.status == Status.upcoming || e.status == Status.draft,
          },
        )
        .toList();
    final total = items.length;
    // The newest ended event comes first.
    if (filter == 2) {
      items.sort((a, b) => _start(b).compareTo(_start(a)));
      if (!expanded && total > pageSize) items.length = pageSize;
    }
    final empty = items.isEmpty || widget.variant == 'empty' && filter == 0;
    return Slip(
      children: [
        AdminHeader(
          'EVENTS',
          '${ref.watch(appDataProvider).managed.length} in total',
        ),
        Segments(
          filters,
          filter,
          (i) => setState(() {
            filter = i;
            loading = false;
          }),
        ),
        ConstrainedBox(
          constraints: BoxConstraints(minHeight: empty && !loading ? 264 : 494),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (loading)
                ShimmerController(
                  reverse: widget.variant == 'loading2',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (int j = 0; j < 6; j++) ...[
                        gap(22),
                        Row(
                          children: [
                            Expanded(child: Skeleton(width: 140 + j * 7)),
                            space(66),
                            const Skeleton(width: 50, alt: true),
                          ],
                        ),
                        gap(8),
                        const Skeleton(width: 240, height: 11, alt: true),
                        gap(12),
                        const DashedDivider(),
                      ],
                      gap(22),
                      const Caption('LOADING EVENTS .', bold: true),
                    ],
                  ),
                )
              else if (empty) ...[
                gap(92),
                const InkText('NO EVENTS\nYET.', center: true, size: 28),
                gap(20),
                const Caption(
                  'Create your first event. Students can check in once you show the QR.',
                  center: true,
                ),
                gap(48),
              ] else ...[
                gap(6),
                for (final e in items)
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () {
                      if (filter == 0) {
                        context.push(editor(e));
                      } else {
                        context.push(
                          filter == 1 ? manage(e) : '${manage(e)}/attendees',
                        );
                      }
                    },
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        gap(14),
                        Row(
                          children: [
                            Expanded(child: InkText(e.title)),
                            EventStatus(e),
                          ],
                        ),
                        gap(3),
                        Caption(
                          filter == 1
                              ? 'Started ${e.time} · ${e.count} checked in'
                              : '${e.day} · ${e.time} · ${filter == 2 ? '${e.count} checked in' : e.venue}'
                                    '${team && e.club.isNotEmpty ? ' · ${e.club}' : ''}',
                        ),
                        gap(10),
                        const DashedDivider(),
                      ],
                    ),
                  ),
                if (items.length < total) ...[
                  gap(14),
                  Caption('Showing ${items.length} of $total'),
                  gap(8),
                  SecondaryButton('LOAD MORE', more, height: 44),
                ],
              ],
            ],
          ),
        ),
        if (!loading) const NewButton(),
      ],
    );
  }
}
