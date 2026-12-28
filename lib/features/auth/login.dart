import 'package:nimbus/data/session.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/core/motion/motion.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/clock.dart';
import 'package:nimbus/data/mock/fixtures.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/repositories/contracts.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/features/auth/sign_in.dart';

class Login extends ConsumerStatefulWidget {
  const Login(this.initial, {super.key});
  final String initial;
  @override
  ConsumerState<Login> createState() => _Login();
}

class _Login extends ConsumerState<Login> {
  late String state = widget.initial;

  /// The refused account, or why sign-in failed.
  String detail = personalEmail;
  Session? session;

  Future<void> login({bool admin = false, bool appTeam = false}) async {
    if (state.isEmpty || state == 'offline') {
      ref.read(demoProvider)
        ?..admin = admin
        ..appTeam = appTeam;
    }
    if (state == 'rejected') {
      setState(() => state = '');
      return;
    }
    if (state == 'success') {
      await enter();
      return;
    }
    setState(() => state = 'loading');
    Future<void>.delayed(Motion.beat, () {
      if (mounted && state == 'loading') setState(() => state = 'loading2');
    });
    try {
      final result = await ref.read(authRepositoryProvider).login();
      if (!mounted) return;
      // The role comes from the sign-in result, not from the screen.
      ref.read(isAdminProvider.notifier).set(result.admin);
      ref.read(isAppTeamProvider.notifier).set(result.appTeam);
      setState(() {
        session = result;
        state = 'success';
      });
      if (ref.read(apiProvider) == null) {
        await Future<void>.delayed(Motion.beat);
      }
      if (mounted) await enter();
    } on SignInCancelled {
      if (mounted) setState(() => state = '');
    } on SignInRejected catch (e) {
      fail('rejected', e.email);
    } on ApiException catch (e) {
      fail('error', e.message);
    } on StateError {
      fail('offline');
    }
  }

  void fail(String next, [String? reason]) {
    if (!mounted) return;
    setState(() {
      state = next;
      detail = reason ?? detail;
    });
  }

  Future<void> enter() async {
    await ref.read(preferences).setBool('signed', true);
    if (mounted) {
      context.go(ref.read(isAdminProvider) ? '/admin/desk' : '/events');
    }
  }

  @override
  Widget build(BuildContext context) => SignIn(
    login: login,
    state: state,
    detail: detail,
    session: session ?? demoSession,
    now: ref.watch(nowProvider)(),
    loginAsAdmin: ref.watch(apiProvider) == null
        ? () => login(admin: true)
        : null,
    loginAsAppTeam: ref.watch(apiProvider) == null
        ? () => login(admin: true, appTeam: true)
        : null,
  );
}
