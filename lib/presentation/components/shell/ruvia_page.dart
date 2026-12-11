import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";

/// A page of a signed-in app: its title and intro, its sections and its main action,
/// with [leading] above the title, such as a link back.
///
/// On a phone the action is pinned to the bottom, above the navigation, and
/// [trailing] scrolls with the sections; in a wider window the action follows the
/// sections and [trailing] follows the action, in a column of at most
/// [RuviaSize.contentMaxWidth].
class RuviaPage extends StatelessWidget {
  final String title;
  final String? intro;
  final Widget? leading;
  final List<Widget> children;
  final Widget? action;
  final List<Widget> trailing;

  const RuviaPage({super.key, required this.title, this.intro, this.leading, required this.children, this.action, this.trailing = const []});

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < RuviaSize.compactWindowMaxWidth;
    final header = _Header(title: title, intro: intro, leading: leading);

    if (compact) {
      return Scaffold(
        body: SafeArea(
          bottom: false,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(RuviaSpacing.space4, RuviaSpacing.space8, RuviaSpacing.space4, RuviaSpacing.space6),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: RuviaSpacing.space6, children: [header, ...children, ...trailing]),
                ),
              ),
              if (action != null) Padding(padding: const EdgeInsets.all(RuviaSpacing.space4), child: action),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(RuviaSpacing.space4, RuviaSpacing.space12, RuviaSpacing.space4, RuviaSpacing.space12 + RuviaSpacing.space4),
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: RuviaSize.contentMaxWidth),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: RuviaSpacing.space6, children: [header, ...children, ?action, ...trailing]),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final String title;
  final String? intro;
  final Widget? leading;

  const _Header({required this.title, this.intro, this.leading});

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: RuviaSpacing.space2,
      children: [
        ?leading,
        Semantics(
          header: true,
          child: Text(title, key: const Key("pageTitle"), style: textTheme.headlineSmall),
        ),
        if (intro != null) Text(intro!, style: textTheme.bodyLarge?.copyWith(color: RuviaColors.of(context).inkMuted)),
      ],
    );
  }
}
