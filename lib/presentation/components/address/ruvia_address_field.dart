import "package:flutter/material.dart";
import "package:flutter/semantics.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:ruvia_kit/config/ruvia_colors.dart";
import "package:ruvia_kit/config/ruvia_dimensions.dart";
import "package:ruvia_kit/l10n/ruvia_kit_localizations.dart";
import "package:ruvia_kit/logic/cubit/address/address_search_cubit.dart";
import "package:ruvia_kit/logic/models/ruvia_place.dart";
import "package:ruvia_kit/logic/services/ruvia_address_search.dart";
import "package:ruvia_kit/presentation/components/map/ruvia_map_area.dart";
import "package:ruvia_kit/presentation/components/ruvia_field_spinner.dart";
import "package:ruvia_kit/presentation/screens/address/ruvia_place_picker.dart";

/// A field for a place: the user types an address and chooses one of the places the
/// [search] suggests under the field, or points at the place on a map, which the
/// button at the field's end opens. Labelled like `RuviaField`: label above, helper or
/// error below.
///
/// Only a suggestion or a place from the map is a place. Text typed after one was
/// chosen takes the choice back, until the next one is chosen. Enter takes the first
/// suggestion. Text left without a choice is looked up again once the field takes the
/// focus back.
class RuviaAddressField extends StatefulWidget {
  /// The longest text the address search takes.
  static const int textMaxLength = 200;

  final String label;
  final RuviaAddressSearch search;

  /// The title of the map that picks the place, such as "Abholort auf der Karte".
  /// Without one the field has no map button, as where a map shows already.
  final String? mapTitle;

  /// The place the field shows; null shows it empty. A new place from the app, such as
  /// after pick-up and drop-off were swapped, replaces the text.
  final RuviaPlace? place;

  /// Where the map starts while the field has no place, such as the trip's other end.
  final RuviaPlace? mapStart;

  /// The areas the map draws, such as where the app's services run.
  final List<RuviaMapArea> mapAreas;
  final String? helperText;
  final String? errorText;
  final bool enabled;

  /// Called with the place chosen, and with null once its text is changed.
  final Function(RuviaPlace?) onChanged;

  const RuviaAddressField({
    super.key,
    required this.label,
    required this.search,
    required this.onChanged,
    this.mapTitle,
    this.place,
    this.mapStart,
    this.mapAreas = const [],
    this.helperText,
    this.errorText,
    this.enabled = true,
  });

  @override
  State<RuviaAddressField> createState() => _RuviaAddressFieldState();
}

class _RuviaAddressFieldState extends State<RuviaAddressField> {
  late final TextEditingController _controller;
  late final AddressSearchCubit _searchCubit;

  /// The place chosen, while the text is still its label.
  RuviaPlace? _chosen;

  @override
  void initState() {
    super.initState();
    _chosen = widget.place;
    _controller = TextEditingController(text: widget.place?.label ?? "");
    _searchCubit = AddressSearchCubit(search: widget.search);
  }

  @override
  void didUpdateWidget(RuviaAddressField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final place = widget.place;
    if (place == oldWidget.place || place == _chosen) return;
    _chosen = place;
    _controller.text = place?.label ?? "";
    _searchCubit.clear();
  }

  @override
  void dispose() {
    _searchCubit.close();
    _controller.dispose();
    super.dispose();
  }

  void _search(String text) {
    if (_chosen != null) {
      _chosen = null;
      widget.onChanged(null);
    }
    _searchCubit.searchFor(text);
  }

  /// Text that was left without a choice gets its suggestions back with the focus.
  void _searchAgain() {
    if (_chosen == null) _searchCubit.searchFor(_controller.text);
  }

  void _choose(RuviaPlace place) {
    _chosen = place;
    _controller.value = TextEditingValue(
      text: place.label,
      selection: TextSelection.collapsed(offset: place.label.length),
    );
    _searchCubit.clear();
    widget.onChanged(place);
  }

  void _chooseFirst() {
    final suggestions = _searchCubit.state.suggestions;
    if (suggestions != null && suggestions.isNotEmpty) _choose(suggestions.first);
  }

