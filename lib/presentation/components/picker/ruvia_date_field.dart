import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/presentation/components/picker/ruvia_picker_box.dart";
import "package:ruvia_kit/presentation/components/picker/ruvia_wheel_sheet.dart";
import "package:ruvia_kit/presentation/components/ruvia_focus_ring.dart";

/// A field for a day, chosen and never typed: a click or a tap opens a [RuviaWheelSheet]
/// with day, month and year, or with [calendar] Material's calendar dialog, and taking
/// a day writes it into [controller] as the language writes dates, such as
/// "14.12.2026", and calls [onChanged] with it.
///
/// Labelled like a `RuviaField`: label above, error or help below. The wheels or the
/// calendar open on the field's day; on an empty field at [initialDate], or else today;
/// always within [firstDate] and [lastDate]. With [quickDays] the days most often meant
/// are a click away below the field.
class RuviaDateField extends StatelessWidget {
  /// The first and the last day a field takes unless it is given others.
  static final DateTime firstDay = DateTime(2000);
  static final DateTime lastDay = DateTime(2100, 12, 31);

  final String label;

  /// Holds the day as [format] writes it, or nothing.
  final TextEditingController controller;
  final String? errorText;
  final String? helperText;

  /// Shown in the empty field; without one, how the language writes a date, such as
  /// "tt.mm.jjjj", which fits a narrow field. A screen reader says "Tag wählen" either way.
  final String? hintText;

  /// Where the wheels start while the field is empty.
  final DateTime? initialDate;
  final DateTime? firstDate;
  final DateTime? lastDate;

  /// Whether the day is chosen in Material's calendar dialog, for an app used with a
  /// mouse, in place of the wheels.
  final bool calendar;

  /// Whether [RuviaQuickDays] below the field take today, tomorrow and the day after,
  /// those of them from [firstDate] to [lastDate]. Not in a [dense] field.
  final bool quickDays;

  /// Whether the field may be left empty: then a button in it empties it again.
  final bool clearable;

  /// See `RuviaPickerBox.dense`.
  final bool dense;
  final bool enabled;
  final Function(String)? onChanged;

  const RuviaDateField({
    super.key,
    required this.label,
    required this.controller,
    this.errorText,
    this.helperText,
    this.hintText,
    this.initialDate,
    this.firstDate,
    this.lastDate,
    this.calendar = false,
    this.quickDays = false,
    this.clearable = false,
    this.dense = false,
    this.enabled = true,
    this.onChanged,
  });

  /// The day [text] names, written as the language writes dates; null when it names
  /// none from [firstDay] to [lastDay], such as one with a year of two digits.
  static DateTime? parse(BuildContext context, String text) {
    final day = MaterialLocalizations.of(context).parseCompactDate(text.trim());
    if (day == null || day.isBefore(firstDay) || day.isAfter(lastDay)) return null;

    return day;
  }

  /// [day] as the language writes dates: what [parse] reads.
  static String format(BuildContext context, DateTime day) => MaterialLocalizations.of(context).formatCompactDate(day);

  DateTime get _first => DateUtils.dateOnly(firstDate ?? firstDay);

  DateTime get _last => DateUtils.dateOnly(lastDate ?? lastDay);

  Future<void> _pick(BuildContext context) async {
    final initial = parse(context, controller.text) ?? initialDate ?? DateTime.now();
    final picked = calendar
        ? await _pickInCalendar(context, initial)
        : await RuviaWheelSheet.showDate(context, title: label, initial: initial, first: _first, last: _last);
    if (picked == null || !context.mounted) return;

    _write(format(context, picked));
  }

  // On the root navigator, as the wheels open, and on the nearest day it may show.
  Future<DateTime?> _pickInCalendar(BuildContext context, DateTime initial) {
    final day = DateUtils.dateOnly(initial);

    return showDatePicker(
      context: context,
      useRootNavigator: true,
      helpText: label,
      initialDate: day.isBefore(_first) ? _first : (day.isAfter(_last) ? _last : day),
      firstDate: _first,
      lastDate: _last,
      routeSettings: const RouteSettings(name: "ruviaCalendar"),
    );
  }

