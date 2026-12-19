import "package:flutter/material.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/presentation/components/ruvia_focus_ring.dart";
import "package:ruvia_kit/presentation/components/ruvia_logo.dart";

/// A part of an app: one entry in the navigation of [RuviaAppShell].
class RuviaShellItem {
  /// Names the entry in its key, `shellNav-<name>`.
  final String name;
  final IconData icon;
  final String label;

  const RuviaShellItem({required this.name, required this.icon, required this.label});
}

/// Holds the signed-in parts of an app and the navigation between them: a bar at the
/// bottom on a phone, a bar on top with the logo in a wider window.
///
/// [child] is the part shown, the one at [currentIndex] of [items]; [onSelected] gets
/// the index of the entry chosen, the current one too.
class RuviaAppShell extends StatelessWidget {
  final List<RuviaShellItem> items;
  final int currentIndex;
  final Function(int) onSelected;
  final Widget child;

  const RuviaAppShell({super.key, required this.items, required this.currentIndex, required this.onSelected, required this.child});

  /// How high the bar on top of a wide window is.
  static const double topBarHeight = 64;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.sizeOf(context).width < RuviaSize.compactWindowMaxWidth) {
      return Scaffold(
        body: child,
        bottomNavigationBar: _BottomNavigation(items: items, currentIndex: currentIndex, onSelected: onSelected),
      );
    }

    return Scaffold(
      body: Column(
        children: [
          _TopBar(items: items, currentIndex: currentIndex, onSelected: onSelected),
          // The bar above keeps the page clear of the status bar.
          Expanded(
            child: MediaQuery.removePadding(context: context, removeTop: true, child: child),
          ),
        ],
      ),
    );
  }
}

class _BottomNavigation extends StatelessWidget {
  final List<RuviaShellItem> items;
  final int currentIndex;
  final Function(int) onSelected;

  const _BottomNavigation({required this.items, required this.currentIndex, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final labelStyle = Theme.of(context).textTheme.labelSmall;

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: colors.line)),
      ),
      child: NavigationBar(
        key: const Key("shellBottomNavigation"),
        height: 80,
        elevation: 0,
        backgroundColor: colors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: colors.mintSoft,
        selectedIndex: currentIndex,
        onDestinationSelected: onSelected,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => labelStyle?.copyWith(color: states.contains(WidgetState.selected) ? colors.ink : colors.inkMuted),
        ),
        destinations: [
          for (final item in items)
            NavigationDestination(
              key: Key("shellNav-${item.name}"),
              icon: _DestinationIcon(icon: item.icon, color: colors.inkMuted),
              selectedIcon: _DestinationIcon(icon: item.icon, color: colors.ink),
              label: item.label,
            ),
        ],
      ),
    );
  }
}

/// A destination's icon, centred in the indicator's room, with the focus ring around the
/// indicator while the keyboard focuses the destination: the selected destination's
/// indicator is already filled, so only a ring shows its focus.
class _DestinationIcon extends StatelessWidget {
  // NavigationBar's indicator, a stadium of this size, sits behind the icon.
  static const Size _indicatorSize = Size(64, 32);

  final IconData icon;
  final Color color;

  const _DestinationIcon({required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    // The nearest focus above is the destination's own, which NavigationBar holds.
    return RuviaFocusRing.ofAncestor(
      borderRadius: BorderRadius.circular(_indicatorSize.height / 2),
      child: SizedBox.fromSize(
        size: _indicatorSize,
        child: Center(child: Icon(icon, color: color)),
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  final List<RuviaShellItem> items;
  final int currentIndex;
  final Function(int) onSelected;

  const _TopBar({required this.items, required this.currentIndex, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final width = MediaQuery.sizeOf(context).width;

    return DecoratedBox(
      key: const Key("shellTopBar"),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(bottom: BorderSide(color: colors.line)),
      ),
      child: SafeArea(
        bottom: false,
        child: Container(
          height: RuviaAppShell.topBarHeight,
          padding: EdgeInsets.symmetric(horizontal: width >= 1280 ? RuviaSpacing.space8 : RuviaSpacing.space6),
          child: Row(
            children: [
              const RuviaLogo(fontSize: 26),
              // The links shrink, rather than overflow, where they do not fit beside the
              // logo: a narrow window with large text.
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Semantics(
                      container: true,
                      label: RuviaKitLocalizations.of(context)!.shellNavigation,
                      child: Row(
                        spacing: RuviaSpacing.space2,
                        children: [
                          for (final (index, item) in items.indexed) _TopBarLink(item: item, selected: index == currentIndex, onTap: () => onSelected(index)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopBarLink extends StatelessWidget {
  final RuviaShellItem item;
  final bool selected;
  final Function() onTap;

  const _TopBarLink({required this.item, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final color = selected ? colors.ink : colors.inkMuted;

    return Semantics(
      button: true,
      selected: selected,
      child: RuviaFocusRing(
        borderRadius: BorderRadius.circular(RuviaSize.controlSmall / 2),
        child: Material(
          color: selected ? colors.mintSoft : Colors.transparent,
          shape: const StadiumBorder(),
          child: InkWell(
            key: Key("shellNav-${item.name}"),
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Container(
              height: RuviaSize.controlSmall,
              padding: const EdgeInsets.symmetric(horizontal: RuviaSpacing.space4),
              child: Row(
                children: [
                  Icon(item.icon, size: RuviaSize.iconSmall, color: color),
                  const SizedBox(width: RuviaSpacing.space2),
                  Text(item.label, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
