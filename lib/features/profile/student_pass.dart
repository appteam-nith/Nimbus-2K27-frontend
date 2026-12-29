import 'package:flutter/material.dart';
import 'package:nimbus/core/widgets/avatar.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:nimbus/data/models/models.dart';

class StudentPass extends StatelessWidget {
  const StudentPass(this.user, {super.key});
  final User user;
  @override
  Widget build(BuildContext context) {
    final n = context.n;
    final white = Palette.white;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: n.dark ? n.card : Palette.black,
        border: Border.all(color: n.ink, width: 2),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Stack(
        children: [
          Positioned(
            right: 0,
            bottom: 0,
            child: NimbusLogo(120, color: white.withValues(alpha: .07)),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  NimbusLogo(24, color: white),
                  const Spacer(),
                  Caption(
                    'STUDENT PASS',
                    color: white,
                    bold: true,
                    tracking: 1,
                  ),
                ],
              ),
              gap(16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: InkText(
                      user.name.toUpperCase().replaceFirst(' ', '\n'),
                      size: 36,
                      height: 1.06,
                      color: white,
                    ),
                  ),
                  space(8),
                  Avatar(user.id, size: 60, color: white),
                ],
              ),
              gap(6),
              Caption(user.course, color: white),
              gap(2),
              Caption(
                user.roll.isEmpty
                    ? 'Roll no. not added'
                    : 'Roll no. ${user.roll}',
                color: white,
              ),
              gap(16),
              DashedDivider(color: white.withValues(alpha: .5)),
              gap(12),
              Row(
                children: [
                  for (final stat in [
                    ('POINTS', '${user.points}'),
                    ('RANK', user.rank == 0 ? '–' : '#${user.rank}'),
                    ('ATTENDED', '${user.attended}'),
                  ])
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Caption(stat.$1, color: white),
                          gap(4),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            child: InkText(
                              stat.$2,
                              size: 38,
                              color: stat.$1 == 'RANK'
                                  ? Palette.carbon[4]
                                  : white,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              gap(15),
              Row(
                children: [
                  Barcode(width: 120, height: 22, color: white),
                  const Spacer(),
                  Caption('TXN 0038', color: white),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
