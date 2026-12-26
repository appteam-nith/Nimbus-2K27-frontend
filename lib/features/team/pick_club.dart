import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/features/admin/shell.dart';

/// Asks which club. Null when none was picked.
Future<ClubItem?> pickClub(BuildContext context, WidgetRef ref) async {
  var clubs = const <ClubItem>[];
  final loaded = await attempt(
    context,
    () async => clubs = await ref.read(appTeamRepositoryProvider).clubs(),
  );
  if (!loaded || !context.mounted) return null;
  return showModalBottomSheet<ClubItem>(
    context: context,
    backgroundColor: context.n.paper,
    builder: (context) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final club in clubs)
            ListTile(
              title: InkText(club.name),
              onTap: () => Navigator.pop(context, club),
            ),
        ],
      ),
    ),
  );
}
