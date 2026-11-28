import 'dart:async';

import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:open_location_code/open_location_code.dart';
import 'package:wakepoint/controller/place_search_provider.dart';
import 'package:wakepoint/design/app_tokens.dart';
import 'package:wakepoint/models/place.dart';
import 'package:wakepoint/utils/utils.dart';

const String _logTag = 'AutoCompleteTextField';
void logHere(String message) => log(message, tag: _logTag);

/// Search field with debounced place suggestions rendered in an overlay.
///
/// Supports free-text place searches, raw `latitude,longitude` coordinates and
/// Plus Codes. Requests are cancelled as soon as they become stale, and the
/// overlay exposes explicit loading, empty and error states.
class AutoCompleteTextField extends StatefulWidget {
  final TextEditingController controller;
  final String apiKey;
  final InputDecoration decoration;
  final TextStyle? textStyle;
  final PlacesSearchProvider searchProvider;

  /// Called when a place suggestion is selected.
  final void Function(Place place)? onPlaceSelected;

  /// Called when the user enters raw coordinates or a Plus Code.
  final void Function(double lat, double lng)? onManualLatLngDetected;

  final double? latitude;
  final double? longitude;
  final bool isCrossBtnShown;
  final int debounceTime;
  final String? hintText;

  const AutoCompleteTextField({
    super.key,
    required this.controller,
    required this.apiKey,
    required this.searchProvider,
    this.decoration = const InputDecoration(),
    this.textStyle,
    this.onPlaceSelected,
    this.onManualLatLngDetected,
    this.latitude,
    this.longitude,
    this.debounceTime = 450,
    this.isCrossBtnShown = true,
    this.hintText,
  });

  @override
  State<AutoCompleteTextField> createState() => _AutoCompleteTextFieldState();
}

class _AutoCompleteTextFieldState extends State<AutoCompleteTextField> {
  final _layerLink = LayerLink();
  final _portal = OverlayPortalController();
  final _focusNode = FocusNode();

  Timer? _debounce;
  CancelToken? _cancelToken;
  int _requestId = 0;

