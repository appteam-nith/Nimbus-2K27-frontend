import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:in_app_update/in_app_update.dart';

/// Offers a newer version from the Play Store. Google shows the question and
/// downloads in the background, so nobody waits at a check-in.
///
/// It does nothing for an app that was not installed from the Play Store.
Future<void> offerUpdate(GlobalKey<ScaffoldMessengerState> messenger) async {
  try {
    final update = await InAppUpdate.checkForUpdate();
    if (update.installStatus == InstallStatus.downloaded) {
      // Downloaded last time, but the app was not restarted.
      return showReady(messenger);
    }
    if (update.updateAvailability != UpdateAvailability.updateAvailable ||
        !update.flexibleUpdateAllowed) {
      return;
    }
    if (await InAppUpdate.startFlexibleUpdate() == AppUpdateResult.success) {
      showReady(messenger);
    }
  } on PlatformException {
    // No Play Store, or no connection. The next start asks again.
  } on MissingPluginException {
    // Not on Android.
  }
}

void showReady(GlobalKey<ScaffoldMessengerState> messenger) {
  messenger.currentState?.showSnackBar(
    SnackBar(
      content: const Text('The new version is ready.'),
      duration: const Duration(seconds: 20),
      persist: false,
      action: SnackBarAction(
        label: 'RESTART',
        onPressed: () => InAppUpdate.completeFlexibleUpdate().ignore(),
      ),
    ),
  );
}
