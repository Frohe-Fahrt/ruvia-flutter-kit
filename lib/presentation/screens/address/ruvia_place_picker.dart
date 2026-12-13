import "dart:math";

import "package:flutter/material.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/logic/cubit/address/place_picker_cubit.dart";
import "package:ruvia_kit/logic/models/ruvia_place.dart";
import "package:ruvia_kit/logic/services/ruvia_address_search.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_area_map.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";
import "package:ruvia_kit/presentation/components/ruvia_button.dart";
import "package:ruvia_kit/presentation/components/spinner.dart";

/// A map that fills the screen, with a pin in its centre: the user moves the map until
/// the pin points at a place, and takes the address the API finds there. It draws
/// [areas], such as where the app's services run, and says that trips start and end in
/// them. It starts at [start]; without one it shows the [areas], or Germany without
/// them.
///
/// Open it with [show], which returns the place taken, or null when it was closed.
class RuviaPlacePicker extends StatefulWidget {
  /// The closest zoom at which the map still shows too much to point at one address.
  static const double lookUpMinZoom = 14;

  /// The height of the pin, whose tip marks the map's centre.
  static const double pinSize = 48;

  /// The most lines the address under the pin takes.
  static const int addressLines = 2;

  final RuviaAddressSearch search;
  final String title;
  final RuviaPlace? start;
  final List<RuviaMapArea> areas;

  const RuviaPlacePicker({super.key, required this.search, required this.title, this.start, this.areas = const []});

  /// Opens the picker over the current page; returns the place taken.
  static Future<RuviaPlace?> show(
    BuildContext context, {
    required RuviaAddressSearch search,
    required String title,
    RuviaPlace? start,
    List<RuviaMapArea> areas = const [],
  }) {
    return Navigator.of(context).push<RuviaPlace>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => RuviaPlacePicker(search: search, title: title, start: start, areas: areas),
      ),
    );
  }

  @override
  State<RuviaPlacePicker> createState() => _RuviaPlacePickerState();
}

class _RuviaPlacePickerState extends State<RuviaPlacePicker> {
  late final PlacePickerCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = PlacePickerCubit(search: widget.search, start: widget.start);
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  void _onCenterIdle(RuviaMapPoint center, double zoom) {
    final start = widget.start;
    // The map first rests where it started: the start keeps its own address.
    if (start != null && _same(center, start)) return;
    if (zoom < RuviaPlacePicker.lookUpMinZoom) return _cubit.showFromAfar();
    _cubit.lookUp(_rounded(center.latitude), _rounded(center.longitude));
  }

  // To six decimals, a tenth of a metre: MapLibre hands the centre back with float noise.
  static double _rounded(double degrees) => (degrees * 1e6).roundToDouble() / 1e6;

  // About a metre apart at most; MapLibre hands the centre back a little rounded.
  static bool _same(RuviaMapPoint center, RuviaPlace place) {
    return (center.latitude - place.latitude).abs() < 1e-5 && (center.longitude - place.longitude).abs() < 1e-5;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = RuviaKitLocalizations.of(context)!;
    final colors = RuviaColors.of(context);
    final start = widget.start;

    return Scaffold(
      body: Column(
        children: [
          Material(
            color: colors.surface,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(RuviaSpacing.space2, RuviaSpacing.space2, RuviaSpacing.space4, RuviaSpacing.space2),
                child: Row(
                  children: [
                    IconButton(
                      key: const Key("placePickerClose"),
                      icon: const Icon(Icons.close),
                      color: colors.ink,
                      tooltip: l10n.placePickerClose,
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: RuviaSpacing.space2),
                    Expanded(
                      child: Semantics(header: true, child: Text(widget.title, style: Theme.of(context).textTheme.titleLarge)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                RuviaAreaMap(
                  areas: widget.areas,
                  center: start == null ? null : RuviaMapPoint(latitude: start.latitude, longitude: start.longitude),
                  framesShapes: start == null,
                  onCenterIdle: _onCenterIdle,
                  fillsScreen: true,
                ),
                // The pin's tip sits on the map's centre.
                IgnorePointer(
                  child: Center(
                    child: Transform.translate(
                      offset: const Offset(0, -RuviaPlacePicker.pinSize / 2),
                      child: Icon(Icons.location_on, key: const Key("placePickerPin"), size: RuviaPlacePicker.pinSize, color: colors.primary),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Material(
            color: colors.surface,
            child: SafeArea(
              top: false,
              minimum: const EdgeInsets.only(bottom: RuviaSpacing.space4),
              child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: RuviaSize.contentMaxWidth),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(RuviaSpacing.space4, RuviaSpacing.space4, RuviaSpacing.space4, 0),
                    child: BlocBuilder<PlacePickerCubit, PlacePickerState>(
                      bloc: _cubit,
                      builder: (context, pickerState) {
                        final place = pickerState.place;

                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              widget.areas.isEmpty ? l10n.placePickerHint : l10n.placePickerHintWithAreas,
                              key: const Key("placePickerHint"),
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.inkMuted),
                            ),
                            const SizedBox(height: RuviaSpacing.space2),
                            // Room for two lines of the address, so that the map keeps its size
                            // while the text under it changes.
                            ConstrainedBox(
                              constraints: BoxConstraints(minHeight: max(RuviaSize.controlSmall, _addressHeight(context))),
                              child: Align(alignment: Alignment.centerLeft, child: _buildAddress(pickerState)),
                            ),
                            const SizedBox(height: RuviaSpacing.space3),
                            RuviaButton.primary(
                              key: const Key("placePickerTake"),
                              label: l10n.placePickerTake,
                              icon: Icons.check,
                              onPressed: place == null ? null : () => Navigator.pop(context, place),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// The height of the address in its most lines, at the user's text size.
  double _addressHeight(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge!;
    final lineHeight = MediaQuery.textScalerOf(context).scale(style.fontSize!) * style.height!;
    return lineHeight * RuviaPlacePicker.addressLines;
  }

  /// The address under the pin, or what keeps it from being found.
  Widget _buildAddress(PlacePickerState pickerState) {
    final l10n = RuviaKitLocalizations.of(context)!;
    final colors = RuviaColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final place = pickerState.place;
    final errorType = pickerState.errorType;

    if (pickerState.loadingId == "lookingUpAddress") {
      return Row(
        children: [
          const Spinner.inline(),
          const SizedBox(width: RuviaSpacing.space2),
          Flexible(
            child: Text(l10n.placePickerLookingUp, style: textTheme.bodyMedium?.copyWith(color: colors.inkMuted)),
          ),
        ],
      );
    }
    if (place != null) {
      return Semantics(
        liveRegion: true,
        child: Text(
          place.label,
          key: const Key("placePickerAddress"),
          maxLines: RuviaPlacePicker.addressLines,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodyLarge,
        ),
      );
    }
    if (errorType != null) {
      return Semantics(
        liveRegion: true,
        child: Text(errorType.getMessage(context), style: textTheme.bodyMedium?.copyWith(color: colors.errorText)),
      );
    }
    if (pickerState.needsZoom) return Text(l10n.placePickerZoomIn, style: textTheme.bodyMedium?.copyWith(color: colors.inkMuted));
    return const SizedBox.shrink();
  }
}
