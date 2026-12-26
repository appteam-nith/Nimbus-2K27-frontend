import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/time.dart';
import 'package:nimbus/features/admin/shell.dart';

class SignIn extends StatelessWidget {
  const SignIn({
    super.key,
    required this.login,
    required this.session,
    required this.now,
    this.state = '',
    this.detail = '',
    this.loginAsAdmin,
    this.loginAsAppTeam,
  });
  final VoidCallback login;

  /// Who just signed in. Shown in the `success` state.
  final Session session;
  final DateTime now;

  /// Demo data only. A long press on the logo signs in as a club organizer,
  /// a double tap as the app team.
  final VoidCallback? loginAsAdmin, loginAsAppTeam;
  final String state;

  /// The refused account in the `rejected` state, or the reason in `error`.
  final String detail;
  @override
  Widget build(BuildContext context) {
    final n = context.n;
    final busy = state.startsWith('loading'),
        success = state == 'success',
        offline = state == 'offline',
        failed = offline || state == 'error';
    if (state == 'rejected') return Rejected(login, detail, now);
    return Scaffold(
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          20,
          MediaQuery.paddingOf(context).top.clamp(60, 100),
          20,
          40,
        ),
        child: ReceiptPaper(
          padding: const EdgeInsets.fromLTRB(24, 36, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SignHeader(
                now,
                onLongPress: loginAsAdmin,
                onDoubleTap: loginAsAppTeam,
              ),
              gap(21),
              const DashedDivider(),
              gap(20),
              InkText(
                success
                    ? 'SIGNED IN,\n${session.name.split(' ').first.toUpperCase()}.'
                    : 'BE THERE.\nGET COUNTED.',
                size: 32,
                height: 1.19,
              ),
              gap(8),
              SizedBox(
                height: 56,
                child: InkText(
                  success
                      ? session.email
                      : 'Use your @nith.ac.in Google account.',
                  color: n.muted,
                  bold: false,
                  height: 1.43,
                ),
              ),
              const DashedDivider(),
              gap(16),
              for (final row in [
                ('1st SIGN-IN', '+$signInPoints PTS'),
                ('EVERY EVENT', '+$checkInPoints PTS'),
                ('EXCUSES', '0'),
              ])
                SizedBox(
                  height: 24,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: LeaderLine(
                      row.$1,
                      row.$2,
                      row.$1 == 'EXCUSES' ? null : n.accent,
                      13,
                    ),
                  ),
                ),
              gap(7),
              const DashedDivider(),
              gap(24),
              AnimatedSwitcher(
                duration: Motion.toggle,
                child: busy
                    ? Container(
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: n.skeleton,
                          border: Border.all(color: n.muted, width: 2),
                        ),
                        child: const InkText('SIGNING IN …'),
                      )
                    : failed
                    ? SecondaryButton('TRY AGAIN', login)
                    : success
                    ? PrimaryButton('CONTINUE', login)
                    : GoogleButton(login),
              ),
              gap(16),
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 34),
                child: Align(
                  alignment: Alignment.topCenter,
                  child: Caption(
                    busy
                        ? '${state == 'loading' ? '[#####-----]' : '[########--]'}  CHECKING @NITH.AC.IN'
                        : offline
                        ? 'NO CONNECTION. Check your network, then try again.'
                        : failed
                        ? detail
                        : success
                        ? 'Verified with your @nith.ac.in account.'
                        : 'Only NIT Hamirpur student accounts can sign in.',
                    color: failed ? n.warning : null,
                    center: true,
                  ),
                ),
              ),
              Center(
                child: TextLinkButton(
                  'By signing in you accept the terms',
                  () => openTerms(context),
                  size: 12,
                ),
              ),
              gap(8),
              const DashedDivider(),
              gap(20),
              const Center(child: Barcode(width: 160, height: 34)),
              gap(8),
              const Center(child: Caption('TXN 0000 · NO SHOW, NO POINTS.')),
              gap(18),
              const Center(child: InkText('*** KEEP THIS SLIP ***', size: 12)),
            ],
          ),
        ),
      ),
    );
  }
}

class SignHeader extends StatelessWidget {
  const SignHeader(this.now, {super.key, this.onLongPress, this.onDoubleTap});
  final DateTime now;
  final VoidCallback? onLongPress, onDoubleTap;
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      GestureDetector(
        onLongPress: onLongPress,
        onDoubleTap: onDoubleTap,
        child: const NimbusLogo(96),
      ),
      Text(
        'NO. 0000\n${dayLabel(now).toUpperCase()}\n${clockLabel(now)}',
        textAlign: TextAlign.right,
        style: printStyle(12, bold: false, height: 1.5, color: context.n.muted),
      ),
    ],
  );
}

class Rejected extends StatelessWidget {
  const Rejected(this.retry, this.email, this.now, {super.key});
  final VoidCallback retry;
  final String email;
  final DateTime now;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(11, 44, 11, 44),
      child: ReceiptPaper(
        padding: const EdgeInsets.all(21),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SignHeader(now),
            gap(18),
            const DashedDivider(),
            gap(34),
            Stack(
              children: [
                const InkText("THAT\nACCOUNT\nISN'T\nSUPPORTED.", size: 32),
                Align(
                  alignment: Alignment.topRight,
                  child: Sticker(
                    'NOT ELIGIBLE',
                    angle: -.07,
                    stamp: true,
                    color: context.n.danger,
                  ),
                ),
              ],
            ),
            gap(24),
            const InkText(
              "Personal accounts can't sign in. Use your college email, or ask at the help desk.",
              bold: false,
              height: 1.4,
            ),
            gap(16),
            const DashedDivider(),
            gap(12),
            const Caption('ACCOUNT', bold: true),
            InkText(email),
            gap(30),
            PrimaryButton('TRY ANOTHER ACCOUNT', retry),
            gap(18),
            const Center(child: Caption('Help desk, Main Auditorium lobby')),
            gap(24),
            const DashedDivider(),
            gap(54),
            const Center(child: Caption('TXN 0000 · REJECTED')),
          ],
        ),
      ),
    ),
  );
}
