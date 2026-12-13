import "package:flutter/material.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/presentation/components/picker/ruvia_picker_box.dart";
import "package:ruvia_kit/presentation/components/picker/ruvia_wheel_sheet.dart";

/// A field for a time of day, chosen on wheels and never typed: a click or a tap opens a
/// [RuviaWheelSheet] with the hours and minutes, and "Übernehmen" writes the time into
/// [controller] as "HH:MM", on the 24-hour clock, and calls [onChanged] with it.
///
/// Labelled like a `RuviaField`: label above, error or help below. The wheels open on
/// the field's time; on an empty field at [initialTime], or else at the current time,
/// rounded down to the minutes' steps.
class RuviaTimeField extends StatelessWidget {
  static final RegExp _clockTime = RegExp(r"^(\d{1,2}):(\d{2})$");

  final String label;

  /// Holds the time as "HH:MM", or nothing.
  final TextEditingController controller;
  final String? errorText;
  final String? helperText;

  /// Shown in the empty field; "--:--" without one, which fits the narrowest field. A
  /// screen reader says "Uhrzeit wählen" either way.
  final String? hintText;

  /// Where the wheels start while the field is empty.
  final TimeOfDay? initialTime;

  /// The steps of the minute wheel.
  final int minuteInterval;

  /// Whether the field may be left empty: then a button in it empties it again.
  final bool clearable;

  /// See `RuviaPickerBox.dense`.
  final bool dense;
  final bool enabled;
  final Function(String)? onChanged;

  const RuviaTimeField({
    super.key,
    required this.label,
    required this.controller,
    this.errorText,
    this.helperText,
    this.hintText,
    this.initialTime,
    this.minuteInterval = RuviaWheelSheet.defaultMinuteInterval,
    this.clearable = false,
    this.dense = false,
    this.enabled = true,
    this.onChanged,
  });

  /// The time [text] names, written "H:MM" or "HH:MM"; null when it names none.
  static TimeOfDay? parse(String text) {
    final match = _clockTime.firstMatch(text.trim());
    if (match == null) return null;

    final hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    if (hour > 23 || minute > 59) return null;

    return TimeOfDay(hour: hour, minute: minute);
  }

  /// [time] as the field writes it, "HH:MM": what [parse] reads.
  static String format(TimeOfDay time) => "${time.hour.toString().padLeft(2, "0")}:${time.minute.toString().padLeft(2, "0")}";

  TimeOfDay _startTime() {
    final time = parse(controller.text) ?? initialTime;
    if (time != null) return time;

    final now = TimeOfDay.now();
    return TimeOfDay(hour: now.hour, minute: now.minute - now.minute % minuteInterval);
  }

  Future<void> _pick(BuildContext context) async {
    final picked = await RuviaWheelSheet.showTime(context, title: label, initial: _startTime(), minuteInterval: minuteInterval);
    if (picked == null || !context.mounted) return;

    _write(format(picked));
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
        hintText: hintText ?? "--:--",
        semanticsHint: RuviaKitLocalizations.of(context)!.pickerTimeHint,
        icon: Icons.schedule,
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