  void _write(String text) {
    if (text == controller.text) return;

    controller.text = text;
    onChanged?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final box = RuviaPickerBox(
          label: label,
          text: controller.text,
          hintText: hintText ?? MaterialLocalizations.of(context).dateHelpText,
          semanticsHint: RuviaKitLocalizations.of(context)!.pickerDateHint,
          icon: Icons.calendar_today_outlined,
          errorText: errorText,
          helperText: helperText,
          dense: dense,
          enabled: enabled,
          onPressed: () => _pick(context),
          onCleared: clearable ? () => _write("") : null,
        );
        if (!quickDays || dense) return box;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            box,
            const SizedBox(height: RuviaSpacing.space2),
            RuviaQuickDays(controller: controller, firstDate: firstDate, lastDate: lastDate, enabled: enabled, onChanged: onChanged),
          ],
        );
      },
    );
  }
}

/// Buttons that take today, tomorrow and the day after into a [RuviaDateField]'s
/// [controller], as the field writes days, and call [onChanged] with it: "Heute",
/// "Morgen" and "Übermorgen", each with its day, the one the controller holds marked.
///
/// `RuviaDateField(quickDays: true)` shows them below the field; a form that puts the
/// field beside another, too narrow for the three, places them below both itself.
class RuviaQuickDays extends StatelessWidget {
  final TextEditingController controller;

  /// The days that may be taken; the others' buttons are disabled.
  final DateTime? firstDate;
  final DateTime? lastDate;
  final bool enabled;
  final Function(String)? onChanged;

  const RuviaQuickDays({super.key, required this.controller, this.firstDate, this.lastDate, this.enabled = true, this.onChanged});

  void _write(String text) {
    if (text == controller.text) return;

    controller.text = text;
    onChanged?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;
    final first = DateUtils.dateOnly(firstDate ?? RuviaDateField.firstDay);
    final last = DateUtils.dateOnly(lastDate ?? RuviaDateField.lastDay);
    final today = DateUtils.dateOnly(DateTime.now());
    final days = [
      ("ruviaQuickDayToday", l10n.pickerToday, today),
      ("ruviaQuickDayTomorrow", l10n.pickerTomorrow, DateUtils.addDaysToDate(today, 1)),
      ("ruviaQuickDayAfterTomorrow", l10n.pickerDayAfterTomorrow, DateUtils.addDaysToDate(today, 2)),
    ];

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final chosen = RuviaDateField.parse(context, controller.text);

        return Row(
          spacing: RuviaSpacing.space2,
          children: [
            for (final (key, name, day) in days)
              Expanded(
                child: _QuickDay(
                  key: Key(key),
                  name: name,
                  day: day,
                  chosen: chosen != null && DateUtils.isSameDay(chosen, day),
                  onPressed: enabled && !day.isBefore(first) && !day.isAfter(last) ? () => _write(RuviaDateField.format(context, day)) : null,
                ),
              ),
          ],
        );
      },
    );
  }
}

// A button below the field that takes one day: its name, such as "Heute", above the day.
class _QuickDay extends StatelessWidget {
  final String name;
  final DateTime day;
  final bool chosen;

  /// Null while the day cannot be taken.
  final Function()? onPressed;

  const _QuickDay({super.key, required this.name, required this.day, required this.chosen, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final shortDay = MaterialLocalizations.of(context).formatShortMonthDay(day);
    final onPressed = this.onPressed;

    // One node that takes the tap and the keyboard's focus from the InkWell, with the
    // label and state from here.
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: chosen,
        enabled: onPressed != null,
        label: "$name, $shortDay",
        child: Opacity(
          opacity: onPressed == null ? 0.5 : 1,
          child: RuviaFocusRing(
            borderRadius: BorderRadius.circular(RuviaRadius.md),
            child: Material(
              color: chosen ? colors.primary : colors.field,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(RuviaRadius.md),
                side: chosen ? BorderSide.none : BorderSide(color: colors.lineStrong),
              ),
              child: InkWell(
                borderRadius: BorderRadius.circular(RuviaRadius.md),
                onTap: onPressed,
                child: Padding(
                  padding: const EdgeInsets.all(RuviaSpacing.space2),
                  // In a button too narrow for "Übermorgen", on the narrowest phones, the text
                  // shrinks rather than lose its end.
                  child: ExcludeSemantics(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(name, maxLines: 1, style: textTheme.bodySmall?.copyWith(color: chosen ? colors.onPrimary : colors.inkMuted)),
                          Text(shortDay, maxLines: 1, style: textTheme.labelLarge?.copyWith(color: chosen ? colors.onPrimary : colors.ink)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
