import "package:flutter/material.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/presentation/components/picker/ruvia_picker_box.dart";
import "package:ruvia_kit/presentation/components/picker/ruvia_wheel_sheet.dart";

/// A field for a day, chosen on wheels and never typed: a click or a tap opens a
/// [RuviaWheelSheet] with day, month and year, and "Übernehmen" writes the day into
/// [controller] as the language writes dates, such as "14.12.2026", and calls
/// [onChanged] with it.
///
/// Labelled like a `RuviaField`: label above, error or help below. The wheels open on
/// the field's day; on an empty field at [initialDate], or else today; always within
/// [firstDate] and [lastDate].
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

  Future<void> _pick(BuildContext context) async {
    final picked = await RuviaWheelSheet.showDate(
      context,
      title: label,
      initial: parse(context, controller.text) ?? initialDate ?? DateTime.now(),
      first: firstDate ?? firstDay,
      last: lastDate ?? lastDay,
    );
    if (picked == null || !context.mounted) return;

    _write(format(context, picked));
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
      builder: (context, _) => RuviaPickerBox(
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
      ),
    );
  }
}
