import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Hands a text file to the phone's share sheet, to save or send it.
final shareFileProvider = Provider<Future<void> Function(String, String)>(
  (ref) => (name, text) async {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(
            // Excel needs the mark to read names in Indian scripts.
            utf8.encode(text.startsWith('\ufeff') ? text : '\ufeff$text'),
            mimeType: 'text/csv',
          ),
        ],
        fileNameOverrides: [name],
      ),
    );
  },
);
