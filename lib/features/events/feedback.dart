import 'package:flutter/material.dart' hide Feedback;
import 'package:nimbus/core/theme/nimbus_theme.dart';
import 'package:nimbus/core/theme/palette.dart';
import 'package:nimbus/core/theme/spacing.dart';
import 'package:nimbus/core/theme/type.dart';
import 'package:nimbus/core/widgets/buttons.dart';
import 'package:nimbus/core/widgets/input.dart';
import 'package:nimbus/core/widgets/lines.dart';
import 'package:nimbus/core/widgets/receipt.dart';
import 'package:nimbus/core/widgets/sticker.dart';
import 'package:nimbus/data/models/models.dart';

/// Null when the student skips it.
Future<Feedback?> showEventFeedback(BuildContext context, Event event) =>
    showModalBottomSheet<Feedback>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Palette.clear,
      sheetAnimationStyle: const AnimationStyle(
        duration: Duration(milliseconds: 280),
      ),
      builder: (_) => EventFeedbackSheet(event),
    );

List<String> feedbackOptionsForRating(int rating) => switch (rating) {
  <= 3 => const [
    'CONTENT',
    'PACING',
    'ORGANISATION',
    'NEEDS CLEARER EXPLANATION',
  ],
  <= 6 => const ['CONTENT', 'PACING', 'MORE INTERACTION', 'VENUE'],
  _ => const ['WELL ORGANISED', 'ENGAGING', 'USEFUL', 'GREAT VENUE'],
};

class EventFeedbackSheet extends StatefulWidget {
  const EventFeedbackSheet(this.event, {super.key});
  final Event event;

  @override
  State<EventFeedbackSheet> createState() => _EventFeedbackSheetState();
}

class _EventFeedbackSheetState extends State<EventFeedbackSheet> {
  final customFeedback = TextEditingController();
  final selectedOptions = <String>{};
  int? rating;

  /// The server takes up to this many characters.
  static const maxComment = 500;

  Feedback get answer {
    final text = customFeedback.text.trim();
    final written = selectedOptions.contains('OTHERS') && text.isNotEmpty;
    return (
      rating: rating!,
      options: selectedOptions.toList(),
      comment: !written
          ? null
          : text.length > maxComment
          ? text.substring(0, maxComment)
          : text,
    );
  }

  @override
  void dispose() {
    customFeedback.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = context.n;
    final options = rating == null
        ? const <String>[]
        : feedbackOptionsForRating(rating!);
    final othersSelected = selectedOptions.contains('OTHERS');
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: ReceiptPaper(
        jaggedTop: false,
        jaggedBottom: false,
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(child: Container(width: 60, height: 4, color: n.hairline)),
              gap(16),
              const Sticker('EVENT FEEDBACK'),
              gap(14),
              const InkText('HOW WAS IT?', size: 32),
              gap(4),
              InkText(widget.event.title, size: 18),
              gap(8),
              InkText(
                'Choose a rating from 1 to 10. You get +$feedbackPoints points.',
                bold: false,
                color: n.muted,
              ),
              gap(12),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var first = 1; first <= 6; first += 5)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var value = first; value < first + 5; value++)
                          _RatingStar(
                            key: ValueKey('feedback-rating-$value'),
                            value: value,
                            selected: rating != null && value <= rating!,
                            onTap: () => setState(() {
                              rating = value;
                              selectedOptions.clear();
                            }),
                          ),
                      ],
                    ),
                ],
              ),
              gap(14),
              const DashedDivider(),
              gap(12),
              const InkText('WHAT STOOD OUT?', size: 12),
              gap(10),
              if (rating == null)
                InkText(
                  'SELECT A RATING TO SEE REVIEW OPTIONS.',
                  size: 12,
                  color: n.muted,
                )
              else
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final option in [...options, 'OTHERS'])
                      _ReviewOption(
                        label: option,
                        selected: selectedOptions.contains(option),
                        onTap: () => setState(() {
                          if (!selectedOptions.add(option)) {
                            selectedOptions.remove(option);
                          }
                        }),
                      ),
                  ],
                ),
              if (othersSelected) ...[
                gap(12),
                InputField(
                  'YOUR FEEDBACK',
                  customFeedback,
                  hint: 'Type your feedback',
                ),
              ],
              gap(16),
              const DashedDivider(),
              gap(14),
              PrimaryButton(
                'SUBMIT FEEDBACK',
                rating == null ? null : () => Navigator.pop(context, answer),
              ),
              gap(10),
              SecondaryButton('NOT NOW', () => Navigator.pop(context)),
            ],
          ),
        ),
      ),
    );
  }
}

class _RatingStar extends StatelessWidget {
  const _RatingStar({
    super.key,
    required this.value,
    required this.selected,
    required this.onTap,
  });
  final int value;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '$value star${value == 1 ? '' : 's'}',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 44,
        height: 44,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              selected ? Icons.star : Icons.star_border,
              size: 18,
              color: selected ? context.n.accent : context.n.muted,
            ),
            InkText(
              '$value',
              size: 10,
              color: selected ? context.n.accent : context.n.muted,
            ),
          ],
        ),
      ),
    ),
  );
}

class _ReviewOption extends StatelessWidget {
  const _ReviewOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: label,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Center(
          widthFactor: 1,
          child: Sticker(
            label,
            solid: selected,
            color: selected ? context.n.accent : context.n.ink,
          ),
        ),
      ),
    ),
  );
}
