import "package:flutter/material.dart";
import "package:flutter/semantics.dart";
import "package:flutter/services.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/presentation/components/picker/ruvia_picker_box.dart";
import "package:ruvia_kit/presentation/components/picker/ruvia_wheel_sheet.dart";

/// A field for a time of day, which [controller] holds as "HH:MM", on the 24-hour clock.
///
/// By default the time is chosen on wheels and never typed: a click or a tap opens a
/// [RuviaWheelSheet] with the hours and minutes, and "Übernehmen" writes the time into
/// [controller] and calls [onChanged] with it. The wheels open on the field's time; on
/// an empty field at [initialTime], or else at the current time, rounded down to the
/// minutes' steps.
///
/// A [typed] field takes the time from the keyboard instead, for an app used at a desk:
/// see [typed].
///
/// Labelled like a `RuviaField`: label above, error or help below.
class RuviaTimeField extends StatelessWidget {
  static final RegExp _clockTime = RegExp(r"^(\d{1,2})[:.](\d{2})$");
  static final RegExp _digits = RegExp(r"^\d{1,4}$");

  final String label;

  /// Holds the time as "HH:MM", or nothing; while a [typed] field has the focus, what is
  /// typed.
  final TextEditingController controller;
  final String? errorText;
  final String? helperText;

  /// Shown in the empty field; without one "--:--", which fits the narrowest field. A
  /// screen reader says "Uhrzeit wählen" in a field of wheels, and "Uhrzeit eingeben,
  /// z. B. 14:30" in a [typed] one, either way.
  final String? hintText;

  /// Where the wheels start while the field is empty.
  final TimeOfDay? initialTime;

  /// The steps of the minute wheel.
  final int minuteInterval;

  /// Whether the time is typed, such as "14:30", and no wheels open. The field takes
  /// what [parse] reads, so "1430", "9" and "9.30" as well, and calls [onChanged] with
  /// the time as "HH:MM" as soon as what is typed names one, or else with what is
  /// typed. When the field loses the focus or Enter is pressed, it writes the time it
  /// read as "HH:MM".
  final bool typed;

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
    this.typed = false,
    this.clearable = false,
    this.dense = false,
    this.enabled = true,
    this.onChanged,
  });

  /// The time [text] names, or null when it names none. It reads "H:MM" and "HH:MM",
  /// with a point in place of the colon too, and digits alone: an hour of one or two
  /// digits ("9" is 09:00), or the hour followed by two digits of minutes ("930" is
  /// 09:30, "1430" is 14:30).
  static TimeOfDay? parse(String text) {
    final trimmed = text.trim();
    final match = _clockTime.firstMatch(trimmed);
    if (match != null) return _time(int.parse(match.group(1)!), int.parse(match.group(2)!));
    if (!_digits.hasMatch(trimmed)) return null;
    if (trimmed.length <= 2) return _time(int.parse(trimmed), 0);

    final hours = trimmed.length - 2;
    return _time(int.parse(trimmed.substring(0, hours)), int.parse(trimmed.substring(hours)));
  }

  static TimeOfDay? _time(int hour, int minute) => hour > 23 || minute > 59 ? null : TimeOfDay(hour: hour, minute: minute);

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
    if (typed) return _TypedTimeBox(field: this);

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

// A typed RuviaTimeField: a text field that looks like the field of wheels, dense or not.
class _TypedTimeBox extends StatefulWidget {
  /// The widest time the field shows; whether the clock fits is decided by it and by
  /// the hint, so that the clock does not come and go while a time is typed.
  static const String _widest = "00:00";

  /// The room a text field keeps beside its text for the cursor: its width, 2, and a gap of 1.
  static const double _caretRoom = 3;

  final RuviaTimeField field;

  const _TypedTimeBox({required this.field});

  @override
  State<_TypedTimeBox> createState() => _TypedTimeBoxState();
}

class _TypedTimeBoxState extends State<_TypedTimeBox> {
  final FocusNode _focusNode = FocusNode();