  Future<void> _pickOnMap(String title) async {
    _searchCubit.clear();
    final place = await RuviaPlacePicker.show(context, search: widget.search, title: title, start: _chosen ?? widget.mapStart, areas: widget.mapAreas);
    if (!mounted || place == null) return;
    _choose(place);
  }

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);
    final textTheme = Theme.of(context).textTheme;
    final error = widget.errorText;
    final subtext = error ?? widget.helperText;
    final mapTitle = widget.mapTitle;

    // The suggestions close once the focus leaves the field and its list, and come
    // back with it.
    return Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (hasFocus) => hasFocus ? _searchAgain() : _searchCubit.clear(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Text(widget.label, style: textTheme.bodySmall?.copyWith(color: colors.inkMuted)),
          ),
          const SizedBox(height: RuviaSpacing.space1),
          // Built again only as the search starts or stops, for the spinner at its end.
          BlocBuilder<AddressSearchCubit, AddressSearchState>(
            bloc: _searchCubit,
            buildWhen: (previous, current) => _searching(previous) != _searching(current),
            builder: (context, searchState) => Semantics(
              label: widget.label,
              validationResult: error == null ? SemanticsValidationResult.none : SemanticsValidationResult.invalid,
              child: TextField(
                controller: _controller,
                enabled: widget.enabled,
                style: textTheme.bodyLarge,
                keyboardType: TextInputType.streetAddress,
                autocorrect: false,
                inputFormatters: [LengthLimitingTextInputFormatter(RuviaAddressField.textMaxLength)],
                onChanged: _search,
                // Enter stays in the field: it takes a suggestion, it does not leave.
                onEditingComplete: _chooseFirst,
                decoration: InputDecoration(
                  // An empty error widget turns the border red and takes no room.
                  error: error == null ? null : const SizedBox.shrink(),
                  constraints: const BoxConstraints(minHeight: RuviaSize.control),
                  suffixIcon: _buildEnd(searchState, mapTitle),
                ),
              ),
            ),
          ),
          BlocBuilder<AddressSearchCubit, AddressSearchState>(bloc: _searchCubit, builder: (context, searchState) => _buildSearch(searchState)),
          if (subtext != null) ...[
            const SizedBox(height: RuviaSpacing.space1),
            Semantics(
              liveRegion: true,
              child: Text(subtext, style: textTheme.bodySmall?.copyWith(color: error == null ? colors.inkMuted : colors.errorText)),
            ),
          ],
        ],
      ),
    );
  }

  static bool _searching(AddressSearchState searchState) => searchState.loadingId == "searchingAddresses";

  /// The end of the box: a spinner while the search runs, also over the places it found
  /// before, then the button for the map.
  Widget? _buildEnd(AddressSearchState searchState, String? mapTitle) {
    final searching = _searching(searchState);
    if (!searching && mapTitle == null) return null;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (searching) ...[
          if (mapTitle == null) const SizedBox(width: RuviaSpacing.space3),
          const RuviaFieldSpinner(),
          const SizedBox(width: RuviaSpacing.space3),
        ],
        if (mapTitle != null)
          IconButton(
            icon: const Icon(Icons.map_outlined),
            color: RuviaColors.of(context).inkMuted,
            tooltip: RuviaKitLocalizations.of(context)!.addressFieldPickOnMap,
            onPressed: widget.enabled ? () => _pickOnMap(mapTitle) : null,
          ),
      ],
    );
  }

  /// Under the field while it is searched: the places found, or why there are none.
  Widget _buildSearch(AddressSearchState searchState) {
    final l10n = RuviaKitLocalizations.of(context)!;
    final suggestions = searchState.suggestions;
    final errorType = searchState.errorType;
    final searching = _searching(searchState);

    if (errorType != null) return _buildNote(errorType.getMessage(context), failed: true);
    if (suggestions != null && suggestions.isNotEmpty) return _buildSuggestions(suggestions);
    if (searching) return _buildNote(l10n.addressFieldSearching);

    return suggestions == null ? const SizedBox.shrink() : _buildNote(l10n.addressFieldNoMatch);
  }

  Widget _buildNote(String text, {bool failed = false}) {
    final colors = RuviaColors.of(context);

    return Padding(
      padding: const EdgeInsets.only(top: RuviaSpacing.space1),
      child: Semantics(
        liveRegion: true,
        child: Text(text, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: failed ? colors.errorText : colors.inkMuted)),
      ),
    );
  }

  Widget _buildSuggestions(List<RuviaPlace> suggestions) {
    final l10n = RuviaKitLocalizations.of(context)!;
    final colors = RuviaColors.of(context);

    // Part of the text field for taps: one on a suggestion does not take the focus
    // from the field, which would close the list before the tap counts.
    return TextFieldTapRegion(
      child: Semantics(
        container: true,
        label: l10n.addressFieldSuggestions,
        child: Container(
          key: const Key("addressSuggestions"),
          margin: const EdgeInsets.only(top: RuviaSpacing.space1),
          padding: const EdgeInsets.all(RuviaSpacing.space1),
          decoration: BoxDecoration(
            color: colors.surface,
            border: Border.all(color: colors.line),
            borderRadius: BorderRadius.circular(RuviaRadius.md),
            boxShadow: colors.shadowCard,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (index, suggestion) in suggestions.indexed)
                _Suggestion(
                  key: Key("addressSuggestion-$index"),
                  place: suggestion,
                  // The one Enter takes.
                  first: index == 0,
                  onChosen: () => _choose(suggestion),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Suggestion extends StatelessWidget {
  final RuviaPlace place;
  final bool first;
  final Function() onChosen;

  const _Suggestion({super.key, required this.place, required this.first, required this.onChosen});

  @override
  Widget build(BuildContext context) {
    final colors = RuviaColors.of(context);

    return Semantics(
      button: true,
      child: Material(
        color: first ? colors.track : Colors.transparent,
        borderRadius: BorderRadius.circular(RuviaRadius.sm),
        child: InkWell(
          borderRadius: BorderRadius.circular(RuviaRadius.sm),
          onTap: onChosen,
          child: Container(
            constraints: const BoxConstraints(minHeight: RuviaSize.controlSmall),
            padding: const EdgeInsets.symmetric(horizontal: RuviaSpacing.space3, vertical: RuviaSpacing.space1),
            child: Row(
              children: [
                Icon(Icons.place_outlined, size: RuviaSize.iconSmall, color: colors.inkMuted),
                const SizedBox(width: RuviaSpacing.space2),
                Expanded(child: Text(place.label, style: Theme.of(context).textTheme.bodyMedium)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
