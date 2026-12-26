import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/session.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/core/widgets/tabs.dart';
import 'package:url_launcher/url_launcher.dart';

class AdminShell extends StatelessWidget {
  const AdminShell(this.index, this.child, {super.key, this.resize = true});
  final int index;
  final Widget child;
  final bool resize;
  @override
  Widget build(BuildContext context) => Scaffold(
    resizeToAvoidBottomInset: resize,
    body: child,
    bottomNavigationBar: ReceiptTabs(
      index,
      (tab) => context.go(
        const ['/admin/events', '/admin/desk', '/admin/profile'][tab],
      ),
      labels: const ['EVENTS', 'DESK', 'PROFILE'],
    ),
  );
}

class AdminHeader extends ConsumerWidget {
  const AdminHeader(this.title, this.subtitle, {super.key, this.badge = false});
  final String title, subtitle;
  final bool badge;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Caption(ref.watch(deskProvider)),
      gap(2),
      Row(
        children: [
          Expanded(child: InkText(title, size: 36)),
          if (badge)
            Sticker(ref.watch(isAppTeamProvider) ? 'ADMIN' : 'ORGANISER'),
        ],
      ),
      gap(4),
      Caption(subtitle),
      gap(12),
    ],
  );
}

void back(BuildContext context, [String fallback = '/admin/desk']) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(fallback);
  }
}

/// Runs [action] and shows why it failed. Returns whether it worked.
Future<bool> attempt(
  BuildContext context,
  Future<void> Function() action,
) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await action();
    return true;
  } on ApiException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(failure(e))));
  } on StateError catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(failure(e))));
  }
  return false;
}

/// A row of choices with one of them on.
class Segments extends StatelessWidget {
  const Segments(
    this.labels,
    this.selected,
    this.choose, {
    super.key,
    this.size = 14,
  });
  final List<String> labels;
  final int selected;
  final ValueChanged<int> choose;
  final double size;
  @override
  Widget build(BuildContext context) {
    final n = context.n;
    return Row(
      children: [
        for (final (i, label) in labels.indexed)
          Expanded(
            child: Semantics(
              button: true,
              selected: i == selected,
              child: GestureDetector(
                onTap: () => choose(i),
                child: Container(
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: i == selected ? n.ink : n.paper,
                    border: Border.all(color: n.ink, width: 1.5),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: InkText(
                      label,
                      size: size,
                      color: i == selected ? n.paper : n.ink,
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Why a list did not load, and a button to try again.
class Problem extends StatelessWidget {
  const Problem(this.text, this.retry, {super.key});
  final String text;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      gap(65),
      Caption(text, center: true),
      gap(24),
      SecondaryButton('TRY AGAIN', retry),
    ],
  );
}

/// How full an event is, or null when the club gave no expected number.
double? turnout(Event e) => e.expected == null ? null : e.count / e.expected!;

String manage(Event e) => '/admin/events/${e.id}';
String editor(Event e) => '${manage(e)}/edit';

class Meter extends StatelessWidget {
  const Meter(this.progress, {super.key, this.height = 10, this.color});
  final double progress, height;
  final Color? color;
  @override
  Widget build(BuildContext context) => Container(
    height: height,
    decoration: BoxDecoration(
      border: Border.all(color: context.n.ink, width: 1.5),
    ),
    alignment: Alignment.centerLeft,
    child: FractionallySizedBox(
      widthFactor: progress.clamp(0, 1),
      child: ColoredBox(
        color: color ?? context.n.accent,
        child: const SizedBox.expand(),
      ),
    ),
  );
}

class NewButton extends StatelessWidget {
  const NewButton({super.key});
  @override
  Widget build(BuildContext context) => PrimaryButton(
    '+ NEW EVENT',
    () => context.push('/admin/events/new'),
    height: 48,
  );
}

/// Opens a web page or the mail app. Shows [problem] when nothing can open it.
Future<void> openLink(BuildContext context, String url, String problem) =>
    attempt(context, () async {
      if (!await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        throw ApiException(0, null, problem);
      }
    });

/// Opens the terms, on the sign-in page and on the Profile page.
Future<void> openTerms(BuildContext context) =>
    openLink(context, termsUrl, 'No browser found. Open $termsUrl');
