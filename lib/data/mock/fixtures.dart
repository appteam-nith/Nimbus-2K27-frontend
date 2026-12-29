import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/time.dart';

const user = (
  id: 'Aarav Sharma',
  name: 'Aarav Sharma',
  roll: '22BCS045',
  course: 'B.Tech CSE · 5th semester',
  points: 375,
  rank: 12,
  attended: 25,
  clubs: [(name: 'Drone Club', rank: 9), (name: 'Programming Club', rank: 2)],
);
const collegeEmail = 'aarav@nith.ac.in',
    personalEmail = 'aarav.personal@gmail.com',
    club = 'Robotics Club',
    clock = '10:42 AM',
    venue = 'Main Ground';
const live = Event(
  'showcase',
  'Project Showcase',
  '10:30 AM',
  venue,
  club: club,
  status: Status.live,
  count: 62,
  expected: 80,
  type: EventType.contest,
);
const demoSession = (
  email: collegeEmail,
  name: 'Aarav Sharma',
  admin: false,
  appTeam: false,
  club: club,
  clubId: club,
);
const schedule = [
  Event(
    'opening',
    'Inauguration Ceremony',
    '9:00 AM',
    'Main Auditorium',
    status: Status.attended,
  ),
  live,
  Event(
    'hack',
    'Hackathon Demo Round',
    '12:30 PM',
    'CS Block Lab 2',
    end: '1:00 PM',
    type: EventType.hackathon,
  ),
  Event(
    'drone',
    'Drone Flight Demo',
    '2:00 PM',
    'Sports Ground',
    club: 'Drone Club',
    sessions: ['22 NOV', '29 NOV', '06 DEC', '13 DEC', '20 DEC', '27 DEC'],
    description:
        'Take the quad up solo for the first time. Bring goggles; batteries on us.',
    end: '3:30 PM',
    type: EventType.workshop,
  ),
  Event(
    'circuit',
    'Circuit Design Contest',
    '4:30 PM',
    'EC Block Hall 1',
    end: '6:00 PM',
    type: EventType.contest,
  ),
  Event('walk', 'Photography Walk', '5:15 PM', 'Main Gate'),
  Event('mic', 'Open Mic Night', '6:00 PM', 'Student Activity Centre'),
  Event('quiz', 'Quiz Finals', '7:00 PM', 'Seminar Hall', type: EventType.game),
  Event('movie', 'Movie Under Stars', '8:00 PM', 'Sports Ground'),
];
final historyItems = <Attendance>[
  (
    at: DateTime(2025, 12, 20, 10, 42),
    name: 'Project Showcase',
    venue: 'Main Ground',
  ),
  (
    at: DateTime(2025, 12, 20, 9),
    name: 'Inauguration Ceremony',
    venue: 'Main Auditorium',
  ),
  (
    at: DateTime(2025, 12, 19, 17),
    name: 'Intro to Rust · Session 3/8',
    venue: 'CS Block Lab 1',
  ),
  (
    at: DateTime(2025, 12, 18, 16),
    name: 'Alumni Guest Talk',
    venue: 'Seminar Hall',
  ),
  (
    at: DateTime(2025, 12, 17, 15),
    name: 'Drone Building · Session 4/6',
    venue: 'Sports Ground',
  ),
  (
    at: DateTime(2025, 12, 16, 14),
    name: 'Circuit Basics Workshop',
    venue: 'EC Block Hall 1',
  ),
];

