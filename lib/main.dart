import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/app.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/api/store.dart';
import 'package:nimbus/data/session.dart';
import 'package:nimbus/data/updates.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nimbus/core/theme/theme_mode.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final (_, prefs) = await (
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]),
    SharedPreferences.getInstance(),
  ).wait;
  final api = apiUrl.isEmpty
      ? null
      : ApiClient(Uri.parse(apiUrl), store: const PhoneStore());
  // Secure storage is slow on some phones. The launch page is on the screen
  // meanwhile and waits for it. iOS keeps this storage after an app is deleted.
  final restored =
      (prefs.getBool('signed') ?? false ? api?.restore() : api?.end())?.onError(
        (_, _) {},
      );
  runApp(
    ProviderScope(
      overrides: [
        preferences.overrideWithValue(prefs),
        apiProvider.overrideWithValue(api),
        restoredProvider.overrideWithValue(restored),
      ],
      child: const Nimbus(),
    ),
  );
  if (api != null) {
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => offerUpdate(messengerKey),
    );
  }
}
