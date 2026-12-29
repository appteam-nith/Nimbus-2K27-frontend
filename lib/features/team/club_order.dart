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
import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/repositories/contracts.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/features/admin/club_picture.dart';
import 'package:nimbus/features/admin/shell.dart';

/// The club leaderboard as the app team arranges it. Clubs have no points.
class ClubOrder extends ConsumerStatefulWidget {
  const ClubOrder({super.key});
  @override
  ConsumerState<ClubOrder> createState() => _ClubOrder();
}

class _ClubOrder extends ConsumerState<ClubOrder> {
  final name = TextEditingController();
  List<ClubItem> clubs = const [];
  bool loading = true, busy = false;
  String? problem;
  AppTeamRepository get team => ref.read(appTeamRepositoryProvider);

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> load() async {
    problem = null;
    try {
      clubs = await team.clubs();
    } on StateError catch (e) {
      problem = failure(e);
    } on ApiException catch (e) {
      problem = failure(e);
    }
    if (mounted) setState(() => loading = false);
  }

  /// One change at a time, because each one depends on the order before it.
  Future<void> change(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    if (await attempt(context, action)) await load();
    if (!mounted) return;
    setState(() => busy = false);
    await ref.read(appDataProvider.notifier).refresh(const {Part.clubs});
  }

  Future<void> add() async {
    final club = name.text.trim();
    if (club.isEmpty) return;
    await change(() async {
      await team.addClub(club);
      name.clear();
    });
  }

  Future<void> remove(ClubItem club) async {
    if (await confirm(
          context,
          'REMOVE\nTHIS CLUB?',
          '${club.name} leaves the leaderboard. Its events and the points of its students stay.',
          'REMOVE CLUB',
          'KEEP CLUB',
        ) &&
        mounted) {
      await change(() => team.removeClub(club.id));
    }
  }

  Future<void> picture(ClubItem club) async {
    if (busy) return;
    setState(() => busy = true);
    if (await changeClubPicture(context, ref, club.id)) await load();
    if (mounted) setState(() => busy = false);
  }

  Widget action(String label, Widget icon, VoidCallback? tap) => IconButton(
    tooltip: label,
    onPressed: busy ? null : tap,
    constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
    padding: EdgeInsets.zero,
    icon: icon,
  );

  Widget arrow(bool up, bool enabled) => RotatedBox(
    quarterTurns: up ? 3 : 1,
    child: glyph(Mark.next, enabled ? context.n.ink : context.n.hairline, 20),
  );

  @override
  Widget build(BuildContext context) => Slip(
    backInset: 10,
    header: [
      BackLink(() => back(context), inset: 10),
      const InkText('CLUB RANKING', size: 32),
      gap(4),
      const Caption('Students see this order. Tap a picture to change it.'),
      gap(6),
    ],
    bottom: [
      gap(10),
      InputField('', name, hint: 'Name of a new club'),
      gap(8),
      SecondaryButton('+ ADD CLUB', busy ? null : add, height: 44),
      gap(6),
    ],
    itemCount: loading || problem != null ? 0 : clubs.length,
    itemBuilder: (_, i) => row(i, clubs[i]),
    children: [
      if (loading) ...[
        gap(20),
        const Caption('LOADING CLUBS ...', center: true, bold: true),
      ] else if (problem case final text?)
        Problem(text, () {
          setState(() => loading = true);
          load();
        }),
    ],
  );

  Widget row(int i, ClubItem club) => Column(
    key: ValueKey(club.id),
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          SizedBox(width: 26, child: Caption('${i + 1}', bold: true)),
          action(
            'Change the picture of ${club.name}',
            ClubLogo(club.name, club.logo, size: 32),
            () => picture(club),
          ),
          space(8),
          Expanded(child: InkText(club.name)),
          action(
            'Move ${club.name} up',
            arrow(true, i > 0),
            i == 0
                ? null
                : () => change(() => team.moveClub(club.id, up: true)),
          ),
          action(
            'Move ${club.name} down',
            arrow(false, i < clubs.length - 1),
            i == clubs.length - 1
                ? null
                : () => change(() => team.moveClub(club.id, up: false)),
          ),
          action(
            'Remove ${club.name}',
            InkText('×', size: 20, color: context.n.danger),
            () => remove(club),
          ),
        ],
      ),
      const DashedDivider(),
    ],
  );
}