/// September to November. With [historyItems] they make the 25 check-ins of
/// [user].
final olderHistory = <Attendance>[
  for (final (month, rows) in [(11, 7), (10, 6), (9, 6)])
    for (int i = 0; i < rows; i++)
      (
        at: at(DateTime(2025, month, 24 - i), clockMinutes(schedule[i].time)!),
        name: schedule[i].title,
        venue: schedule[i].venue,
      ),
];
const students = [
  LeaderEntry('Meera K.', 560),
  LeaderEntry('Rohan T.', 545),
  LeaderEntry('Ishita B.', 530),
  LeaderEntry('Kabir S.', 515),
  LeaderEntry('Ananya R.', 498),
  LeaderEntry('Dev P.', 470),
  LeaderEntry('Sana M.', 455),
  LeaderEntry('Arjun N.', 430),
  LeaderEntry('Neha G.', 412),
  LeaderEntry('Yash L.', 401),
  LeaderEntry('Tara V.', 390),
  LeaderEntry('Aarav Sharma', 375),
];
const clubs = [
  'Robotics Club',
  'Programming Club',
  'Electronics Society',
  'Cultural Society',
  'Music Club',
  'Photography Club',
  'Design Club',
  'Coding Ninjas',
  'Literary Society',
  'Quiz Club',
];
const checkedIn = [
  (id: '22BCS045', name: 'Aarav Sharma', roll: '22BCS045', time: '10:44 AM'),
  (id: '22BEC012', name: 'Meera K.', roll: '22BEC012', time: '10:44 AM'),
  (id: '23BCS101', name: 'Rohan T.', roll: '23BCS101', time: '10:43 AM'),
  (id: '22BME077', name: 'Ishita B.', roll: '22BME077', time: '10:43 AM'),
  (id: '23BEE020', name: 'Kabir S.', roll: '23BEE020', time: '10:42 AM'),
  (id: '22BCS118', name: 'Ananya R.', roll: '22BCS118', time: '10:41 AM'),
  (id: '22BEC064', name: 'Dev P.', roll: '22BEC064', time: '10:40 AM'),
];
const planned = [
  Event(
    'solder',
    'Soldering Night',
    '7:00 PM',
    'EC Lab 3',
    day: 'Mon 22 Dec',
    end: '9:00 PM',
    type: EventType.workshop,
  ),
  Event(
    'alumni',
    'Alumni Robotics Talk',
    '4:00 PM',
    'Seminar Hall',
    day: 'Wed 24 Dec',
    end: '5:30 PM',
    status: Status.draft,
    type: EventType.talk,
  ),
];
const past = [
  Event(
    'opening',
    'Inauguration Ceremony',
    '9:00 AM',
    'Main Auditorium',
    count: 118,
    status: Status.ended,
  ),
  Event(
    'intro',
    'Intro to Robotics · S4',
    '5:00 PM',
    'EC Lab',
    day: 'Fri 19 Dec',
    count: 54,
    status: Status.ended,
  ),
  Event(
    'line',
    'Line Follower Lab',
    '3:00 PM',
    'EC Lab',
    day: 'Thu 18 Dec',
    count: 41,
    status: Status.ended,
  ),
  Event(
    'sensor',
    'Sensor Basics',
    '2:00 PM',
    'EC Lab',
    day: 'Tue 16 Dec',
    count: 47,
    status: Status.ended,
  ),
  Event(
    'meet',
    'Freshers Meetup',
    '6:00 PM',
    'Seminar Hall',
    day: 'Mon 15 Dec',
    count: 96,
    status: Status.cancelled,
  ),
];

/// Additional local rows for mock pagination and roll number search.
final guestList = <Attendee>[
  ...checkedIn,
  for (int i = checkedIn.length; i < 62; i++)
    (
      id: 'guest-$i',
      name: students[i % students.length].name,
      roll: "23BCS${(120 + i).toString().padLeft(3, '0')}",
      time: "10:${(40 - i ~/ 6).toString().padLeft(2, '0')} AM",
    ),
];
const nextStudents = [
  LeaderEntry('Aditi S.', 372),
  LeaderEntry('Aman D.', 365),
  LeaderEntry('Kritika R.', 350),
  LeaderEntry('Nitin A.', 340),
  LeaderEntry('Gaurav M.', 325),
  LeaderEntry('Riya S.', 320),
  LeaderEntry('Anuj K.', 300),
  LeaderEntry('Nisha C.', 290),
  LeaderEntry('Shruti B.', 285),
  LeaderEntry('Ishaan T.', 280),
  LeaderEntry('Pooja M.', 272),
  LeaderEntry('Harsh V.', 264),
  LeaderEntry('Simran K.', 256),
  LeaderEntry('Vikas R.', 248),
  LeaderEntry('Tanvi J.', 240),
  LeaderEntry('Mohit B.', 232),
  LeaderEntry('Sneha P.', 224),
  LeaderEntry('Rahul D.', 216),
  LeaderEntry('Kavya N.', 208),
  LeaderEntry('Aditya G.', 200),
  LeaderEntry('Priya C.', 192),
  LeaderEntry('Manav S.', 184),
  LeaderEntry('Divya L.', 176),
  LeaderEntry('Karan A.', 168),
  LeaderEntry('Nikita H.', 160),
  LeaderEntry('Sahil Y.', 152),
  LeaderEntry('Anjali F.', 144),
  LeaderEntry('Varun O.', 136),
  LeaderEntry('Megha U.', 128),
  LeaderEntry('Rohit E.', 120),
  LeaderEntry('Swati I.', 112),
  LeaderEntry('Deepak W.', 104),
  LeaderEntry('Payal Z.', 96),
  LeaderEntry('Akash Q.', 88),
  LeaderEntry('Komal X.', 80),
  LeaderEntry('Naveen B.', 72),
  LeaderEntry('Ritika D.', 64),
  LeaderEntry('Suraj P.', 56),
  LeaderEntry('Bhavna K.', 48),
];
