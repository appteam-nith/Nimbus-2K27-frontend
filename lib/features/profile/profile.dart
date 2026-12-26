import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/data/session.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/core/widgets/confirm.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/features/profile/theme_selector.dart';
import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';

import 'package:nimbus/features/profile/student_pass.dart';
import 'package:go_router/go_router.dart';

class Profile extends ConsumerStatefulWidget {
  const Profile({super.key, this.variant = ''});
  final String variant;
  @override
  ConsumerState<Profile> createState() => _Profile();
}

class _Profile extends ConsumerState<Profile> {
  @override
  void initState() {
    super.initState();
    if (widget.variant == 'logout') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) logout();
      });
    }
  }

  Future<void> logout() async {
    if (!await confirm(
          context,
          'LOG OUT OF\nNIMBUS?',
          "You'll need your @nith.ac.in account to sign back in.",
          'LOG OUT',
          'CANCEL',
        ) ||
        !mounted) {
      return;
    }
    ref.read(isAdminProvider.notifier).set(false);
    ref.read(isAppTeamProvider.notifier).set(false);
    await ref.read(preferences).setBool('signed', false);
    await ref.read(authRepositoryProvider).logout();
    if (mounted) {
      context.go('/sign-in');
    }
  }

  @override
  Widget build(BuildContext context) {
    final n = context.n;
    final data = ref.watch(appDataProvider);
    final user = data.student, next = data.nextRank;
    return Slip(
      square: true,
      minHeight: 910,
      children: [
        const Caption('PROFILE', bold: true, tracking: 1),
        gap(10),
        StudentPass(user),
        gap(29),
        const DashedDivider(solid: true),
        gap(8),
        const Caption('NEXT RANK', bold: true, tracking: 1),
        gap(8),
        InkText(
          user.rank == 1
              ? 'TOP RANK'
              : user.rank == 0
              ? 'Attend an event to join.'
              : next == null
              ? 'Keep showing up.'
              : '${next.gap} points to reach #${next.rank}',
        ),
        gap(18),
        const DashedDivider(solid: true),
        gap(8),
        const Caption('CLUBS', bold: true, tracking: 1),
        for (final c in user.clubs) ...[
          gap(12),
          LeaderLine(c.name, c.rank == 0 ? '' : '#${c.rank}', n.accent),
        ],
        gap(18),
        const DashedDivider(solid: true),
        gap(8),
        const Caption('RECENT ATTENDANCE', bold: true, tracking: 1),
        for (final a in data.history.take(3)) ...[
          gap(9),
          LeaderLine(
            a.name.replaceAll('Session 3/8', 'S3'),
            '+$checkInPoints',
            n.accent,
          ),
          gap(6),
          const DashedDivider(),
        ],
        Row(
          children: [
            const Spacer(),
            TextLinkButton(
              'See all ${user.attended} >',
              () => context.push('/history'),
            ),
          ],
        ),
        gap(12),
        const DashedDivider(solid: true),
        gap(12),
        ThemeSelector(preview: widget.variant == 'switch'),
        gap(20),
        SecondaryButton('LOG OUT', logout, color: n.danger),
      ],
    );
  }
}