  String _query = '';
  List<Place> _places = const [];
  bool _isLoading = false;
  String? _error;
  double _fieldWidth = 320;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_onFocusChanged);
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant AutoCompleteTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onControllerChanged);
      widget.controller.addListener(_onControllerChanged);
    }
  }

  void _onControllerChanged() {
    // Keep the clear button in sync with programmatic text changes.
    if (mounted) setState(() {});
  }

  void _onFocusChanged() {
    if (_focusNode.hasFocus) {
      if (_query.isNotEmpty && _places.isNotEmpty) _portal.show();
      return;
    }
    // Let a tap on a result win before hiding the overlay.
    Future<void>.delayed(const Duration(milliseconds: 250), () {
      if (mounted && !_focusNode.hasFocus) _hideOverlay();
    });
  }

  // INPUT HANDLERS

  bool _handleLatLngInput(String query) {
    final cleaned = query.replaceAll(RegExp(r'[()\s]'), '');
    final parts = cleaned.split(',');
    if (parts.length != 2) return false;

    final lat = double.tryParse(parts[0]);
    final lng = double.tryParse(parts[1]);
    if (lat == null || lng == null) return false;
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return false;

    logHere('Manual coordinates detected');
    widget.onManualLatLngDetected?.call(lat, lng);
    _hideOverlay();
    return true;
  }

  bool _handlePlusCodeInput(String query) {
    if (!query.contains('+')) return false;
    try {
      final plusCode = PlusCode.unverified(query.trim());
      if (!plusCode.isValid) return false;
      final area = plusCode.decode();
      final lat = area.center.latitude;
      final lng = area.center.longitude;
      logHere('Plus code decoded');
      widget.onManualLatLngDetected?.call(lat, lng);
      _hideOverlay();
      return true;
    } catch (_) {
      return false;
    }
  }

  // SEARCH

  void _onChanged(String value) {
    final query = value.trim();
    _query = query;
    _debounce?.cancel();
    _cancelToken?.cancel();

    if (query.isEmpty) {
      _requestId++;
      _hideOverlay();
      return;
    }

    if (_handleLatLngInput(query) || _handlePlusCodeInput(query)) return;

    _debounce = Timer(
      Duration(milliseconds: widget.debounceTime),
      () => _search(query),
    );
    // Reset the results so the overlay does not show stale suggestions.
    _places = const [];
    _error = null;
    _isLoading = true;
    _showOverlay();
  }

  void _submit(String value) {
    _debounce?.cancel();
    final query = value.trim();
    if (query.isEmpty) return;
    if (_handleLatLngInput(query) || _handlePlusCodeInput(query)) return;
    _search(query);
  }

  Future<void> _search(String query) async {
    final token = CancelToken();
    final requestId = ++_requestId;
    _cancelToken = token;

    logHere('Search requested (query length ${query.length})');
    setState(() {
      _isLoading = true;
      _error = null;
      _places = const [];
    });
    _showOverlay();

    try {
      final places = await widget.searchProvider.search(
        apiKey: widget.apiKey,
        query: query,
        lat: widget.latitude,
        lng: widget.longitude,
        cancelToken: token,
      );
      if (!mounted || requestId != _requestId) return;
      logHere('Search finished (results=${places.length})');
      setState(() {
        _isLoading = false;
        _places = places;
      });
    } catch (error) {
      if (!mounted ||
          requestId != _requestId ||
          (error is DioException && CancelToken.isCancel(error))) {
        return;
      }
      logHere('Place search failed: $error');
      setState(() {
        _isLoading = false;
        _error = 'Search is unavailable right now.';
      });
    }
  }

  // OVERLAY

  void _showOverlay() {
    if (!_portal.isShowing) _portal.show();
  }

  void _hideOverlay() {
    if (_portal.isShowing) _portal.hide();
    if (mounted) {
      setState(() {
        _isLoading = false;
        _places = const [];
        _error = null;
      });
    }
  }

  void _selectPlace(Place place) {
    widget.controller.text = place.name;
    widget.onPlaceSelected?.call(place);
    _hideOverlay();
    _focusNode.unfocus();
  }

  void clearData() {
    _debounce?.cancel();
    _cancelToken?.cancel();
    _requestId++;
    widget.controller.clear();
    _query = '';
    _hideOverlay();
    if (mounted) setState(() {});
  }

  // LIFECYCLE

  @override
  void dispose() {
    _debounce?.cancel();
    _cancelToken?.cancel();
    _focusNode.removeListener(_onFocusChanged);
    _focusNode.dispose();
    widget.controller.removeListener(_onControllerChanged);
    if (_portal.isShowing) _portal.hide();
    super.dispose();
  }

  // UI

  @override
  Widget build(BuildContext context) {
    final hasText = widget.controller.text.isNotEmpty;

    return LayoutBuilder(
      builder: (context, constraints) {
        _fieldWidth = constraints.maxWidth;
        return OverlayPortal(
          controller: _portal,
          overlayChildBuilder: _buildOverlay,
          child: CompositedTransformTarget(
            link: _layerLink,
            child: TextField(
              controller: widget.controller,
              focusNode: _focusNode,
              decoration: widget.decoration.copyWith(
                hintText: widget.decoration.hintText ?? widget.hintText,
                suffixIcon: widget.isCrossBtnShown && hasText
                    ? IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close_rounded, size: 20),
                        onPressed: clearData,
                      )
                    : null,
              ),
              style: widget.textStyle,
              textInputAction: TextInputAction.search,
              onChanged: _onChanged,
              onSubmitted: _submit,
            ),
          ),
        );
      },
    );
  }

  Widget _buildOverlay(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return CompositedTransformFollower(
      link: _layerLink,
      targetAnchor: Alignment.bottomLeft,
      followerAnchor: Alignment.topLeft,
      offset: const Offset(0, 6),
      showWhenUnlinked: false,
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: _fieldWidth,
          child: Material(
            elevation: 10,
            shadowColor: colors.shadow.withValues(alpha: .18),
            color: colors.surfaceContainerHigh,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              side: BorderSide(color: colors.outlineVariant),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxHeight: AppLayout.searchOverlayMaxHeight,
              ),
              child: _buildOverlayContent(theme),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOverlayContent(ThemeData theme) {
    if (_isLoading) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.md,
          AppSpace.md,
          AppSpace.md,
          AppSpace.sm,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                minHeight: 3,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
              ),
            ),
            const SizedBox(height: AppSpace.sm),
            Text(
              'Searching places…',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Row(
          children: [
            Icon(
              Icons.cloud_off_rounded,
              size: 20,
              color: theme.colorScheme.error,
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(child: Text(_error!, style: theme.textTheme.bodySmall)),
            TextButton(
              onPressed: () => _search(_query),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_places.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(AppSpace.md),
        child: Row(
          children: [
            Icon(
              Icons.search_off_rounded,
              size: 20,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'No matches',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Try a street, city, coordinates or Plus Code.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      itemCount: _places.length,
      separatorBuilder: (_, _) => Divider(
        height: 1,
        indent: AppSpace.md,
        endIndent: AppSpace.md,
        color: theme.colorScheme.outlineVariant.withValues(alpha: .6),
      ),
      itemBuilder: (context, index) {
        final place = _places[index];
        final rating = place.rating;
        return InkWell(
          onTap: () => _selectPlace(place),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.sm,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(
                    Icons.place_rounded,
                    size: 19,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: AppSpace.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        place.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (place.address.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          place.address,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (rating != null) ...[
                  const SizedBox(width: AppSpace.xs),
                  Icon(
                    Icons.star_rounded,
                    size: 15,
                    color: theme.colorScheme.tertiary,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    rating.toStringAsFixed(1),
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
