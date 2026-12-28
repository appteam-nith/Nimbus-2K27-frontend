import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/widgets/avatar.dart';
import 'package:nimbus/core/widgets/confirm.dart';
import 'package:nimbus/core/widgets/input.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/search.dart';
import 'package:nimbus/features/admin/shell.dart';

/// Picks the winners of an ended event from the students who checked in.
class Winners extends ConsumerStatefulWidget {
  const Winners(this.event, {super.key});
  final Event event;
  @override
  ConsumerState<Winners> createState() => _Winners();
}

class _Winners extends ConsumerState<Winners> {
  final search = TextEditingController();
  late final found = AttendeeSearch(() => setState(() {}));
  List<Winner> declared = const [];

  /// Attendee ids, best place first. People in one place are a team. New
  /// picks go to the last place.
  List<List<String>> places = [[]];
  bool equal = false, loading = true, picking = false, busy = false;
  String? problem;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    found.dispose();
    search.dispose();
    super.dispose();
  }

  Future<void> load() async {
    problem = null;
    final admin = ref.read(adminRepositoryProvider);
    try {
      final answers = await Future.wait<Object>([
        admin.winners(widget.event.id),
        admin.guests(widget.event.id),
      ]);
      declared = answers[0] as List<Winner>;
      found.all = answers[1] as List<Attendee>;
      picking = declared.isEmpty;
    } on StateError catch (e) {
      problem = failure(e);
    } on ApiException catch (e) {
      problem = failure(e);
    }
    if (mounted) setState(() => loading = false);
  }

  int placeOf(String id) => places.indexWhere((p) => p.contains(id));

  void toggle(String id) => setState(() {
    if (placeOf(id) < 0) {
      places.last.add(id);
      return;
    }
    for (final place in places) {
      place.remove(id);
    }
    places = [
      for (final place in places)
        if (place.isNotEmpty) place,
    ];
    if (places.isEmpty) places = [[]];
  });

  Future<void> declare() async {
    final filled = places.where((p) => p.isNotEmpty).toList();
    final count = filled.fold(0, (sum, p) => sum + p.length);
    final ok = await confirm(
      context,
      'DECLARE\nWINNERS?',
      '$count student${count == 1 ? '' : 's'} in ${filled.length} place${filled.length == 1 ? '' : 's'} '
          'get${count == 1 ? 's' : ''} the points now.'
          '${declared.isEmpty ? '' : ' The winners declared before lose theirs.'}',
      'DECLARE',
      'GO BACK',
    );
    if (!ok || !mounted) return;
    setState(() => busy = true);
    final done = await attempt(
      context,
      () => ref
          .read(adminRepositoryProvider)
          .declareWinners(
            widget.event.id,
            filled,
            equal: equal,
            replace: declared.isNotEmpty,
          ),
    );
    if (done) {
      await load();
      if (mounted) {
        await ref.read(appDataProvider.notifier).refresh(const {Part.points});
      }
    }
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.event;
    final AttendeeSearch(all: guests, :results) = found;
    final choose = !loading && problem == null && picking && guests.isNotEmpty;
    final chosen = {
      for (final (i, ids) in places.indexed)
        for (final id in ids) id: i + 1,
    };
    return Slip(
      backInset: 10,
      header: [
        BackLink(() => back(context, '/admin/events?state=past'), inset: 10),
        const InkText('WINNERS', size: 36),
        gap(4),
        Caption('${e.title} · ${e.tier.pool} points to share'),
        gap(10),
        if (choose) ...[
          Segments(
            const ['RANKED', 'EQUAL SHARE'],
            equal ? 1 : 0,
            (i) => setState(() => equal = i == 1),
            size: 12,
          ),
          gap(8),
          InputField(
            '',
            search,
            hint: 'Search name or roll no.',
            onChanged: found.type,
          ),
          gap(6),
        ],
      ],
      bottom: [
        if (choose) ...[
          gap(8),
          Caption(
            'Adding to place ${places.length}. People in the same place are one team and each get its full points.',
          ),
          gap(8),
          Row(
            children: [
              Expanded(
                child: SecondaryButton(
                  'NEXT PLACE',
                  places.last.isEmpty
                      ? null
                      : () => setState(() => places.add([])),
                  height: 44,
                ),
              ),
              space(10),
              Expanded(
                child: PrimaryButton(
                  busy ? 'SAVING ...' : 'DECLARE',
                  busy || places.first.isEmpty ? null : declare,
                  height: 44,
                ),
              ),
            ],
          ),
          gap(6),
        ],
      ],
      itemCount: choose ? results.length : 0,
      itemBuilder: (_, i) => row(results[i], chosen[results[i].id]),
      children: [
        if (loading) ...[
          gap(20),
          const Caption('LOADING ...', center: true, bold: true),
        ] else if (problem case final text?)
          Problem(text, () {
            setState(() => loading = true);
            load();
          })
        else if (!picking) ...[
          const DashedDivider(solid: true),
          gap(8),
          for (final winner in declared) ...[
            gap(10),
            LeaderLine(winner.name, '+${winner.points}', context.n.accent),
            gap(10),
            const DashedDivider(),
          ],
          gap(24),
          if (guests.isNotEmpty)
            SecondaryButton(
              'CHANGE WINNERS',
              () => setState(() {
                picking = true;
                places = [[]];
              }),
              height: 48,
            ),
        ] else if (guests.isEmpty) ...[
          gap(65),
          const BlankReceipt(
            'NOBODY\nCHECKED IN.',
            'Winners are picked from the students who checked in.',
          ),
        ],
      ],
    );
  }

  Widget row(Attendee guest, int? place) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        button: true,
        selected: place != null,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => toggle(guest.id),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 53),
            child: Row(
              children: [
                Avatar(guest.name.characters.firstOrNull ?? '?'),
                space(10),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      InkText(guest.name),
                      gap(3),
                      Caption(guest.roll),
                    ],
                  ),
                ),
                if (place != null) Sticker('PLACE $place', solid: true),
              ],
            ),
          ),
        ),
      ),
      const DashedDivider(),
    ],
  );
}
