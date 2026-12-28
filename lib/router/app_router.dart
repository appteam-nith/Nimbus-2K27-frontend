import 'package:nimbus/data/session.dart';
import 'package:nimbus/features/admin/attendees.dart';
import 'package:nimbus/features/admin/code_screen.dart';
import 'package:nimbus/features/admin/manage.dart';
import 'package:nimbus/features/admin/winners.dart';
import 'package:nimbus/features/team/account_page.dart';
import 'package:nimbus/features/team/accounts.dart';
import 'package:nimbus/features/team/club_order.dart';
import 'package:nimbus/features/admin/receipt.dart';
import 'package:nimbus/features/admin/event_form.dart';
import 'package:nimbus/features/admin/event_list.dart';
import 'package:nimbus/features/admin/desk.dart';
import 'package:nimbus/features/admin/shell.dart';
import 'package:nimbus/features/profile/profile.dart';
import 'package:nimbus/features/history/history.dart';
import 'package:nimbus/features/leaderboard/board.dart';
import 'package:nimbus/features/scanner/capture.dart';
import 'package:nimbus/features/checkin/pass.dart';
import 'package:nimbus/features/events/events.dart';
import 'package:nimbus/features/events/details.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/features/auth/login.dart';
import 'package:nimbus/features/launch/launch.dart';
import 'package:nimbus/dev/state_gallery.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/core/motion/motion.dart';
import 'package:nimbus/core/motion/transitions.dart';
import 'package:nimbus/core/widgets/tabs.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/clock.dart';

/// The event a route names, from the loaded app data.
Event eventOf(Ref ref, String id) =>
    ref.read(appDataProvider).find(id) ?? Event(id, '', '', '');

