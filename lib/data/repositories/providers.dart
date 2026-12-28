import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/data/api/auth.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/api/qr.dart';
import 'package:nimbus/data/api/repository.dart';
import 'package:nimbus/data/mock/campus.dart';
import 'package:nimbus/data/repositories/contracts.dart';

// Screens reach data only through these providers. The API answers them when
// the app is built with API_URL. The mock Campus answers them otherwise.
final _apiRepository = Provider<ApiRepository?>((ref) {
  final api = ref.watch(apiProvider);
  return api == null ? null : ApiRepository(api);
});

/// The demo semester, or null when the app talks to the server.
final demoProvider = Provider<Campus?>(
  (ref) => ref.watch(apiProvider) == null ? ref.watch(campusProvider) : null,
);

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final api = ref.watch(apiProvider);
  return api == null
      ? ref.watch(campusProvider)
      : ApiAuth(api, FirebaseIdentity());
});
final eventsRepositoryProvider = Provider<EventsRepository>(
  (ref) => ref.watch(_apiRepository) ?? ref.watch(campusProvider),
);
final checkinRepositoryProvider = Provider<CheckinRepository>(
  (ref) => ref.watch(_apiRepository) ?? ref.watch(campusProvider),
);
final leaderboardRepositoryProvider = Provider<LeaderboardRepository>(
  (ref) => ref.watch(_apiRepository) ?? ref.watch(campusProvider),
);
final profileRepositoryProvider = Provider<ProfileRepository>(
  (ref) => ref.watch(_apiRepository) ?? ref.watch(campusProvider),
);
final attendanceRepositoryProvider = Provider<AttendanceRepository>(
  (ref) => ref.watch(_apiRepository) ?? ref.watch(campusProvider),
);
final feedbackRepositoryProvider = Provider<FeedbackRepository>(
  (ref) => ref.watch(_apiRepository) ?? ref.watch(campusProvider),
);
final adminRepositoryProvider = Provider<AdminRepository>(
  (ref) => ref.watch(_apiRepository) ?? ref.watch(campusProvider),
);
final appTeamRepositoryProvider = Provider<AppTeamRepository>(
  (ref) => ref.watch(_apiRepository) ?? ref.watch(campusProvider),
);
final qrRepositoryProvider = Provider<QrRepository>((ref) {
  final api = ref.watch(apiProvider);
  return api == null ? ref.watch(campusProvider).codes : ApiQr(api);
});
final bootstrapRepositoryProvider = Provider<BootstrapRepository>(
  (ref) => ref.watch(_apiRepository) ?? ref.watch(campusProvider),
);
