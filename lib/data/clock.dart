import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/data/api/config.dart';

/// The time every screen shows. The demo semester is frozen on 20 December.
final nowProvider = Provider<DateTime Function()>(
  (ref) => ref.watch(apiProvider) == null
      ? () => DateTime(2025, 12, 20, 10, 42)
      : DateTime.now,
);
