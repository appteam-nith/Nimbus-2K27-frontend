import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nimbus/app.dart';
import 'package:nimbus/data/api/client.dart';
import 'package:nimbus/data/api/config.dart';
import 'package:nimbus/data/api/store.dart';
import 'package:nimbus/data/updates.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nimbus/core/theme/theme_mode.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final prefs = await SharedPreferences.getInstance();
  final api = apiUrl.isEmpty
      ? null
      : ApiClient(Uri.parse(apiUrl), store: const PhoneStore());
  if (prefs.getBool('signed') ?? false) {
    await api?.restore();
  } else {
    // iOS keeps secure storage after an app is deleted.
    await api?.end();
  }
  runApp(
    ProviderScope(
      overrides: [
        preferences.overrideWithValue(prefs),
        apiProvider.overrideWithValue(api),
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
