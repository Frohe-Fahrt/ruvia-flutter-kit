import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/config/ruvia_fonts.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/logic/models/enums/announcement_kind.dart";

/// An announcement of the control centre as passengers see it: a restriction on gold
/// with a warning sign, anything else on grey with an i. Under its text stand the
/// services it is about, when it names some, and until when it shows.
class RuviaAnnouncementBanner extends StatelessWidget {
  final AnnouncementKind kind;
  final String title;
  final String body;

  /// The names of the services it is about; empty when it is about every service.
  final List<String> serviceNames;

  /// When it stops showing, in local time.
  final DateTime endsAt;

  /// Hides it; without, the banner has no button to hide it.
  final Function()? onDismiss;

  const RuviaAnnouncementBanner({
    super.key,
    required this.kind,
    required this.title,
    required this.body,
    this.serviceNames = const [],
    required this.endsAt,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;
    final colors = RuviaColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final disruption = kind == AnnouncementKind.disruption;
    final dismiss = onDismiss;
    final footer = serviceNames.isEmpty ? l10n.announcementUntil(endsAt, endsAt) : l10n.announcementServicesUntil(serviceNames.join(", "), endsAt, endsAt);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(RuviaSpacing.space4, RuviaSpacing.space3, dismiss == null ? RuviaSpacing.space4 : RuviaSpacing.space1, RuviaSpacing.space3),
      decoration: BoxDecoration(color: disruption ? colors.goldSoft : colors.track, borderRadius: BorderRadius.circular(RuviaRadius.md)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 1),
            child: Icon(
              disruption ? Icons.warning_amber_rounded : Icons.info_outline,
              key: const Key("ruviaAnnouncementIcon"),
              size: RuviaSize.iconSmall,
              color: colors.ink,
              semanticLabel: kind.getName(context),
            ),
          ),
          const SizedBox(width: RuviaSpacing.space3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.bodyMedium?.copyWith(fontFamily: RuviaFonts.semiBold)),
                Text(body, style: textTheme.bodyMedium),
                const SizedBox(height: RuviaSpacing.space1),
                Text(
                  footer,
                  key: const Key("ruviaAnnouncementFooter"),
                  style: textTheme.bodySmall?.copyWith(color: colors.inkMuted),
                ),
              ],
            ),
          ),
          if (dismiss != null)
            // The button keeps its full target but sits as high as the title.
            Transform.translate(
              offset: const Offset(0, -RuviaSpacing.space2),
              // A screen reader hears which notice the button hides, among several.
              child: Semantics(
                button: true,
                label: l10n.announcementDismissTitled(title),
                onTap: dismiss,
                excludeSemantics: true,
                child: IconButton(
                  key: const Key("ruviaAnnouncementDismiss"),
                  icon: Icon(Icons.close, size: RuviaSize.iconSmall, color: colors.ink),
                  tooltip: l10n.announcementDismiss,
                  onPressed: dismiss,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
