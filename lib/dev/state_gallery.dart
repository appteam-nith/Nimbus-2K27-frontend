import 'package:nimbus/data/session.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:nimbus/core/theme/theme_mode.dart';
import 'package:nimbus/data/mock/network.dart';
import 'package:nimbus/data/mock/campus.dart';
import 'package:nimbus/data/models/models.dart';

const previews = <String, String>{
  "33 · Launch · logo centred": "/launch?state=center",
  "93 · Launch · logo enlarged": "/launch?state=enlarge",
  "105 · Sign-in": "/sign-in?state=idle",
  "191 · Events": "/events?state=loaded",
  "287 · Event details": "/events/drone?state=loaded",
  "391 · QR scanner": "/scan?state=scan",
  "515 · Scanner failure sheet": "/scan?state=expired",
  "633 · Check-in pass": "/checkin/showcase?state=loaded",
  "789 · Leaderboards · Clubs": "/leaderboard?tab=clubs&state=loaded",
  "919 · Leaderboards · Students": "/leaderboard?state=loaded",
  "1058 · Profile": "/profile?state=loaded",
  "1177 · Attendance history": "/history?state=loaded",
  "1409 · Events · empty day": "/events?state=empty",
  "1479 · Events · offline": "/events?state=offline",
  "1548 · Scanner · network failure": "/scan?state=network",
  "1590 · Sign-in · not eligible": "/sign-in?state=rejected",
  "1681 · Camera permission primer": "/scan?state=primer",
  "1734 · Log out confirmation": "/profile?state=logout",
  "Delete account confirmation": "/profile?state=delete",
  "1783 · Already checked in": "/scan?state=already",
  "1822 · Scanner · locked": "/scan?state=locked",
  "1944 · Check-in pass · enter": "/checkin/showcase?state=enter",
  "2139 · Events · two live": "/events?state=two",
  "2235 · Events · after check-in": "/events?state=after",
  "2330 · Events · loading 1": "/events?state=loading",
  "2412 · Events · loading 2": "/events?state=loading2",
  "2494 · Events · pending sync": "/events?state=pending",
  "2590 · Event details · live": "/events/drone?state=live",
  "2696 · Event details · attended": "/events/drone?state=attended",
  "2799 · Event details · loading": "/events/drone?state=loading",
  "2894 · Camera blocked": "/scan?state=blocked",
  "2947 · QR scanner · torch on": "/scan?state=torch",
  "3071 · Scanner failure · Invalid code": "/scan?state=invalid",
  "3189 · Scanner failure · Wrong event": "/scan?state=wrongEvent",
  "3307 · Scanner failure · Check-in closed": "/scan?state=closed",
  "3425 · Scanner · saved offline": "/scan?state=queued",
  "3544 · Leaderboards · Clubs · loading 1":
      "/leaderboard?tab=clubs&state=loading",
  "3667 · Leaderboards · Clubs · loading 2":
      "/leaderboard?tab=clubs&state=loading2",
  "3791 · Leaderboards · Clubs · empty": "/leaderboard?tab=clubs&state=empty",
  "3887 · Leaderboards · Students · in a club": "/leaderboard?state=club",
  "4026 · Leaderboards · Students · no club": "/leaderboard?state=solo",
  "4165 · Leaderboards · Students · not ranked yet":
      "/leaderboard?state=unranked",
  "4302 · Leaderboards · Students · offline": "/leaderboard?state=offline",
  "4442 · Leaderboards · Students · load more": "/leaderboard?state=more",
  "4544 · Leaderboards · Students · loading more": "/leaderboard?state=fetch",
  "4646 · Leaderboards · Students · loading 1": "/leaderboard?state=loading",
  "4771 · Attendance history · empty": "/history?state=empty",
  "4796 · Attendance history · loading 1": "/history?state=loading",
  "4844 · Attendance history · loading 2": "/history?state=loading2",
  "4892 · Attendance history · offline": "/history?state=offline",
  "4961 · Attendance history · load more": "/history?state=more",
  "5032 · Attendance history · loading more": "/history?state=fetch",
  "5103 · Sign-in · loading": "/sign-in?state=loading",
  "5184 · Sign-in · loading 2": "/sign-in?state=loading2",
  "5265 · Sign-in · success": "/sign-in?state=success",
  "5346 · Sign-in · offline": "/sign-in?state=offline",
  "5428 · Admin · Desk": "/admin/desk",
  "5505 · Admin · Events · upcoming": "/admin/events?state=upcoming",
  "5564 · Admin · Events · live": "/admin/events?state=live",
  "5607 · Admin · Events · past · load more": "/admin/events?state=past",
  "5670 · Admin · Events · empty": "/admin/events?state=empty",
  "5711 · Admin · Events · loading": "/admin/events?state=loading",
  "Admin · Winners": "/admin/events/opening/winners",
  "App team · Users": "/admin/team/users",
  "App team · User": "/admin/team/users/account-1",
  "App team · Club ranking": "/admin/team/clubs",
  "5770 · Admin · New event": "/admin/events/new?state=idle",
  "5815 · Admin · Event published": "/admin/events/showcase/published",
  "5857 · Admin · Event · manage live": "/admin/events/showcase",
  "5915 · Admin · End event · confirm": "/admin/events/showcase?state=end",
  "5984 · Admin · Cancel event · confirm": "/admin/events/hack?state=cancel",
  "6053 · Admin · Event ended": "/admin/events/showcase/ended",
  "6100 · Admin · QR · fresh code": "/admin/events/showcase/qr?state=fresh",
  "6281 · Admin · QR · almost expired":
      "/admin/events/showcase/qr?state=expiring",
  "6465 · Admin · QR · refreshing":
      "/admin/events/showcase/qr?state=refreshing",
  "6494 · Admin · QR · offline": "/admin/events/showcase/qr?state=offline",
  "6673 · Admin · QR · projector view":
      "/admin/events/showcase/qr?state=projector",
  "6848 · Admin · Attendees · list":
      "/admin/events/showcase/attendees?state=loaded",
  "6916 · Admin · Attendees · loading more":
      "/admin/events/showcase/attendees?state=fetch",
  "6984 · Admin · Attendees · loading":
      "/admin/events/showcase/attendees?state=loading",
  "7040 · Admin · Attendees · empty":
      "/admin/events/showcase/attendees?state=empty",
  "7067 · Event details · loading 2": "/events/drone?state=loading2",
  "7161 · Leaderboards · Students · loading 1 2": "/leaderboard?state=loading2",
  "7285 · Admin · Events · loading 2": "/admin/events?state=loading2",
  "7343 · Admin · Attendees · loading 2":
      "/admin/events/showcase/attendees?state=loading2",
  "7400 · Leaderboards · Students · enter": "/leaderboard?state=enter",
  "7539 · Events · many events": "/events?state=many",
  "7660 · Profile · switching to carbon": "/profile?state=switch",
  "7779 · Admin · New event · typing event title":
      "/admin/events/new?state=title",
  "7825 · Admin · New event · typing venue": "/admin/events/new?state=venue",
  "7871 · Admin · New event · typing date": "/admin/events/new?state=date",
  "7917 · Admin · New event · typing time": "/admin/events/new?state=time",
  "15693 · Leaderboards · Clubs · enter": "/leaderboard?tab=clubs&state=enter",
};

