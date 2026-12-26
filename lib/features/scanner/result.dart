import 'package:flutter/material.dart';
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/widgets/ui.dart';
import 'package:nimbus/data/models/models.dart';

class ScanResult extends StatelessWidget {
  const ScanResult(
    this.result,
    this.retry,
    this.close,
    this.event, {
    super.key,
  });
  final Checkin result;
  final Event event;
  final VoidCallback retry, close;
  @override
  Widget build(BuildContext context) {
    final n = context.n;
    final duplicate = result == Checkin.already;
    final saved = result == Checkin.queued;
    final network = result == Checkin.network;
    final (code, title, body) = switch (result) {
      Checkin.already => (
        'ERR 0409 · DUPLICATE',
        "YOU'RE\nALREADY IN.",
        '${event.title} · checked in${event.markedAt == null ? '' : ' at ${event.markedAt}'}. One check-in per event, no double points.',
      ),
      Checkin.network => (
        'ERR 0503 · OFFLINE',
        'NO\nCONNECTION.',
        "Your scan was not sent. Get back online, then scan the code on the screen again.",
      ),
      Checkin.queued => (
        'NO NETWORK · SAVED LOCALLY',
        'SAVED ON\nTHIS PHONE.',
        "You're offline. We'll send this check-in the moment you're back online.",
      ),
      Checkin.invalid => (
        'ERR 0400 · INVALID CODE',
        'NOT A NIMBUS\nCODE.',
        "That QR isn't an event code. Scan the one on the volunteer's screen.",
      ),
      Checkin.wrongEvent => (
        'ERR 0420 · WRONG EVENT',
        'WRONG\nEVENT CODE.',
        'You are scanning for ${event.title}, but this code is for another event.',
      ),
      Checkin.early => (
        'ERR 0425 · TOO EARLY',
        'NOT OPEN\nYET.',
        'Check-in for ${event.title} opens at ${event.time}.',
      ),
      Checkin.device => (
        'ERR 0409 · PHONE USED',
        'THIS PHONE\nIS USED.',
        'Another student already checked in to ${event.title} from this phone. One phone, one student.',
      ),
      Checkin.busy => (
        'ERR 0429 · SLOW DOWN',
        'TOO MANY\nSCANS.',
        'Wait a minute, then scan again.',
      ),
      Checkin.closed => (
        'ERR 0430 · CLOSED',
        'CHECK-IN\nIS CLOSED.',
        'Check-in for ${event.title} is closed. Ask the club organiser.',
      ),
      _ => (
        'ERR 0410 · EXPIRED CODE',
        'THIS CODE\nHAS EXPIRED.',
        'Event codes refresh regularly. Ask a volunteer to show the current one.',
      ),
    };
    return Container(
      color: Palette.black.withValues(alpha: .55),
      alignment: Alignment.bottomCenter,
      child: ReceiptPaper(
        jaggedTop: false,
        jaggedBottom: false,
        padding: EdgeInsets.fromLTRB(20, 12, 20, duplicate ? 39 : 64),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 60, height: 4, color: n.hairline)),
              gap(10),
              Row(
                children: [
                  Expanded(child: Caption(code, color: n.muted)),
                  if (!network)
                    Sticker(
                      duplicate
                          ? 'ATTENDED'
                          : saved
                          ? 'PENDING.'
                          : 'REJECTED.',
                      stamp: true,
                      color: duplicate
                          ? n.accent
                          : saved
                          ? n.warning
                          : n.danger,
                      angle: duplicate ? 0.08 : -.07,
                    ),
                ],
              ),
              gap(duplicate ? 9 : 16),
              InkText(title, size: duplicate ? 32 : 28),
              gap(12),
              InkText(body, bold: false, height: 1.4, color: n.muted),
              gap(14),
              if (!duplicate) ...[const DashedDivider(), gap(16)] else gap(1),
              PrimaryButton(
                duplicate
                    ? 'BACK TO EVENTS'
                    : saved
                    ? 'VIEW SAVED CHECK-IN'
                    : network
                    ? 'TRY AGAIN'
                    : 'SCAN AGAIN',
                duplicate ? close : retry,
              ),
              gap(10),
              if (duplicate)
                TextLinkButton('View attendance', retry)
              else
                SecondaryButton(network || saved ? 'DONE' : 'CLOSE', close),
            ],
          ),
        ),
      ),
    );
  }
}
