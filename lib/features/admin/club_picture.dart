import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/widgets/avatar.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:nimbus/data/app_data.dart';
import 'package:nimbus/data/models/app_data.dart';
import 'package:nimbus/data/repositories/providers.dart';
import 'package:nimbus/data/session.dart';
import 'package:nimbus/features/admin/shell.dart';

/// Opens the gallery of the phone. Null when nothing was chosen.
final pickPictureProvider = Provider<Future<Uint8List?> Function()>(
  (ref) => () async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      // Enough for the small square, and quick to read on any phone.
      maxWidth: 1024,
      maxHeight: 1024,
      requestFullMetadata: false,
    );
    return file?.readAsBytes();
  },
);

/// Opens the gallery for a poster. It comes no larger than the server keeps it,
/// so that it uploads quickly.
final pickPosterProvider = Provider<Future<Uint8List?> Function()>(
  (ref) => () async {
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1080,
      maxHeight: 1920,
      imageQuality: 92,
      requestFullMetadata: false,
    );
    return file?.readAsBytes();
  },
);

/// The middle of the picture as a small square PNG. A clear background turns
/// white, so that a dark logo shows in the dark theme too.
Future<Uint8List> squarePicture(Uint8List file, {int side = 160}) async {
  final codec = await ui.instantiateImageCodec(file);
  final picture = (await codec.getNextFrame()).image;
  final recorder = ui.PictureRecorder();
  final part = picture.width < picture.height ? picture.width : picture.height;
  final size = Offset.zero & Size.square(side.toDouble());
  Canvas(recorder)
    ..drawRect(size, Paint()..color = Palette.white)
    ..drawImageRect(
      picture,
      Rect.fromCenter(
        center: Offset(picture.width / 2, picture.height / 2),
        width: part.toDouble(),
        height: part.toDouble(),
      ),
      size,
      Paint()..filterQuality = FilterQuality.medium,
    );
  final small = await recorder.endRecording().toImage(side, side);
  final png = await small.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  small.dispose();
  codec.dispose();
  return png!.buffer.asUint8List();
}

/// Lets the club or the app team choose a picture from the phone and uploads
/// it. Returns true when the club has a new one.
Future<bool> changeClubPicture(
  BuildContext context,
  WidgetRef ref,
  String clubId,
) async {
  final Uint8List png;
  try {
    final file = await ref.read(pickPictureProvider)();
    if (file == null) return false;
    png = await squarePicture(file);
  } on Exception {
    // The gallery did not open, or the file is not a picture.
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not read that picture. Try another one.'),
        ),
      );
    }
    return false;
  }
  if (!context.mounted) return false;
  final done = await attempt(
    context,
    () => ref.read(adminRepositoryProvider).setClubLogo(clubId, png),
  );
  if (done && context.mounted) {
    await ref.read(appDataProvider.notifier).refresh(const {Part.clubs});
  }
  return done;
}

/// The organizer's own club on the desk, with the picture students see on the
/// leaderboard.
class ClubPicture extends ConsumerStatefulWidget {
  const ClubPicture(this.clubId, {super.key});
  final String clubId;
  @override
  ConsumerState<ClubPicture> createState() => _ClubPicture();
}

class _ClubPicture extends ConsumerState<ClubPicture> {
  bool busy = false;
  Future<void> change() async {
    if (busy) return;
    setState(() => busy = true);
    await changeClubPicture(context, ref, widget.clubId);
    if (mounted) setState(() => busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final name = ref.watch(clubProvider);
    final logo = ref
        .watch(appDataProvider)
        .clubs
        .where((c) => c.id == widget.clubId)
        .firstOrNull
        ?.logo;
    return Semantics(
      button: true,
      label: 'Change the picture of $name',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: change,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              ClubLogo(name, logo, size: 48),
              space(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    InkText(name),
                    gap(4),
                    InkText(
                      busy
                          ? 'Saving ...'
                          : logo == null
                          ? 'Add club picture'
                          : 'Change club picture',
                      size: 12,
                      color: context.n.accent,
                      underline: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
