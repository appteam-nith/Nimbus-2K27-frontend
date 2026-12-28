import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/widgets/confirm.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/repositories/contracts.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/data/session.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/time.dart';
import 'package:nimbus/features/admin/shell.dart';
import 'package:nimbus/features/team/accounts.dart';
import 'package:nimbus/features/team/pick_club.dart';

/// One account: its role, whether it is blocked, and its points.
class AccountPage extends ConsumerStatefulWidget {
  const AccountPage(this.id, {super.key});
  final String id;
  @override
  ConsumerState<AccountPage> createState() => _AccountPage();
}

class _AccountPage extends ConsumerState<AccountPage> {
  ({Account account, int points, List<PointsEntry> entries})? data;
  String? problem;
  bool busy = false;
  AppTeamRepository get team => ref.read(appTeamRepositoryProvider);

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      data = await team.account(widget.id);
      problem = null;
    } on StateError catch (e) {
      problem = failure(e);
    } on ApiException catch (e) {
      problem = failure(e);
    }
    if (mounted) setState(() {});
  }

  /// Asks first, then makes the change and shows the result.
  Future<bool> change(
    String title,
    String message,
    String yes,
    Future<void> Function() action,
  ) async {
    if (busy ||
        !await confirm(context, title, message, yes, 'CANCEL') ||
        !mounted) {
      return false;
    }
    setState(() => busy = true);
    final done = await attempt(context, action);
    if (done) await load();
    if (mounted) setState(() => busy = false);
    return done;
  }

  Future<void> setRole(Account a, Role role) async {
    if (busy || role == a.role && role != Role.organizer) return;
    ClubItem? club;
    if (role == Role.organizer) {
      club = await pickClub(context, ref);
      if (club == null || !mounted) return;
    }
    await change(
      'MAKE\n${roleLabel(role)}?',
      '${switch (role) {
        Role.student => '${a.name} loses the club side of the app.',
        Role.organizer => '${a.name} will run events for ${club!.name}.',
        Role.admin => '${a.name} will be able to change everything, for every club.',
      }} They have to sign in again.',
      'CHANGE ROLE',
      () => team.setRole(a.id, role, clubId: club?.id),
    );
  }

  Future<void> reverse(PointsEntry entry) async {
    final done = await change(
      'REVERSE\n${entry.amount} POINTS?',
      '${data!.account.name} loses the points for ${entry.title}. This cannot be undone.',
      'REVERSE POINTS',
      () => team.reversePoints(entry.id),
    );
    if (done && mounted) {
      await ref.read(appDataProvider.notifier).refresh(const {Part.points});
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = context.n, data = this.data;
    return Scaffold(
      body: Slip(
        backInset: 10,
        minHeight: 756,
        itemCount: data?.entries.length ?? 0,
        itemBuilder: (_, i) => line(data!.entries[i]),
        children: [
          BackLink(() => back(context, '/admin/team/users'), inset: 10),
          if (data == null)
            problem == null
                ? const Caption('LOADING ...', bold: true)
                : Problem(problem!, load)
          else ...[
            InkText(data.account.name.toUpperCase(), size: 32),
            gap(4),
            Caption(data.account.email),
            gap(14),
            const DashedDivider(solid: true),
            gap(12),
            if (data.account.roll.isNotEmpty) ...[
              LeaderLine('ROLL NO.', data.account.roll, null, 12),
              gap(8),
            ],
            LeaderLine('ROLE', roleLabel(data.account.role), null, 12),
            gap(8),
            if (data.account.club.isNotEmpty) ...[
              LeaderLine('CLUB', data.account.club, null, 12),
              gap(8),
            ],
            LeaderLine(
              'STATUS',
              data.account.active ? 'ACTIVE' : 'BLOCKED',
              data.account.active ? n.success : n.danger,
              12,
            ),
            gap(8),
            LeaderLine('POINTS', '${data.points}', n.accent, 12),
            gap(18),
            ...controls(data.account),
            gap(20),
            const DashedDivider(solid: true),
            gap(12),
            const Caption('POINTS HISTORY', bold: true),
            gap(8),
            if (data.entries.isEmpty) const Caption('No points yet.'),
          ],
        ],
      ),
    );
  }

  List<Widget> controls(Account a) {
    if (a.email == ref.watch(sessionProvider)?.email) {
      return const [
        Caption('This is your account. Another admin has to change it.'),
      ];
    }
    return [
      Segments(
        [for (final role in Role.values) roleLabel(role)],
        a.role.index,
        (i) => setRole(a, Role.values[i]),
        size: 12,
      ),
      if (a.role == Role.organizer) ...[
        gap(6),
        const Caption('Tap ORGANISER again to change the club.'),
      ],
      gap(10),
      SecondaryButton(
        a.active ? 'BLOCK ACCOUNT' : 'UNBLOCK ACCOUNT',
        busy
            ? null
            : () => change(
                a.active ? 'BLOCK THIS\nACCOUNT?' : 'UNBLOCK THIS\nACCOUNT?',
                a.active
                    ? '${a.name} is signed out and cannot sign in until you unblock the account.'
                    : '${a.name} can sign in again.',
                a.active ? 'BLOCK' : 'UNBLOCK',
                () => team.setActive(a.id, !a.active),
              ),
        height: 44,
        color: a.active ? context.n.danger : context.n.ink,
      ),
    ];
  }

  Widget line(PointsEntry entry) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      gap(10),
      Row(
        children: [
          Expanded(child: InkText(entry.title)),
          space(8),
          InkText(
            '${entry.amount > 0 ? '+' : ''}${entry.amount}',
            color: entry.amount > 0 ? context.n.accent : context.n.danger,
          ),
        ],
      ),
      Row(
        children: [
          Expanded(child: Caption('${dayLabel(entry.at)} · ${entry.reason}')),
          if (entry.reversible)
            TextLinkButton(
              'REVERSE',
              () => reverse(entry),
              size: 12,
              color: context.n.danger,
            )
          else
            gap(44),
        ],
      ),
      const DashedDivider(),
    ],
  );
}
