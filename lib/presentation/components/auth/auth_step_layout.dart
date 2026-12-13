import "package:flutter/material.dart";
import "package:keyboard_dismisser/keyboard_dismisser.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/presentation/components/ruvia_logo.dart";

/// The page of a sign-in step: the logo, a title, what to do, an optional notice, the
/// field, the buttons and an optional [footer] below them, such as the legal links, at
/// most 480 wide. [introSemanticsLabel] is what a screen reader
/// reads in place of [intro], when the two differ.
class AuthStepLayout extends StatelessWidget {
  final String title;
  final String intro;
  final String? introSemanticsLabel;
  final String? notice;
  final Widget field;
  final List<Widget> actions;
  final Widget? footer;

  const AuthStepLayout({
    super.key,
    required this.title,
    required this.intro,
    required this.field,
    required this.actions,
    this.notice,
    this.introSemanticsLabel,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final notice = this.notice;
    final compact = MediaQuery.sizeOf(context).width < RuviaSize.compactWindowMaxWidth;

    return Scaffold(
      body: KeyboardDismisser(
        child: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: RuviaSize.contentMaxWidth),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: RuviaSpacing.space4),
                // One scroll view for the content and the buttons. On a phone with room to
                // spare the buttons sit at the bottom; with the keyboard up they follow the
                // field, so nothing pinned covers the error below it. In a wider window they
                // always follow the field.
                child: CustomScrollView(
                  slivers: [
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: RuviaSpacing.space8),
                          const Align(alignment: Alignment.centerLeft, child: RuviaLogo(fontSize: 48)),
                          const SizedBox(height: RuviaSpacing.space12),
                          Text(title, style: textTheme.headlineSmall),
                          const SizedBox(height: RuviaSpacing.space2),
                          Text(
                            intro,
                            semanticsLabel: introSemanticsLabel,
                            style: textTheme.bodyLarge?.copyWith(color: colors.inkMuted),
                          ),
                          const SizedBox(height: RuviaSpacing.space6),
                          if (notice != null) ...[
                            DecoratedBox(
                              decoration: BoxDecoration(color: colors.goldSoft, borderRadius: BorderRadius.circular(RuviaRadius.md)),
                              child: Padding(
                                padding: const EdgeInsets.all(RuviaSpacing.space3),
                                child: Text(notice, style: textTheme.bodyMedium),
                              ),
                            ),
                            const SizedBox(height: RuviaSpacing.space4),
                          ],
                          field,
                          if (compact) const Spacer(),
                          const SizedBox(height: RuviaSpacing.space6),
                          for (final action in actions) ...[SizedBox(width: double.infinity, child: action), const SizedBox(height: RuviaSpacing.space2)],
                          ?footer,
                          const SizedBox(height: RuviaSpacing.space2),
                        ],
                      ),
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
