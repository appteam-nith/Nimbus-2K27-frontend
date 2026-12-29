import 'package:nimbus/data/models/models.dart';
import 'package:nimbus/data/time.dart';

const user = (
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
  clubId: null,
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
  (name: 'Meera K.', points: 560),
  (name: 'Rohan T.', points: 545),
  (name: 'Ishita B.', points: 530),
  (name: 'Kabir S.', points: 515),
  (name: 'Ananya R.', points: 498),
  (name: 'Dev P.', points: 470),
  (name: 'Sana M.', points: 455),
  (name: 'Arjun N.', points: 430),
  (name: 'Neha G.', points: 412),
  (name: 'Yash L.', points: 401),
  (name: 'Tara V.', points: 390),
  (name: 'Aarav Sharma', points: 375),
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
  (name: 'Aditi S.', points: 372),
  (name: 'Aman D.', points: 365),
  (name: 'Kritika R.', points: 350),
  (name: 'Nitin A.', points: 340),
  (name: 'Gaurav M.', points: 325),
  (name: 'Riya S.', points: 320),
  (name: 'Anuj K.', points: 300),
  (name: 'Nisha C.', points: 290),
  (name: 'Shruti B.', points: 285),
  (name: 'Ishaan T.', points: 280),
  (name: 'Pooja M.', points: 272),
  (name: 'Harsh V.', points: 264),
  (name: 'Simran K.', points: 256),
  (name: 'Vikas R.', points: 248),
  (name: 'Tanvi J.', points: 240),
  (name: 'Mohit B.', points: 232),
  (name: 'Sneha P.', points: 224),
  (name: 'Rahul D.', points: 216),
  (name: 'Kavya N.', points: 208),
  (name: 'Aditya G.', points: 200),
  (name: 'Priya C.', points: 192),
  (name: 'Manav S.', points: 184),
  (name: 'Divya L.', points: 176),
  (name: 'Karan A.', points: 168),
  (name: 'Nikita H.', points: 160),
  (name: 'Sahil Y.', points: 152),
  (name: 'Anjali F.', points: 144),
  (name: 'Varun O.', points: 136),
  (name: 'Megha U.', points: 128),
  (name: 'Rohit E.', points: 120),
  (name: 'Swati I.', points: 112),
  (name: 'Deepak W.', points: 104),
  (name: 'Payal Z.', points: 96),
  (name: 'Akash Q.', points: 88),
  (name: 'Komal X.', points: 80),
  (name: 'Naveen B.', points: 72),
  (name: 'Ritika D.', points: 64),
  (name: 'Suraj P.', points: 56),
  (name: 'Bhavna K.', points: 48),
];
