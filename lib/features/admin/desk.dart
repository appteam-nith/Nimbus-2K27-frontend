import 'package:nimbus/data/app_data.dart';
import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nimbus/data/clock.dart';
import 'package:nimbus/data/session.dart';
import 'package:nimbus/data/time.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/features/admin/club_picture.dart';
import 'package:nimbus/features/admin/shell.dart';

class Desk extends ConsumerWidget {
  const Desk({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final managed = ref.watch(appDataProvider).managed;
    final active = managed.where((e) => e.status == Status.live).firstOrNull;
    final planned = managed
        .where((e) => [Status.upcoming, Status.draft].contains(e.status))
        .toList();
    final upcoming = planned.take(3);
    // The app team changes every picture on the club ranking page.
    final ownClub = ref.watch(isAppTeamProvider)
        ? null
        : ref.watch(sessionProvider)?.clubId;
    final now = ref.watch(nowProvider)(), today = dayLabel(now);
    final checkins = managed
        .where((e) => e.day == today)
        .fold(0, (sum, e) => sum + e.count);
    return Slip(
      children: [
        AdminHeader(
          'DESK',
          '$today · ${planned.length} coming up',
          badge: true,
        ),
        const DashedDivider(solid: true),
        gap(12),
        Row(
          children: [
            for (final stat in [
              ('CHECK-INS', '$checkins'),
              ('EVENTS', '${planned.length}'),
              ('LIVE NOW', '${active?.count ?? 0}'),
            ]) ...[
              if (stat.$1 != 'CHECK-INS') ...[
                Container(height: 50, width: 1, color: context.n.hairline),
                space(8),
              ],
              Expanded(
                child: StatBlock(stat.$1, stat.$2, size: 28, inverse: true),
              ),
            ],
          ],
        ),
        gap(12),
        const DashedDivider(solid: true),
        if (ownClub != null) ...[
          ClubPicture(ownClub),
          const DashedDivider(solid: true),
        ],
        if (active != null) ...[
          gap(16),
          const LeaderLine('LIVE NOW', '', null, 12),
          gap(10),
          LiveCard(active),
        ],
        Semantics(
          button: true,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => context.go('/admin/events'),
            child: const Padding(
              padding: EdgeInsets.only(top: 18, bottom: 13),
              child: LeaderLine('UPCOMING', '', null, 12),
            ),
          ),
        ),
        for (final e in upcoming)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => context.push(editor(e)),
            child: Column(
              children: [
                gap(e == upcoming.first ? 1 : 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 80, child: Caption(e.time, bold: true)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          InkText(e.title),
                          gap(3),
                          Row(
                            children: [
                              Expanded(child: Caption(e.venue)),
                              EventStatus(e),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                gap(10),
                const DashedDivider(),
              ],
            ),
          ),
        if (ref.watch(isAppTeamProvider)) ...[
          gap(18),
          const LeaderLine('APP TEAM', '', null, 12),
          gap(10),
          for (final (label, path) in const [
            ('USERS, ROLES AND POINTS', '/admin/team/users'),
            ('CLUB RANKING', '/admin/team/clubs'),
          ]) ...[
            SecondaryButton(label, () => context.push(path), height: 44),
            gap(8),
          ],
        ],
        gap(30),
        const NewButton(),
        gap(18),
        Caption('*** ${ref.watch(deskProvider)} ***', center: true, bold: true),
      ],
    );
  }
}

class LiveCard extends StatelessWidget {
  const LiveCard(this.event, {super.key});
  final Event event;
  @override
  Widget build(BuildContext context) {
    final n = context.n;
    final path = manage(event);
    return GestureDetector(
      onTap: () => context.push(path),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
            decoration: BoxDecoration(
              border: Border.all(color: n.ink, width: 2),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkText(event.title, size: 16),
                gap(3),
                Caption('${event.venue} · ${event.time} – ${event.end}'),
                gap(8),
                Row(
                  children: [
                    InkText('${event.count}', size: 28),
                    space(10),
                    const Caption('checked in'),
                    if (turnout(event) case final part?) ...[
                      space(36),
                      Expanded(child: Meter(part)),
                    ],
                  ],
                ),
                gap(10),
                Row(
                  children: [
                    Expanded(
                      child: PrimaryButton(
                        'SHOW QR',
                        () => context.push('$path/qr'),
                        height: 44,
                      ),
                    ),
                    space(6),
                    Expanded(
                      child: SecondaryButton(
                        'END EVENT',
                        () => context.push('$path?state=end'),
                        color: n.danger,
                        height: 44,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Positioned(
            top: -10,
            right: 2,
            child: Sticker('LIVE', solid: true, color: n.danger),
          ),
        ],
      ),
    );
  }
}

class EventStatus extends StatelessWidget {
  const EventStatus(this.event, {super.key});
  final Event event;
  @override
  Widget build(BuildContext context) {
    final n = context.n;
    final (label, color) = switch (event.status) {
      Status.live => ('LIVE', n.danger),
      Status.draft => ('DRAFT', n.warning),
      Status.cancelled => ('CANCELLED', n.danger),
      Status.ended => ('ENDED', n.muted),
      _ => ('PUBLISHED', n.success),
    };
    return Caption(label, color: color, bold: true);
  }
}
