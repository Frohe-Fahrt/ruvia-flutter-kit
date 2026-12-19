import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/logic/cubit/legal/legal_texts_cubit.dart";
import "package:ruvia_kit/logic/models/enums/legal_text_kind.dart";
import "package:ruvia_kit/logic/models/legal_text.dart";
import "package:ruvia_kit/presentation/components/ruvia_button.dart";
import "package:ruvia_kit/presentation/components/shell/ruvia_page.dart";
import "package:ruvia_kit/presentation/components/spinner.dart";
import "package:ruvia_kit/presentation/components/ruvia_focus_ring.dart";
import "package:url_launcher/url_launcher.dart";

/// One legal text of the installation, by [kind], with its version and when it was
/// published: its paragraphs, or for a text published as a link a button to that page.
/// It needs no session. It reads [LegalTextsCubit], which the app provides, and loads it
/// when it is not loaded, so the page also opens from a link.
class RuviaLegalTextScreen extends StatefulWidget {
  /// Opens the page of a text published as a link; tests replace it.
  @visibleForTesting
  static Future<bool> Function(Uri url) debugOpenLink = launchUrl;

  final LegalTextKind kind;

  const RuviaLegalTextScreen({super.key, required this.kind});

  @override
  State<RuviaLegalTextScreen> createState() => _RuviaLegalTextScreenState();
}

class _RuviaLegalTextScreenState extends State<RuviaLegalTextScreen> {
  @override
  void initState() {
    super.initState();
    context.read<LegalTextsCubit>().init();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;

    return BlocBuilder<LegalTextsCubit, LegalTextsState>(
      builder: (context, legalTextsState) {
        final legalText = legalTextsState.textOf(widget.kind);

        return RuviaPage(
          title: widget.kind.getName(context),
          intro: legalText == null
              ? null
              : l10n.legalTextVersion(legalText.version, MaterialLocalizations.of(context).formatCompactDate(legalText.publishedAt)),
          leading: Navigator.of(context).canPop() ? _buildBack(l10n) : null,
          children: [_buildContent(l10n, legalTextsState, legalText)],
        );
      },
    );
  }

  Widget _buildBack(RuviaKitLocalizations l10n) {
    return Align(
      alignment: Alignment.centerLeft,
      child: TextButton.icon(
        key: const Key("legalTextBack"),
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const Icon(Icons.arrow_back),
        label: Text(l10n.legalTextBack),
      ),
    );
  }

  Widget _buildContent(RuviaKitLocalizations l10n, LegalTextsState legalTextsState, LegalText? legalText) {
    final textTheme = Theme.of(context).textTheme;
    final colors = RuviaColors.of(context);

    if (legalText == null && !legalTextsState.loaded) return const Center(child: Spinner.page());
    if (legalText == null) {
      return Text(
        l10n.legalTextNotPublished,
        key: const Key("legalTextNotPublished"),
        style: textTheme.bodyLarge?.copyWith(color: colors.inkMuted),
      );
    }

    final url = legalText.url;
    if (url != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: RuviaSpacing.space4,
        children: [
          Text(l10n.legalTextOnOwnPage, style: textTheme.bodyLarge),
          RuviaButton.primary(
            key: const Key("legalTextOpenPage"),
            label: l10n.legalTextOpenPage,
            onPressed: () => RuviaLegalTextScreen.debugOpenLink(Uri.parse(url)),
          ),
        ],
      );
    }

    // The text takes the keyboard's focus so it can be selected and copied with keys,
    // and shows it, as every stop of Tab does.
    return RuviaFocusRing(
      borderRadius: BorderRadius.circular(RuviaRadius.sm),
      child: SelectionArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: RuviaSpacing.space4,
          children: [for (final paragraph in legalText.paragraphs) Text(paragraph, style: textTheme.bodyLarge)],
        ),
      ),
    );
  }
}
