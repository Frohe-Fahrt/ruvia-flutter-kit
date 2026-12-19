import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/logic/cubit/legal/legal_texts_cubit.dart";
import "package:ruvia_kit/logic/models/legal_text.dart";
import "package:ruvia_kit/presentation/components/ruvia_focus_ring.dart";
import "package:url_launcher/url_launcher.dart";

/// The installation's legal texts as a row of links, such as under the sign-in or on an
/// account page, in the order imprint, privacy notice, conditions of carriage and
/// accessibility statement. A text published as a link opens that page in a new tab or
/// the browser; a text published as text calls [onOpenText], where the app opens its
/// route of `RuviaLegalTextScreen`. It shows nothing while no text is published.
///
/// It reads [LegalTextsCubit], which the app provides, and loads it when it is not loaded.
class RuviaLegalLinks extends StatefulWidget {
  /// Opens a text published as a link; tests replace it.
  @visibleForTesting
  static Future<bool> Function(Uri url) debugOpenLink = launchUrl;

  final Function(LegalText) onOpenText;
  final WrapAlignment alignment;

  const RuviaLegalLinks({super.key, required this.onOpenText, this.alignment = WrapAlignment.start});

  @override
  State<RuviaLegalLinks> createState() => _RuviaLegalLinksState();
}

class _RuviaLegalLinksState extends State<RuviaLegalLinks> {
  @override
  void initState() {
    super.initState();
    context.read<LegalTextsCubit>().init();
  }

  void _open(LegalText legalText) {
    final url = legalText.url;
    if (url == null) {
      widget.onOpenText(legalText);
      return;
    }
    RuviaLegalLinks.debugOpenLink(Uri.parse(url));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;

    return BlocBuilder<LegalTextsCubit, LegalTextsState>(
      builder: (context, legalTextsState) {
        if (legalTextsState.legalTexts.isEmpty) return const SizedBox.shrink();

        return Semantics(
          container: true,
          explicitChildNodes: true,
          label: l10n.legalLinksLabel,
          child: Wrap(
            alignment: widget.alignment,
            spacing: RuviaSpacing.space2,
            children: [
              for (final legalText in legalTextsState.legalTexts)
                _LegalLink(key: Key("legalLink-${legalText.kind.name}"), legalText: legalText, onTap: () => _open(legalText)),
            ],
          ),
        );
      },
    );
  }
}

class _LegalLink extends StatelessWidget {
  final LegalText legalText;
  final Function() onTap;

  const _LegalLink({super.key, required this.legalText, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final style = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: colors.inkMuted, decoration: TextDecoration.underline, decorationColor: colors.inkMuted);

    return Semantics(
      container: true,
      link: true,
      child: RuviaFocusRing(
        borderRadius: BorderRadius.circular(RuviaRadius.sm),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(RuviaRadius.sm),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: RuviaSize.controlSmall),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: RuviaSpacing.space1),
              // The mark of leaving the app moves below a name it no longer fits beside, as in
              // a narrow column or with large text, and a name longer than the width wraps.
              child: Wrap(
                spacing: RuviaSpacing.space1,
                crossAxisAlignment: WrapCrossAlignment.center,
                runAlignment: WrapAlignment.center,
                children: [
                  Text(legalText.kind.getName(context), style: style),
                  if (legalText.url != null) Icon(Icons.open_in_new, size: 14, color: colors.inkMuted),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