  RuviaTimeField get _field => widget.field;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_focusChanged);
  }

  @override
  void dispose() {
    _focusNode.removeListener(_focusChanged);
    _focusNode.dispose();
    super.dispose();
  }

  void _focusChanged() {
    if (!_focusNode.hasFocus) _tidy();
  }

  // The time typed, written as "HH:MM"; onChanged has had it already.
  void _tidy() {
    final time = RuviaTimeField.parse(_field.controller.text);
    if (time == null) return;

    final text = RuviaTimeField.format(time);
    if (text != _field.controller.text) _field.controller.text = text;
  }

  void _changed(String text) {
    final time = RuviaTimeField.parse(text);
    _field.onChanged?.call(time == null ? text : RuviaTimeField.format(time));
  }

  void _clear() {
    _field.controller.clear();
    _field.onChanged?.call("");
  }

  @override
  Widget build(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;
    final colors = RuviaColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final field = _field;
    final error = field.errorText;
    final subtext = field.dense ? null : (error ?? field.helperText);
    final style = textTheme.bodyLarge?.copyWith(color: field.enabled ? colors.ink : colors.inkMuted, fontFeatures: const [FontFeature.tabularFigures()]);
    final hint = field.hintText ?? "--:--";
    final hintStyle = Theme.of(context).inputDecorationTheme.hintStyle ?? style;

    final box = ListenableBuilder(
      listenable: field.controller,
      builder: (context, _) {
        final clearShown = field.clearable && field.enabled && field.controller.text.isNotEmpty;

        return LayoutBuilder(
          builder: (context, constraints) => Semantics(
            label: field.label,
            hint: field.controller.text.isEmpty ? l10n.pickerTimeTypedHint : null,
            validationResult: error == null ? SemanticsValidationResult.none : SemanticsValidationResult.invalid,
            child: TextField(
              controller: field.controller,
              focusNode: _focusNode,
              style: style,
              enabled: field.enabled,
              keyboardType: TextInputType.datetime,
              textInputAction: TextInputAction.done,
              autocorrect: false,
              enableSuggestions: false,
              inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r"[0-9:.]")), LengthLimitingTextInputFormatter(5)],
              onChanged: _changed,
              onSubmitted: (_) => _tidy(),
              decoration: InputDecoration(
                // The shape shown, which a screen reader leaves for the hint above.
                hint: ExcludeSemantics(child: Text(hint, style: hintStyle, maxLines: 1)),
                // An empty error widget turns the border red and takes no room.
                error: error == null ? null : const SizedBox.shrink(),
                constraints: BoxConstraints(minHeight: field.dense ? RuviaSize.controlSmall : RuviaSize.control),
                contentPadding: field.dense ? RuviaPickerBox.densePadding : null,
                prefixIcon:
                    RuviaPickerBox.iconFits(
                          context,
                          width: constraints.maxWidth,
                          text: _TypedTimeBox._widest,
                          style: style,
                          dense: field.dense,
                          clearShown: clearShown,
                          textExtra: _TypedTimeBox._caretRoom,
                        ) &&
                        RuviaPickerBox.iconFits(context, width: constraints.maxWidth, text: hint, style: hintStyle, dense: field.dense, clearShown: false)
                    ? const Icon(Icons.schedule, size: RuviaSize.iconSmall)
                    : null,
                prefixIconConstraints: BoxConstraints(
                  minWidth: RuviaPickerBox.iconWidth(dense: field.dense),
                  minHeight: RuviaSize.controlSmall,
                ),
                suffixIcon: clearShown
                    ? IconButton(
                        key: const Key("ruviaPickerClear"),
                        icon: Icon(Icons.close, size: RuviaSize.iconSmall, color: colors.inkMuted),
                        tooltip: l10n.pickerClear(field.label),
                        visualDensity: VisualDensity.compact,
                        onPressed: _clear,
                      )
                    : null,
              ),
            ),
          ),
        );
      },
    );

    if (field.dense) return box;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        ExcludeSemantics(
          child: Text(field.label, style: textTheme.bodySmall?.copyWith(color: colors.inkMuted)),
        ),
        const SizedBox(height: RuviaSpacing.space1),
        box,
        if (subtext != null) ...[
          const SizedBox(height: RuviaSpacing.space1),
          // A live region, so a screen reader reads out a new error or notice.
          Semantics(
            liveRegion: true,
            child: Text(subtext, style: textTheme.bodySmall?.copyWith(color: error == null ? colors.inkMuted : colors.errorText)),
          ),
        ],
      ],
    );
  }
}
