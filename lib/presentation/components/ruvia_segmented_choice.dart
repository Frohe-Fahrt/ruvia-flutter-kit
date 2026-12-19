import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/config/ruvia_fonts.dart";
import "package:ruvia_kit/presentation/components/ruvia_focus_ring.dart";

/// One choice of a [RuviaSegmentedChoice]: its value, its label and the key of its
/// segment.
class RuviaSegmentedChoiceOption<T> {
  final T value;
  final String label;
  final Key? key;

  const RuviaSegmentedChoiceOption({required this.value, required this.label, this.key});
}

/// A choice of one of a few [options], side by side on a track, the chosen one raised.
class RuviaSegmentedChoice<T> extends StatelessWidget {
  /// What the choice is about, for a screen reader.
  final String label;
  final List<RuviaSegmentedChoiceOption<T>> options;
  final T selected;
  final Function(T) onChanged;
  final bool enabled;

  const RuviaSegmentedChoice({super.key, required this.label, required this.options, required this.selected, required this.onChanged, this.enabled = true});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);

    return Semantics(
      label: label,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(RuviaSpacing.space1),
        decoration: BoxDecoration(color: colors.track, borderRadius: BorderRadius.circular(RuviaRadius.md)),
        child: Row(
          spacing: RuviaSpacing.space1,
          children: [
            for (final option in options)
              Expanded(
                child: _Segment(
                  key: option.key,
                  label: option.label,
                  selected: option.value == selected,
                  onPressed: enabled && option.value != selected ? () => onChanged(option.value) : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  final String label;
  final bool selected;
  final Function()? onPressed;

  const _Segment({super.key, required this.label, required this.selected, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final style = Theme.of(context).textTheme.labelLarge
        ?.copyWith(fontFamily: selected ? RuviaFonts.semiBold : RuviaFonts.medium, color: selected ? colors.ink : colors.inkMuted);

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      child: RuviaFocusRing(
        borderRadius: BorderRadius.circular(RuviaRadius.sm),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: selected ? colors.surface : null,
            borderRadius: BorderRadius.circular(RuviaRadius.sm),
            boxShadow: selected ? colors.shadowCard : null,
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onPressed,
              borderRadius: BorderRadius.circular(RuviaRadius.sm),
              child: Container(
                height: RuviaSize.controlSmall,
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: RuviaSpacing.space2),
                child: Text(label, style: style, maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
