import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/widgets/avatar.dart';
import 'package:nimbus/core/widgets/input.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/features/admin/shell.dart';

/// `ORGANISER`, the word the app shows for a role.
String roleLabel(Role role) => switch (role) {
  Role.student => 'STUDENT',
  Role.organizer => 'ORGANISER',
  Role.admin => 'ADMIN',
};

/// Every account, to search and open.
class Accounts extends ConsumerStatefulWidget {
  const Accounts({super.key});
  @override
  ConsumerState<Accounts> createState() => _Accounts();
}

class _Accounts extends ConsumerState<Accounts> {
  final search = TextEditingController();
  Timer? typing;
  Role? role;
  List<Account> accounts = const [];
  int total = 0;
  bool loading = true;
  String? problem;

  /// Goes up with every new search, so that a slow old answer is ignored.
  int asked = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    typing?.cancel();
    search.dispose();
    super.dispose();
  }

  Future<void> load({bool more = false}) async {
    final ask = ++asked;
    setState(() {
      loading = true;
      problem = null;
      if (!more) accounts = const [];
    });
    String? failed;
    try {
      final page = await ref
          .read(appTeamRepositoryProvider)
          .accounts(
            search: search.text.trim(),
            role: role,
            offset: accounts.length,
          );
      if (!mounted || ask != asked) return;
      accounts = [...accounts, ...page.accounts];
      total = page.total;
    } on StateError catch (e) {
      failed = failure(e);
    } on ApiException catch (e) {
      failed = failure(e);
    }
    if (!mounted || ask != asked) return;
    setState(() {
      loading = false;
      problem = failed;
    });
  }

  void type(String _) {
    typing?.cancel();
    typing = Timer(const Duration(milliseconds: 350), load);
  }

  Future<void> open(Account account) async {
    await context.push('/admin/team/users/${account.id}');
    // Its role or status may be different now.
    if (mounted) await load();
  }

  @override
  Widget build(BuildContext context) => Slip(
    backInset: 10,
    header: [
      BackLink(() => back(context), inset: 10),
      const InkText('USERS', size: 36),
      gap(4),
      const Caption('Change a role, block an account or reverse points'),
      gap(10),
      InputField(
        '',
        search,
        hint: 'Search name, email or roll no.',
        onChanged: type,
      ),
      gap(8),
      Segments(
        ['ALL', for (final r in Role.values) roleLabel(r)],
        role == null ? 0 : role!.index + 1,
        (i) {
          role = i == 0 ? null : Role.values[i - 1];
          load();
        },
        size: 12,
      ),
      gap(6),
    ],
    bottom: [
      if (accounts.isNotEmpty) ...[
        gap(8),
        Caption('Showing ${accounts.length} of $total'),
        gap(6),
      ],
    ],
    onEnd: () {
      if (!loading && problem == null && accounts.length < total) {
        load(more: true);
      }
    },
    itemCount: accounts.length,
    itemBuilder: (_, i) => row(accounts[i]),
    after: [
      if (loading) ...[
        gap(20),
        const Caption('LOADING USERS ...', center: true, bold: true),
        gap(20),
      ] else if (problem case final text?)
        Problem(text, () => load(more: accounts.isNotEmpty))
      else if (accounts.isEmpty) ...[
        gap(65),
        const BlankReceipt('NOBODY\nFOUND.', 'Try another name or role.'),
      ],
    ],
    children: const [],
  );

  Widget row(Account a) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => open(a),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: [
              Avatar(initials(a.name).characters.firstOrNull ?? '?'),
              space(10),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkText(a.name),
                    gap(3),
                    Caption(a.club.isEmpty ? a.email : a.club),
                  ],
                ),
              ),
              if (!a.active)
                Caption('BLOCKED', color: context.n.danger, bold: true)
              else if (a.role != Role.student)
                Caption(roleLabel(a.role), color: context.n.accent, bold: true),
            ],
          ),
        ),
      ),
      const DashedDivider(),
    ],
  );
}
