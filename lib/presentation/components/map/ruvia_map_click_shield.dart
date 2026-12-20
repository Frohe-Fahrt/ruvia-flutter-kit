import "package:flutter/material.dart";
import "package:pointer_interceptor/pointer_interceptor.dart";

/// Keeps a browser's clicks on [child], a control drawn over one of the kit's maps, from
/// the map below, as `PointerInterceptor` does. The element of the page that keeps them
/// away lies behind [child], as large as it, and takes no stop of Tab: Flutter gives every
/// such element one, which shows no ring and does nothing, so [child]'s buttons are the
/// only stops.
class RuviaMapClickShield extends StatelessWidget {
  /// Whether the clicks are kept away, as in a browser; in an app Flutter keeps them from
  /// the map itself, and no element is put in.
  final bool intercepting;
  final Widget child;

  const RuviaMapClickShield({super.key, required this.intercepting, required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: ExcludeFocus(
            child: PointerInterceptor(intercepting: intercepting, child: const SizedBox.expand()),
          ),
        ),
        child,
      ],
    );
  }
}
