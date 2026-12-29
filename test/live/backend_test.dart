import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/api/qr.dart';
import 'package:nimbus/data/api/repository.dart';
import 'package:nimbus/data/api/store.dart';
import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/repositories/contracts.dart';

/// Runs the whole event journey against a development backend that was filled
/// with `npm run db:seed`. It creates events there, so never point it at the
/// real server. Without API_URL it is skipped.
///
/// flutter test test/live --dart-define=API_URL=http://localhost:3000/api/v1
///   --dart-define=SEED_PASSWORD=...
const password = String.fromEnvironment('SEED_PASSWORD');

void main() {
  Future<ApiClient> signIn(String email) async {
    final api = ApiClient(Uri.parse(apiUrl), store: MemoryStore());
    await api.start(
      await api.auth('login', {'email': email, 'password': password}),
    );
    return api;
  }

  test('an event from draft to feedback', () async {
    final club = await signIn('organizer@nimbus.local');
    final student = await signIn('student1@nimbus.local');
    expect(club.session.value!.admin, isTrue);
    expect(student.session.value!.admin, isFalse);
    final desk = ApiRepository(club), phone = ApiRepository(student);
    final now = DateTime.now();

    Future<Event> publish(String title) => desk.saveEvent(
      Event.dated(
        '',
        title,
        'Main Ground',
        startsAt: now.subtract(const Duration(minutes: 1)),
        endsAt: now.add(const Duration(minutes: 30)),
        status: Status.live,
        tier: Tier.small,
        type: EventType.game,
      ),
    );
    final event = await publish('Live test'), other = await publish('Other');
    final before = await phone.bootstrap();
    expect(before.find(event.id)!.status, Status.live);
    expect(before.find(event.id)!.club, club.session.value!.club);
    expect(before.find(event.id)!.type, EventType.game);

    // Another poster gets another address, and none gives the event its old look.
    final file = File('assets/avatars/fox.png').readAsBytesSync();
    Future<String?> poster(PosterChange change) async {
      await desk.saveEvent(event, poster: change);
      return (await phone.bootstrap()).find(event.id)!.poster;
    }

    expect(before.find(event.id)!.poster, isNull);
    final first = await poster((file: file));
    for (final size in ['', '&size=small']) {
      final answer = await http.get(Uri.parse('$first$size'));
      expect(answer.headers['content-type'], 'image/webp');
    }
    expect(await poster((file: file)), isNot(first));
    expect(await poster((file: null)), isNull);
    expect(
      (await phone.events(now)).map((e) => e.id),
      containsAll([event.id, other.id]),
    );

    final qr = ApiQr(club);
    Future<String> code() async {
      for (int i = 0; i < 40; i++) {
        final frame = qr.frame(event.id, DateTime.now());
        if (frame != null) return frame.payload;
        await Future<void>.delayed(const Duration(milliseconds: 50));
      }
      throw StateError('No QR code');
    }

    expect(await phone.scan(other.id, await code()), Checkin.wrongEvent);
    expect(await phone.scan(event.id, 'hello'), Checkin.invalid);
    expect(await phone.scan(event.id, await code()), Checkin.success);
    expect(await phone.scan(event.id, await code()), Checkin.already);

    final after = await phone.bootstrap();
    expect(after.student.points, before.student.points + checkInPoints);
    expect(after.student.attended, before.student.attended + 1);
    expect(after.confirmed, contains(event.id));
    expect(after.find(event.id)!.markedAt, isNotNull);
    expect((await phone.history()).first.name, 'Live test');
    expect(await desk.guests(event.id), hasLength(1));

    await desk.closeEvent(event.id, cancel: false);
    await desk.closeEvent(other.id, cancel: true);
    final managed = (await desk.bootstrap()).managed;
    Event mine(Event e) => managed.firstWhere((m) => m.id == e.id);
    expect(mine(event).status, Status.ended);
    expect(mine(event).count, 1);
    expect(mine(event).tier, Tier.small);
    expect(mine(other).status, Status.cancelled);

    expect(
      (await phone.pendingFeedback()).map((e) => e.id),
      contains(event.id),
    );
    await phone.sendFeedback(event.id, (
      rating: 8,
      options: ['WELL ORGANISED', 'OTHERS'],
      comment: 'More, please',
    ));
    expect(
      (await phone.pendingFeedback()).map((e) => e.id),
      isNot(contains(event.id)),
    );
    expect(
      await desk.attendanceCsv(event.id),
      contains('8,WELL_ORGANISED;OTHERS,"More, please"'),
    );
    expect(
      (await phone.bootstrap()).student.points,
      after.student.points + feedbackPoints,
    );
    // Someone who did not check in is refused.
    final absent = await signIn('student2@nimbus.local');
    expect(
      (await ApiRepository(absent).pendingFeedback()).map((e) => e.id),
      isNot(contains(event.id)),
    );
    await expectLater(
      absent.post('/events/${event.id}/feedback', {'rating': 5}),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'NOT_ATTENDED'),
      ),
    );

    // Everyone gets the picture that the club uploads.
    final picture = File('assets/avatars/fox.png').readAsBytesSync();
    final own = club.session.value!.clubId!;
    await desk.setClubLogo(own, picture);
    final board = await phone.leaders(true);
    final logo = board.firstWhere((c) => c.id == own).logo!;
    expect(await http.readBytes(Uri.parse(logo)), picture);
    await expectLater(
      desk.setClubLogo(board.firstWhere((c) => c.id != own).id, picture),
      throwsA(
        isA<ApiException>().having((e) => e.code, 'code', 'NOT_YOUR_CLUB'),
      ),
    );

    // The app team works on every club's events and on accounts.
    final team = await signIn('admin@nimbus.local');
    expect(team.session.value!.appTeam, isTrue);
    expect(club.session.value!.appTeam, isFalse);
    final office = ApiRepository(team);
    expect(
      (await office.bootstrap()).managed.map((e) => e.id),
      contains(event.id),
    );
    final guest = (await desk.guests(event.id)).single;
    expect(await desk.winners(event.id), isEmpty);
    await desk.declareWinners(
      event.id,
      [
        [guest.id],
      ],
      equal: false,
      replace: false,
    );
    expect((await desk.winners(event.id)).single.points, 45);
    await desk.declareWinners(
      event.id,
      [
        [guest.id],
      ],
      equal: false,
      replace: true,
    );

    final won = await office.account(guest.id);
    final bonus = won.entries.firstWhere(
      (e) => e.reason == 'winner bonus' && e.reversible,
    );
    await office.reversePoints(bonus.id);
    expect((await office.account(guest.id)).points, won.points - 45);
    expect(await desk.winners(event.id), isEmpty);
    await expectLater(
      desk.reversePoints(won.entries.last.id),
      throwsA(isA<ApiException>()),
    );

    final name = 'Test Club ${now.microsecondsSinceEpoch}';
    await office.addClub(name);
    var clubs = await office.clubs();
    expect(clubs.last.name, name);
    await office.moveClub(clubs.last.id, up: true);
    clubs = await office.clubs();
    final added = clubs[clubs.length - 2];
    expect(added.name, name);

    final second = (await office.accounts(
      search: 'student2',
      role: Role.student,
    )).accounts.single;
    await office.setRole(second.id, Role.organizer, clubId: added.id);
    final promoted = await signIn('student2@nimbus.local');
    expect(promoted.session.value!.admin, isTrue);
    expect(promoted.session.value!.club, name);
    await office.setActive(second.id, false);
    await expectLater(
      signIn('student2@nimbus.local'),
      throwsA(isA<ApiException>()),
    );
    await office.setActive(second.id, true);
    await office.setRole(second.id, Role.student);

    // This account signed in more than once. The points came once.
    await signIn('student2@nimbus.local');
    final rows = (await office.account(second.id)).entries;
    expect(
      rows.where((e) => e.reason == 'sign in').single.amount,
      signInPoints,
    );
    await office.removeClub(added.id);
    expect((await office.clubs()).map((c) => c.id), isNot(contains(added.id)));

    await student.renew();
    await phone.profile();
    await student.logout();
    expect(student.session.value, isNull);

    // Deleting frees the email. The next sign-in is refused, because the
    // password went with the account.
    final leaving = await signIn('student2@nimbus.local');
    await leaving.delete('/profile/me');
    await expectLater(leaving.get('/profile/me'), throwsA(isA<ApiException>()));
    await expectLater(
      signIn('student2@nimbus.local'),
      throwsA(isA<ApiException>()),
    );
  }, skip: apiUrl.isEmpty ? 'needs a running backend' : false);
}
