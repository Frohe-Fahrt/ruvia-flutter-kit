import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/logic/models/enums/passenger_need.dart";
import "package:ruvia_kit/presentation/components/ruvia_focus_ring.dart";

/// A list of [choices], each a row with a checkbox, its icon and its name, of which any
/// number may be chosen: the needs of a profile or of a ride.
class RuviaNeedChoice extends StatelessWidget {
  final List<PassengerNeed> choices;
  final List<PassengerNeed> selected;

  /// Gets the needs chosen after a tap, in the order of [choices].
  final Function(List<PassengerNeed>) onChanged;
  final bool enabled;

  const RuviaNeedChoice({super.key, required this.choices, required this.selected, required this.onChanged, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final need in choices)
          _NeedRow(key: Key("need-${need.label}"), need: need, checked: selected.contains(need), onToggle: enabled ? () => onChanged(_toggled(need)) : null),
      ],
    );
  }

  List<PassengerNeed> _toggled(PassengerNeed need) {
    final wanted = selected.contains(need) ? selected.where((chosen) => chosen != need).toSet() : {...selected, need};
    return [
      for (final choice in choices)
        if (wanted.contains(choice)) choice,
    ];
  }
}

class _NeedRow extends StatelessWidget {
  final PassengerNeed need;
  final bool checked;
  final Function()? onToggle;

  const _NeedRow({super.key, required this.need, required this.checked, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final name = need.getName(context);

    // One node that takes the tap and the keyboard's focus from the InkWell, with the
    // label and state from here.
    return MergeSemantics(
      child: Semantics(
        checked: checked,
        enabled: onToggle != null,
        label: name,
        child: RuviaFocusRing(
          borderRadius: BorderRadius.circular(RuviaRadius.sm),
          child: InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(RuviaRadius.sm),
            child: ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: RuviaSize.control),
                child: Row(
                  spacing: RuviaSpacing.space3,
                  children: [
                    ExcludeFocus(
                      child: Checkbox(
                        value: checked,
                        onChanged: onToggle == null ? null : (_) => onToggle!(),
                        activeColor: colors.primary,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ),
                    ),
                    Icon(need.icon, size: RuviaSize.iconSmall, color: colors.inkMuted),
                    Expanded(
                      child: Text(name, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: colors.ink)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