class StateGallery extends ConsumerStatefulWidget {
  const StateGallery({super.key});
  @override
  ConsumerState<StateGallery> createState() => _Gallery();
}

class _Gallery extends ConsumerState<StateGallery> {
  @override
  Widget build(BuildContext context) {
    final data = ref.watch(campusProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Nimbus states')),
      body: ListView(
        children: [
          SwitchListTile(
            title: const Text('CARBON'),
            value: ref.watch(carbonProvider),
            onChanged: ref.read(carbonProvider.notifier).set,
          ),
          ListTile(
            title: const Text('Network'),
            trailing: DropdownButton(
              value: data.network.mode,
              items: [
                for (final m in NetworkMode.values)
                  DropdownMenuItem(value: m, child: Text(m.name)),
              ],
              onChanged: (v) => setState(() => data.network.mode = v!),
            ),
          ),
          ListTile(
            title: const Text('Scan result'),
            trailing: DropdownButton(
              value: data.outcome,
              items: [
                for (final m in Checkin.values)
                  DropdownMenuItem(value: m, child: Text(m.name)),
              ],
              onChanged: (v) => setState(() => data.outcome = v!),
            ),
          ),
          SwitchListTile(
            title: const Text('Club organizer'),
            value: ref.watch(isAdminProvider),
            onChanged: (v) => ref.read(isAdminProvider.notifier).set(v),
          ),
          SwitchListTile(
            title: const Text('App team'),
            value: ref.watch(isAppTeamProvider),
            onChanged: (v) => ref.read(isAppTeamProvider.notifier).set(v),
          ),
          ListTile(
            title: const Text('Open app'),
            onTap: () async {
              await ref.read(preferences).setBool('signed', true);
              if (context.mounted) {
                context.go(
                  ref.read(isAdminProvider) ? '/admin/desk' : '/events',
                );
              }
            },
          ),
          for (final item in previews.entries)
            ListTile(
              title: Text(item.key),
              onTap: () async {
                ref
                    .read(isAdminProvider.notifier)
                    .set(item.value.startsWith('/admin'));
                ref
                    .read(isAppTeamProvider.notifier)
                    .set(item.value.startsWith('/admin/team'));
                await ref.read(preferences).setBool('signed', true);
                if (context.mounted) {
                  await context.push(item.value);
                  if (mounted) {
                    setState(() {});
                  }
                }
              },
            ),
        ],
      ),
    );
  }
}
