import "package:flutter/cupertino.dart";
import "package:flutter/gestures.dart";
import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/presentation/components/ruvia_button.dart";

/// A sheet from the bottom with wheels to turn to a time of day or to a day, and a
/// button that takes what they show. Closing it any other way changes nothing.
///
/// Open it with [showTime] or [showDate].
class RuviaWheelSheet extends StatefulWidget {
  /// The wheels' height: five rows, the middle one chosen.
  static const double wheelHeight = 216;

  /// The steps of the minute wheel, unless a caller asks for others.
  static const int defaultMinuteInterval = 5;

  final String title;
  final CupertinoDatePickerMode mode;
  final DateTime initial;
  final DateTime? first;
  final DateTime? last;
  final int minuteInterval;

  const RuviaWheelSheet({
    super.key,
    required this.title,
    required this.mode,
    required this.initial,
    this.first,
    this.last,
    this.minuteInterval = defaultMinuteInterval,
  });

  /// Opens the wheels for hours and minutes, on the 24-hour clock, at [initial]; returns
  /// the time taken. The minutes go in steps of [minuteInterval], unless [initial] lies
  /// between two steps: then they go one by one, so that the time the sheet opens on can
  /// be taken as it is.
  static Future<TimeOfDay?> showTime(
    BuildContext context, {
    required String title,
    required TimeOfDay initial,
    int minuteInterval = defaultMinuteInterval,
  }) async {
    final picked = await _show(
      context,
      RuviaWheelSheet(
        title: title,
        mode: CupertinoDatePickerMode.time,
        initial: DateTime(2000, 1, 1, initial.hour, initial.minute),
        minuteInterval: initial.minute % minuteInterval == 0 ? minuteInterval : 1,
      ),
    );

    return picked == null ? null : TimeOfDay.fromDateTime(picked);
  }

  /// Opens the wheels for day, month and year at [initial], or the nearest day from
  /// [first] to [last]; returns the day taken.
  static Future<DateTime?> showDate(
    BuildContext context, {
    required String title,
    required DateTime initial,
    required DateTime first,
    required DateTime last,
  }) async {
    final firstDay = DateUtils.dateOnly(first);
    final lastDay = DateUtils.dateOnly(last);
    final day = DateUtils.dateOnly(initial);
    final picked = await _show(
      context,
      RuviaWheelSheet(
        title: title,
        mode: CupertinoDatePickerMode.date,
        initial: day.isBefore(firstDay) ? firstDay : (day.isAfter(lastDay) ? lastDay : day),
        first: firstDay,
        last: lastDay,
      ),
    );

    return picked == null ? null : DateUtils.dateOnly(picked);
  }

  // On the app's root navigator, so the sheet covers the app's navigation bar as a dialog
  // does, even when the field sits in a page of a nested navigator.
  static Future<DateTime?> _show(BuildContext context, RuviaWheelSheet sheet) {
    return showModalBottomSheet<DateTime>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: RuviaSize.contentMaxWidth),
      backgroundColor: RuviaColors.of(context).surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(RuviaRadius.xl))),
      routeSettings: const RouteSettings(name: "ruviaWheelSheet"),
      builder: (_) => sheet,
    );
  }

  @override
  State<RuviaWheelSheet> createState() => _RuviaWheelSheetState();
}

class _RuviaWheelSheetState extends State<RuviaWheelSheet> {
  late DateTime _chosen = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;
    final colors = RuviaColors.of(context);
    final theme = Theme.of(context);

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(RuviaSpacing.space5, RuviaSpacing.space3, RuviaSpacing.space3, RuviaSpacing.space5),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(header: true, child: Text(widget.title, style: theme.textTheme.titleMedium)),
                ),
                IconButton(
                  key: const Key("ruviaWheelClose"),
                  icon: const Icon(Icons.close),
                  color: colors.ink,
                  tooltip: l10n.pickerClose,
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: RuviaSpacing.space2),
            Padding(
              padding: const EdgeInsets.only(right: RuviaSpacing.space2),
              child: SizedBox(
                height: RuviaWheelSheet.wheelHeight,
                child: CupertinoTheme(
                  // The wheels in the app's theme, light or dark, in its typeface.
                  data: CupertinoThemeData(
                    brightness: theme.brightness,
                    textTheme: CupertinoTextThemeData(
                      dateTimePickerTextStyle: theme.textTheme.titleLarge?.copyWith(color: colors.ink, fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                  ),
                  // A mouse drags the wheels as a finger does; a browser lets only touch drag
                  // a scrollable unless it is told otherwise.
                  child: ScrollConfiguration(
                    behavior: ScrollConfiguration.of(context).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
                    child: CupertinoDatePicker(
                      key: const Key("ruviaWheel"),
                      mode: widget.mode,
                      initialDateTime: widget.initial,
                      minimumDate: widget.first,
                      maximumDate: widget.last,
                      minuteInterval: widget.minuteInterval,
                      use24hFormat: true,
                      showDayOfWeek: widget.mode == CupertinoDatePickerMode.date,
                      onDateTimeChanged: (chosen) => _chosen = chosen,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: RuviaSpacing.space4),
            Padding(
              padding: const EdgeInsets.only(right: RuviaSpacing.space2),
              child: RuviaButton.primary(
                key: const Key("ruviaWheelApply"),
                label: l10n.pickerApply,
                icon: Icons.check,
                onPressed: () => Navigator.pop(context, _chosen),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
