import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/controller/google_search_provider.dart';
import 'package:wakepoint/design/app_colors.dart';
import 'package:wakepoint/design/app_motion.dart';
import 'package:wakepoint/design/app_tokens.dart';
import 'package:wakepoint/design/widgets/wake_components.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/models/place.dart';
import 'package:wakepoint/models/transport_mode.dart';
import 'package:wakepoint/providers/location/location_notifier.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';
import 'package:wakepoint/utils/radius_calculator.dart';
import 'package:wakepoint/utils/utils.dart';
import 'package:wakepoint/widgets/auto_complete_textfield.dart';
import 'package:wakepoint/widgets/map_widget.dart';

const String _logTag = 'AddLocationScreen';
void logHere(String message) => log(message, tag: _logTag);

/// Map-first destination picker used for both creating and editing a stop.
class AddLocationScreen extends ConsumerStatefulWidget {
  const AddLocationScreen({
    super.key,
    required this.initialPosition,
    this.locationError,
    this.locationToEdit,
  });

  /// The user's current position, used as the map starting point and for the
  /// GPS accuracy overlay. May be null when editing without a GPS fix.
  final Position? initialPosition;

  /// Why the last location fix failed, surfaced inside the picker instead of
  /// blocking entry: search does not need GPS.
  final String? locationError;
  final LocationModel? locationToEdit;

  @override
  ConsumerState<AddLocationScreen> createState() => _AddLocationScreenState();
}

class _AddLocationScreenState extends ConsumerState<AddLocationScreen> {
  final _searchController = TextEditingController();
  final _nameController = TextEditingController();
  final _nameFocus = FocusNode();
  Geocoding? _geocoding;

  LatLng? _selectedLatLng;
  String _address = '';
  bool _isResolvingAddress = false;
  int _geocodeRequestId = 0;

  double _radius = 150;
  bool _radiusManuallyEdited = false;
  TransportMode _transportMode = TransportMode.bus;
  bool _nameManuallyEdited = false;
  bool _saving = false;
  late bool _showLocationError = widget.locationError != null;

  bool get _isEditing => widget.locationToEdit != null;

  @override
  void initState() {
    super.initState();
    logHere('Opening destination picker');
    _restoreFromModel();
    logHere('Picker initialized (editing=${_isEditing ? 'yes' : 'no'})');
    unawaited(flushDiagnostics());
    _resolveAddressForSelection();
  }

