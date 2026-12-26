import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/mock/fixtures.dart';
import 'package:nimbus/data/share.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/features/admin/shell.dart';
import 'package:nimbus/core/widgets/input.dart';
import 'package:nimbus/core/widgets/avatar.dart';

class Attendees extends ConsumerStatefulWidget {
  const Attendees(this.event, this.variant, {super.key});
  final Event event;
  final String variant;
  @override
  ConsumerState<Attendees> createState() => _Attendees();
}

class _Attendees extends ConsumerState<Attendees> {
  final search = TextEditingController();

  /// Rows revealed so far. Scrolling near the end reveals the next page.
  static const pageSize = 20;
  int count = pageSize;
  late bool loading =
      widget.variant.isEmpty || widget.variant.startsWith('loading');
  late bool fetching = widget.variant == 'fetch';
  late List<Attendee> records =
      widget.variant.isEmpty || widget.variant == 'empty' ? [] : guestList;
  String? problem;
  @override
  void initState() {
    super.initState();
    if (widget.variant.isEmpty) {
      load();
    }
  }

  Future<void> load() async {
    problem = null;
    try {
      records = await ref.read(adminRepositoryProvider).guests(widget.event.id);
    } on StateError catch (e) {
      problem = failure(e);
    } on ApiException catch (e) {
      problem = failure(e);
    }
    if (mounted) {
      setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  bool exporting = false;
  Future<void> export() async {
    setState(() => exporting = true);
    final demo = ref.read(apiProvider) == null;
    final done = await attempt(context, () async {
      final csv = await ref
          .read(adminRepositoryProvider)
          .attendanceCsv(widget.event.id);
      if (demo) return;
      final name = widget.event.title.toLowerCase().replaceAll(
        RegExp('[^a-z0-9]+'),
        '-',
      );
      await ref.read(shareFileProvider)('attendance-$name.csv', csv);
    });
    if (!mounted) return;
    setState(() => exporting = false);
    if (done && demo) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('CSV preview ready')));
    }
  }

  List<Attendee> get results {
    final query = search.text.trim().toLowerCase();
    return records
        .where((p) => '${p.name} ${p.roll}'.toLowerCase().contains(query))
        .toList();
  }

  Future<void> more() async {
    if (loading || fetching || count >= results.length) return;
    setState(() => fetching = true);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    if (mounted) {
      setState(() {
        fetching = false;
        count += pageSize;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = context.n;
    final e = widget.event;
    final results = this.results;
    final page = results.take(count);
    return Slip(
      backInset: 10,
      minHeight: 756,
      header: [
        BackLink(() => back(context, manage(e)), inset: 10),
        const InkText('ATTENDEES', size: 36),
        gap(4),
        Caption('${e.title} · ${records.length} checked in'),
        gap(10),
        InputField(
          '',
          search,
          hint: 'Search name or roll no.',
          onChanged: (_) => setState(() => count = pageSize),
        ),
        gap(6),
      ],
      // Only the list scrolls. The buttons keep their place.
      bottom: [
        if (!loading && records.isNotEmpty) ...[
          gap(10),
          Caption('Showing ${page.length} of ${results.length}'),
          gap(8),
          SecondaryButton(
            exporting ? 'EXPORTING ...' : 'EXPORT CSV',
            exporting ? null : export,
            height: 44,
            color: n.ink,
          ),
          if (e.status == Status.ended) ...[
            gap(8),
            SecondaryButton(
              'WINNERS',
              () => context.push('${manage(e)}/winners'),
              height: 44,
              color: n.ink,
            ),
          ],
          gap(6),
        ],
      ],
      onEnd: more,
      children: [
        gap(6),
        if (loading)
          ShimmerController(
            reverse: widget.variant == 'loading2',
            child: Column(
              children: [
                for (int i = 0; i < 7; i++) ...[
                  SizedBox(
                    height: 53,
                    child: Row(
                      children: [
                        const Skeleton.circle(24),
                        space(10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Skeleton(width: 120 + i % 3 * 10),
                              gap(6),
                              const Skeleton(width: 80, height: 10, alt: true),
                            ],
                          ),
                        ),
                        const Skeleton(width: 54, height: 12, alt: true),
                      ],
                    ),
                  ),
                  const DashedDivider(),
                ],
                gap(36),
                const Caption('LOADING ATTENDEES .', bold: true),
              ],
            ),
          )
        else if (problem case final text?) ...[
          Problem(text, () {
            setState(() => loading = true);
            load();
          }),
        ] else if (records.isEmpty) ...[
          gap(65),
          const BlankReceipt(
            'NO CHECK-INS\nYET.',
            'Show the dynamic QR and students will appear here as they scan.',
          ),
          gap(48),
          PrimaryButton(
            'SHOW DYNAMIC QR',
            () => context.push('${manage(e)}/qr'),
            height: 48,
          ),
        ] else ...[
          for (final attendee in page) ...[
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 53),
              child: Row(
                children: [
                  Avatar(attendee.name.characters.firstOrNull ?? '?'),
                  space(10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        InkText(attendee.name),
                        gap(3),
                        Caption(attendee.roll),
                      ],
                    ),
                  ),
                  Caption(attendee.time),
                ],
              ),
            ),
            const DashedDivider(),
          ],
          if (fetching) ...[
            gap(12),
            const Caption('LOADING MORE ...', center: true, bold: true),
            gap(12),
          ],
        ],
      ],
    );
  }
}