final routerProvider = Provider<GoRouter>((ref) {
  final prefs = ref.watch(preferences);
  final api = ref.watch(apiProvider);
  final router = GoRouter(
    initialLocation: '/launch',
    // The server can end the session. The app then returns to sign-in.
    refreshListenable: api?.session,
    redirect: (context, state) {
      final path = state.uri.path;
      if (path == '/launch' ||
          path == '/sign-in' ||
          kDebugMode && path == '/dev/states') {
        return null;
      }
      if (!(prefs.getBool('signed') ?? false) ||
          api != null && api.session.value == null) {
        return '/sign-in';
      }
      if (path.startsWith('/admin') && !ref.read(isAdminProvider)) {
        return '/events';
      }
      if (path.startsWith('/admin/team') && !ref.read(isAppTeamProvider)) {
        return '/admin/desk';
      }
      return null;
    },
    routes: [
      screen('/launch', (s) => Launch(variant(s))),
      screen(
        '/sign-in',
        (s) => Login(variant(s)),
        duration: const Duration(milliseconds: 400),
      ),
      screen(
        '/scan',
        (s) => Capture(s.uri.queryParameters['id'] ?? 'showcase', variant(s)),
        from: const Offset(0, 1),
      ),
      screen(
        '/checkin/:id',
        (s) => Pass(
          eventOf(ref, s.pathParameters['id']!),
          freeze: variant(s) == 'enter',
        ),
        duration: const Duration(milliseconds: 120),
      ),
      screen(
        '/leaderboard',
        (s) => TabShell(
          1,
          Board(
            variant(s),
            initialClubs: s.uri.queryParameters['tab'] == 'clubs',
          ),
        ),
      ),
      screen('/history', (s) => History(variant(s)), from: const Offset(1, 0)),
      screen('/profile', (s) => TabShell(2, Profile(variant: variant(s)))),
      screen('/admin/profile', (_) => const AdminShell(2, Profile())),
      screen('/admin/desk', (_) => const AdminShell(1, Desk())),
      screen('/admin/events', (s) => AdminShell(0, AdminEvents(variant(s)))),
      screen(
        '/admin/events/new',
        (s) => EventForm(variant(s)),
        from: const Offset(1, 0),
      ),
      screen(
        '/admin/events/:id/edit',
        (s) =>
            EventForm(variant(s), edit: eventOf(ref, s.pathParameters['id']!)),
        from: const Offset(1, 0),
      ),
      screen(
        '/admin/events/:id/published',
        (s) => EventReceipt(eventOf(ref, s.pathParameters['id']!)),
        duration: Motion.action,
      ),
      screen(
        '/admin/events/:id',
        (s) => Manage(eventOf(ref, s.pathParameters['id']!), variant(s)),
        from: const Offset(1, 0),
      ),
      screen(
        '/admin/events/:id/ended',
        (s) => EventReceipt(eventOf(ref, s.pathParameters['id']!), ended: true),
        duration: Motion.action,
      ),
      screen(
        '/admin/events/:id/qr',
        (s) => CodeScreen(eventOf(ref, s.pathParameters['id']!), variant(s)),
        duration: Motion.action,
      ),
      screen(
        '/admin/events/:id/attendees',
        (s) => AdminShell(
          0,
          Attendees(eventOf(ref, s.pathParameters['id']!), variant(s)),
          // The keyboard covers the buttons instead of squeezing the list.
          resize: false,
        ),
      ),
      screen(
        '/admin/events/:id/winners',
        (s) => AdminShell(
          0,
          Winners(eventOf(ref, s.pathParameters['id']!)),
          resize: false,
        ),
        from: const Offset(1, 0),
      ),
      screen(
        '/admin/team/users',
        (_) => const AdminShell(1, Accounts(), resize: false),
        from: const Offset(1, 0),
      ),
      screen(
        '/admin/team/users/:id',
        (s) => AccountPage(s.pathParameters['id']!),
        from: const Offset(1, 0),
      ),
      screen(
        '/admin/team/clubs',
        (_) => const AdminShell(1, ClubOrder()),
        from: const Offset(1, 0),
      ),
      // Features
      if (kDebugMode) screen('/dev/states', (_) => const StateGallery()),
      screen('/events', (s) => TabShell(0, Events(variant(s)))),
      screen(
        '/events/:id',
        (s) => EventPage(
          s.extra as Event? ?? eventOf(ref, s.pathParameters['id']!),
          variant(s),
        ),
        from: const Offset(1, 0),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
GoRoute screen(
  String path,
  Widget Function(GoRouterState) build, {
  Offset? from,
  Duration duration = Motion.tab,
}) => GoRoute(
  path: path,
  pageBuilder: (_, state) => page(
    state,
    KeyedSubtree(key: ValueKey(state.uri), child: build(state)),
    from: from,
    duration: duration,
  ),
);

class TabShell extends StatefulWidget {
  const TabShell(this.index, this.child, {super.key});
  final int index;
  final Widget child;
  @override
  State<TabShell> createState() => _TabShell();
}

class _TabShell extends State<TabShell> {
  int visit = 0;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: KeyedSubtree(key: ValueKey(visit), child: widget.child),
    bottomNavigationBar: ReceiptTabs(widget.index, (i) {
      if (i == 1 &&
          GoRouterState.of(context).uri.toString() == '/leaderboard') {
        setState(() => visit++);
      } else {
        context.go(['/events', '/leaderboard', '/profile'][i]);
      }
    }),
  );
}

/// The `?state=` values the app itself navigates with.
const appStates = {'end', 'past', 'projector', 'pending', 'offline'};

/// The `?state=` switch also shows Figma states for review. A release build
/// keeps only [appStates], so a link cannot open a review state.
String variant(GoRouterState state) =>
    stateFor(state.uri.queryParameters['state'], release: kReleaseMode);

String stateFor(String? value, {required bool release}) =>
    value == null || release && !appStates.contains(value) ? '' : value;

class EventPage extends ConsumerStatefulWidget {
  const EventPage(this.event, this.state, {super.key});
  final Event event;
  final String state;
  @override
  ConsumerState<EventPage> createState() => _Details();
}

class _Details extends ConsumerState<EventPage> {
  /// The demo shows how the page loads. The real event is already here.
  late bool loading = widget.state.isEmpty && ref.read(apiProvider) == null;
  @override
  void initState() {
    super.initState();
    if (loading) {
      Future<void>.delayed(Motion.beat * 2, () {
        if (mounted) setState(() => loading = false);
      });
    }
  }

  /// The event as the server last sent it. A link may carry an older copy.
  Event get event {
    final given = widget.event;
    final latest = ref.watch(appDataProvider).find(given.id);
    if (latest?.startsAt == null) return given;
    return latest!.markedAt != null ? latest.update(Status.attended) : latest;
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
    duration: Motion.beat,
    child: Details(
      event,
      () => context.canPop() ? context.pop() : context.go('/events'),
      () => context.push('/scan?id=${widget.event.id}'),
      variant: loading ? 'loading' : widget.state,
      now: ref.watch(nowProvider)(),
      key: ValueKey(loading),
    ),
  );
}