  void _restoreFromModel() {
    final model = widget.locationToEdit;
    if (model != null) {
      _selectedLatLng = LatLng(model.latitude, model.longitude);
      _nameController.text = model.name;
      _transportMode = model.transportMode;
      _radius = effectiveArrivalRadius(model.radius);
      _radiusManuallyEdited =
          _radius != suggestedEffectiveRadius(model.transportMode);
      _address = '';
      return;
    }

    final initial = widget.initialPosition;
    _selectedLatLng = initial == null
        ? null
        : LatLng(initial.latitude, initial.longitude);
    _radius = suggestedEffectiveRadius(_transportMode);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _nameController.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  // GEOCODING

  String _formatCoordinates(LatLng latLng) {
    return '${latLng.latitude.toStringAsFixed(5)}, '
        '${latLng.longitude.toStringAsFixed(5)}';
  }

  Future<void> _resolveAddressForSelection() async {
    final selection = _selectedLatLng;
    if (selection == null) return;

    final requestId = ++_geocodeRequestId;
    setState(() => _isResolvingAddress = true);

    _GeocodedAddress? result;
    try {
      logHere('Reverse geocoding started');
      final geocoding = _geocoding ??= Geocoding();
      final placemarks = await geocoding.placemarkFromCoordinates(
        selection.latitude,
        selection.longitude,
      );
      if (placemarks.isNotEmpty) {
        result = _GeocodedAddress.fromPlacemark(placemarks.first);
      }
      logHere('Reverse geocoding finished (results=${placemarks.length})');
    } catch (error) {
      logHere('Reverse geocoding failed: $error');
    }

    if (!mounted || requestId != _geocodeRequestId) return;

    setState(() {
      _isResolvingAddress = false;
      if (result != null) {
        _address = result.displayAddress;
        if (!_nameManuallyEdited && !_isEditing) {
          _nameController.text = result.suggestedName;
        }
      } else {
        _address = '';
        if (!_nameManuallyEdited && !_isEditing) {
          _nameController.text = 'Dropped pin';
        }
      }
    });
  }

  // SELECTION

  void _selectPosition(LatLng latLng, {String? name, String? address}) {
    setState(() {
      _selectedLatLng = latLng;
      if (address != null) _address = address;
      if (name != null) {
        _nameController.text = name;
        _nameManuallyEdited = false;
      }
    });
    if (address == null) {
      _resolveAddressForSelection();
    } else {
      _geocodeRequestId++; // Invalidate any in-flight geocode.
      setState(() => _isResolvingAddress = false);
    }
  }

  void _onPlaceSelected(Place place) {
    final latLng = LatLng(place.latitude, place.longitude);
    _searchController.text = place.name;
    _searchController.selection = TextSelection(
      baseOffset: 0,
      extentOffset: place.name.length,
    );
    _selectPosition(latLng, name: place.name, address: place.address);
    FocusScope.of(context).unfocus();
  }

  void _onManualCoordinate(double lat, double lng) {
    final latLng = LatLng(lat, lng);
    _selectPosition(latLng);
    FocusScope.of(context).unfocus();
  }

  void _onMapTap(LatLng latLng) {
    FocusScope.of(context).unfocus();
    _selectPosition(latLng);
  }

  // RADIUS

  double _snapRadius(double value) {
    final index = ksRadiusOptions.indexWhere((option) => option >= value);
    if (index == -1) return ksRadiusOptions.last.toDouble();
    return ksRadiusOptions[index].toDouble();
  }

  void _onRadiusChanged(double value) {
    final snapped = _snapRadius(value);
    if (snapped == _radius) return;
    setState(() {
      _radius = snapped;
      _radiusManuallyEdited = true;
    });
  }

  void _resetRadiusToSuggestion() {
    setState(() {
      _radius = suggestedEffectiveRadius(_transportMode);
      _radiusManuallyEdited = false;
    });
  }

  void _selectTransportMode(TransportMode mode) {
    if (mode == _transportMode) return;
    setState(() {
      _transportMode = mode;
      if (!_radiusManuallyEdited) {
        _radius = suggestedEffectiveRadius(mode);
      }
    });
  }

  // SAVE

  Future<void> _save() async {
    final selection = _selectedLatLng;
    final name = _nameController.text.trim();
    if (selection == null || name.isEmpty || _saving) return;

    FocusScope.of(context).unfocus();
    setState(() => _saving = true);

    final notifier = ref.read(locationNotifierProvider.notifier);
    final model = widget.locationToEdit;
    final updated = LocationModel(
      name: name,
      latitude: selection.latitude,
      longitude: selection.longitude,
      isEnabled: model?.isEnabled ?? true,
      radius: _radius,
      transportMode: _transportMode,
      id: model?.id,
      createdAt: model?.createdAt,
    );

    try {
      if (model != null) {
        final ok = await notifier.editLocationByStableId(
          model.stableId,
          updated,
        );
        if (!ok) {
          logHere('Could not find destination to update: ${model.stableId}');
        }
      } else {
        await notifier.addLocation(updated);
      }
      if (!mounted) return;
      Fluttertoast.showToast(
        msg: model != null ? msgLocationUpdated : msgLocationAdded,
      );
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  // UI

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final unitSystem = ref.watch(
      settingsNotifierProvider.select((state) => state.preferredUnitSystem),
    );

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final panelMaxHeight = math.min(constraints.maxHeight * .62, 470.0);
          return Stack(
            children: [
              Positioned.fill(
                child: MapWidget(
                  initialPosition: _selectedLatLng ?? _mapFallback,
                  selectedLatLng: _selectedLatLng,
                  radius: _radius,
                  currentPosition: widget.initialPosition,
                  showRecenterControl: true,
                  onMapCreated: (_) => logHere('Map controller attached'),
                  onTap: _onMapTap,
                  mapPadding: EdgeInsets.only(
                    top: MediaQuery.paddingOf(context).top + 84,
                    bottom: panelMaxHeight * .55,
                  ),
                ),
              ),
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpace.md,
                      AppSpace.sm,
                      AppSpace.md,
                      0,
                    ),
                    child: _buildSearchRow(theme),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: _buildDestinationPanel(
                  theme,
                  unitSystem,
                  panelMaxHeight,
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  LatLng get _mapFallback {
    final target = _selectedLatLng;
    if (target != null) return target;
    final position = widget.initialPosition;
    return LatLng(position?.latitude ?? 0, position?.longitude ?? 0);
  }

  Widget _buildSearchRow(ThemeData theme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Material(
          elevation: 3,
          color: theme.colorScheme.surfaceContainerHigh,
          shape: const CircleBorder(),
          child: IconButton(
            tooltip: 'Back',
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded),
          ),
        ),
        const SizedBox(width: AppSpace.xs),
        Expanded(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              boxShadow: [
                BoxShadow(
                  color: theme.colorScheme.shadow.withValues(alpha: .10),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: AutoCompleteTextField(
              controller: _searchController,
              apiKey: googlePlacesApiKey,
              searchProvider: GoogleSearchProvider(),
              debounceTime: 420,
              autofocus:
                  _selectedLatLng == null && widget.initialPosition == null,
              latitude: _selectedLatLng?.latitude,
              longitude: _selectedLatLng?.longitude,
              textStyle: theme.textTheme.bodyLarge,
              decoration: InputDecoration(
                hintText: hintEnterPlace,
                prefixIcon: const Icon(Icons.search_rounded, size: 21),
                fillColor: theme.colorScheme.surfaceContainerHigh,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: AppSpace.md,
                  vertical: AppSpace.md,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  borderSide: BorderSide(
                    color: theme.colorScheme.primary,
                    width: 1.4,
                  ),
                ),
              ),
              onPlaceSelected: _onPlaceSelected,
              onManualLatLngDetected: _onManualCoordinate,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDestinationPanel(
    ThemeData theme,
    UnitSystem unitSystem,
    double maxHeight,
  ) {
    final colors = theme.colorScheme;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLow,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
        border: Border(top: BorderSide(color: colors.outlineVariant)),
        boxShadow: [
          BoxShadow(
            color: colors.shadow.withValues(alpha: .12),
            blurRadius: 28,
            offset: const Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(
                  AppSpace.lg,
                  AppSpace.md,
                  AppSpace.lg,
                  AppSpace.sm,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_showLocationError) ...[
                      WakeInfoBanner(
                        tone: WakeTone.warning,
                        icon: Icons.location_off_rounded,
                        dense: true,
                        message: widget.locationError!,
                        action: TextButton(
                          onPressed: () =>
                              setState(() => _showLocationError = false),
                          child: const Text('Dismiss'),
                        ),
                      ),
                      const SizedBox(height: AppSpace.sm),
                    ],
                    _buildPanelHeader(theme),
                    if (_selectedLatLng == null) ...[
                      const SizedBox(height: AppSpace.xxs),
                      Text(
                        textTapMapSearch,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                    const SizedBox(height: AppSpace.sm),
                    _buildNameField(theme),
                    const SizedBox(height: AppSpace.sm),
                    _buildAddressLine(theme),
                    const SizedBox(height: AppSpace.lg),
                    _buildTransportSelector(theme),
                    const SizedBox(height: AppSpace.lg),
                    _buildRadiusRow(theme, unitSystem),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpace.lg,
                AppSpace.xs,
                AppSpace.lg,
                AppSpace.md,
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed:
                      _nameController.text.trim().isEmpty ||
                          _selectedLatLng == null ||
                          _saving
                      ? null
                      : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.check_rounded, size: 20),
                  label: Text(_isEditing ? 'Save changes' : 'Save destination'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPanelHeader(ThemeData theme) {
    return Row(
      children: [
        Icon(
          _isEditing ? Icons.edit_location_alt_rounded : Icons.pin_drop_rounded,
          size: 18,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(width: AppSpace.xs),
        Text(
          _isEditing ? labelEditLocation : labelAddLocation,
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.primary,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.1,
          ),
        ),
        const Spacer(),
        WakeStatusPill(
          label: _transportMode.label,
          icon: _iconFor(_transportMode),
          color: theme.colorScheme.onSurfaceVariant,
          background: theme.colorScheme.surfaceContainerHighest,
          compact: true,
        ),
      ],
    );
  }

  Widget _buildNameField(ThemeData theme) {
    return TextField(
      key: const Key('destination-name-field'),
      controller: _nameController,
      focusNode: _nameFocus,
      textCapitalization: TextCapitalization.sentences,
      maxLength: 60,
      onChanged: (_) {
        _nameManuallyEdited = true;
        setState(() {});
      },
      style:
          theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600) ??
          const TextStyle(),
      decoration: InputDecoration(
        hintText: hintLocationNameExample,
        counterText: '',
        isDense: true,
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: EdgeInsets.zero,
        suffixIcon: _nameController.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear name',
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: () {
                  _nameController.clear();
                  _nameManuallyEdited = true;
                  setState(() {});
                },
              ),
      ),
    );
  }

  Widget _buildAddressLine(ThemeData theme) {
    final colors = theme.colorScheme;
    final textStyle = theme.textTheme.bodySmall?.copyWith(
      color: colors.onSurfaceVariant,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: AppSpace.xxs),
        AnimatedSwitcher(
          duration: AppMotion.of(context, AppMotionTokens.fast),
          child: _isResolvingAddress
              ? Row(
                  key: const ValueKey('resolving'),
                  children: [
                    const SizedBox(
                      width: 12,
                      height: 12,
                      child: CircularProgressIndicator(strokeWidth: 1.6),
                    ),
                    const SizedBox(width: AppSpace.xs),
                    Text('Finding address…', style: textStyle),
                  ],
                )
              : Text(
                  key: const ValueKey('address'),
                  _address.isEmpty ? 'Address unavailable' : _address,
                  style: textStyle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
        ),
        const SizedBox(height: AppSpace.xxs),
        Row(
          children: [
            Icon(
              Icons.my_location_rounded,
              size: 13,
              color: colors.onSurfaceVariant,
            ),
            const SizedBox(width: AppSpace.xxs),
            Text(
              _selectedLatLng == null
                  ? 'No position selected'
                  : _formatCoordinates(_selectedLatLng!),
              style: textStyle?.copyWith(
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
            const Spacer(),
            if (_selectedLatLng != null)
              TextButton.icon(
                onPressed: _copyCoordinates,
                icon: const Icon(Icons.copy_rounded, size: 14),
                label: const Text('Copy'),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: AppSpace.xs),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
          ],
        ),
      ],
    );
  }

  Future<void> _copyCoordinates() async {
    final selection = _selectedLatLng;
    if (selection == null) return;
    await Clipboard.setData(ClipboardData(text: _formatCoordinates(selection)));
    if (!mounted) return;
    Fluttertoast.showToast(msg: 'Coordinates copied');
  }

  Widget _buildTransportSelector(ThemeData theme) {
    final colors = theme.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const WakeFieldLabel('How are you travelling?'),
        const SizedBox(height: AppSpace.xs),
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: TransportMode.values.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpace.xs),
            itemBuilder: (context, index) {
              final mode = TransportMode.values[index];
              final selected = mode == _transportMode;
              return Semantics(
                selected: selected,
                button: true,
                label: '${mode.label} transport',
                child: GestureDetector(
                  onTap: () => _selectTransportMode(mode),
                  child: AnimatedContainer(
                    duration: AppMotion.of(context, AppMotionTokens.fast),
                    curve: AppMotionTokens.standard,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpace.md,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? colors.primaryContainer
                          : colors.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(
                        color: selected
                            ? colors.primary
                            : colors.outlineVariant,
                        width: selected ? 1.4 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          _iconFor(mode),
                          size: 18,
                          color: selected
                              ? colors.onPrimaryContainer
                              : colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: AppSpace.xs),
                        Text(
                          mode.label,
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: selected
                                ? colors.onPrimaryContainer
                                : colors.onSurfaceVariant,
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildRadiusRow(ThemeData theme, UnitSystem unitSystem) {
    final colors = theme.colorScheme;
    final suggested = suggestedEffectiveRadius(_transportMode);
    final isAtSuggestion = _radius == suggested;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const WakeFieldLabel('Arrival radius'),
            const SizedBox(width: AppSpace.xs),
            WakeStatusPill(
              label: isAtSuggestion ? 'Suggested' : 'Custom',
              color: isAtSuggestion
                  ? theme.colorScheme.primary
                  : context.wakeColors.warning,
              background: isAtSuggestion
                  ? theme.colorScheme.primaryContainer
                  : context.wakeColors.warningContainer,
              compact: true,
            ),
            const Spacer(),
            Text(
              UnitConverter.formatDistanceForDisplay(_radius, unitSystem),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
            if (!isAtSuggestion)
              IconButton(
                tooltip: 'Reset to suggested radius',
                visualDensity: VisualDensity.compact,
                onPressed: _resetRadiusToSuggestion,
                icon: const Icon(Icons.restart_alt_rounded, size: 19),
              ),
          ],
        ),
        Slider(
          value: _radius.clamp(
            kMinimumSelectableRadiusMeters.toDouble(),
            kMaximumSelectableRadiusMeters.toDouble(),
          ),
          min: kMinimumSelectableRadiusMeters.toDouble(),
          max: kMaximumSelectableRadiusMeters.toDouble(),
          onChanged: _onRadiusChanged,
          semanticFormatterCallback: (value) =>
              UnitConverter.formatDistanceForDisplay(value, unitSystem),
        ),
        Text(
          isAtSuggestion
              ? 'Suggested for ${_transportMode.label.toLowerCase()} trips. '
                    'Drag the slider to customise.'
              : 'Custom radius. The alarm triggers when you are inside this '
                    'circle.',
          style: theme.textTheme.bodySmall?.copyWith(
            color: colors.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  IconData _iconFor(TransportMode mode) {
    switch (mode) {
      case TransportMode.walking:
        return Icons.directions_walk_rounded;
      case TransportMode.bus:
        return Icons.directions_bus_rounded;
      case TransportMode.train:
        return Icons.train_rounded;
      case TransportMode.car:
        return Icons.directions_car_rounded;
      case TransportMode.bicycle:
        return Icons.directions_bike_rounded;
    }
  }
}

class _GeocodedAddress {
  const _GeocodedAddress({
    required this.displayAddress,
    required this.suggestedName,
  });

  final String displayAddress;
  final String suggestedName;

  factory _GeocodedAddress.fromPlacemark(Placemark placemark) {
    final parts = <String>[];
    void add(String? value) {
      final trimmed = value?.trim();
      if (trimmed == null || trimmed.isEmpty) return;
      if (parts.contains(trimmed)) return;
      parts.add(trimmed);
    }

    add(placemark.street);
    add(placemark.subLocality);
    add(placemark.locality);
    add(placemark.administrativeArea);
    add(placemark.postalCode);
    add(placemark.country);

    final streetName = placemark.name?.trim();
    final suggested = streetName != null && streetName.isNotEmpty
        ? streetName
        : placemark.street?.trim().isNotEmpty == true
        ? placemark.street!.trim()
        : placemark.subLocality?.trim().isNotEmpty == true
        ? placemark.subLocality!.trim()
        : placemark.locality?.trim().isNotEmpty == true
        ? placemark.locality!.trim()
        : 'Dropped pin';

    return _GeocodedAddress(
      displayAddress: parts.take(4).join(', '),
      suggestedName: suggested,
    );
  }
}
