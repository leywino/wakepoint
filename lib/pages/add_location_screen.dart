import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/controller/google_search_provider.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/models/transport_mode.dart';
import 'package:wakepoint/providers/location/location_notifier.dart';
import 'package:geocoding/geocoding.dart';
import 'package:wakepoint/models/place.dart';
import 'package:wakepoint/widgets/auto_complete_textfield.dart';
import 'package:wakepoint/utils/radius_calculator.dart';
import 'package:wakepoint/utils/utils.dart';
import 'package:wakepoint/widgets/map_widget.dart';

const String _logTag = 'AddLocationScreen';
void logHere(String message) => log(message, tag: _logTag);

class AddLocationScreen extends ConsumerStatefulWidget {
  const AddLocationScreen({
    super.key,
    required this.initialPosition,
    this.locationToEdit,
  });

  final Position initialPosition;
  final LocationModel? locationToEdit;

  @override
  ConsumerState<AddLocationScreen> createState() => _AddLocationScreenState();
}

class _AddLocationScreenState extends ConsumerState<AddLocationScreen> {
  final TextEditingController _searchController = TextEditingController();
  GoogleMapController? _mapController;
  late final Geocoding _geocoding = Geocoding();
  LatLng? _selectedLatLng;
  String? _selectedLocationName;
  double _radius = 150;
  DateTime? _originalCreatedAt;
  TransportMode _transportMode = TransportMode.bus;
  bool _radiusManuallyEdited = false;

  Future<void> _updateLocation(String name, LatLng latLng) async {
    setState(() {
      _selectedLocationName = name;
      _selectedLatLng = latLng;
    });

    _mapController?.animateCamera(CameraUpdate.newLatLng(latLng));
    logHere(
      'Updated location: $name at ${latLng.latitude}, ${latLng.longitude}',
    );
  }

  Future<String> _reverseGeocode(double lat, double lng) async {
    try {
      final placemarks = await _geocoding.placemarkFromCoordinates(lat, lng);

      if (placemarks.isEmpty) {
        return labelCurrentLocation;
      }

      final placemark = placemarks.first;

      final List<String?> parts = [
        placemark.locality,
        placemark.administrativeArea,
        placemark.postalCode,
        placemark.country,
      ];

      return parts
          .where((part) => part != null && part.trim().isNotEmpty)
          .map((part) => part!.trim())
          .join(', ');
    } catch (e) {
      logHere('Reverse geocoding failed: $e');
      return labelCurrentLocation;
    }
  }

  Future<void> _saveLocation(String finalName) async {
    final notifier = ref.read(locationNotifierProvider.notifier);

    final newLocation = LocationModel(
      name: finalName,
      latitude: _selectedLatLng!.latitude,
      longitude: _selectedLatLng!.longitude,
      isEnabled: widget.locationToEdit?.isEnabled ?? true,
      radius: _radius,
      transportMode: _transportMode,
      // Preserve the identity and creation time when editing so trip ids and
      // deep links stay stable. New destinations get their id from the
      // notifier.
      id: widget.locationToEdit?.id,
      createdAt: widget.locationToEdit?.createdAt,
    );

    if (widget.locationToEdit != null) {
      await notifier.editLocation(_originalCreatedAt!, newLocation);
      logHere('Location updated: $finalName');
      Fluttertoast.showToast(msg: msgLocationUpdated);
    } else {
      await notifier.addLocation(newLocation);
      logHere('Location added: $finalName');
      Fluttertoast.showToast(msg: msgLocationAdded);
    }

    if (!mounted) return;
    Navigator.pop(context);
  }

  void _init() {
    if (widget.locationToEdit != null) {
      _selectedLocationName = widget.locationToEdit!.name;
      // _searchController.text = _selectedLocationName!;
      _selectedLatLng = LatLng(
        widget.locationToEdit!.latitude,
        widget.locationToEdit!.longitude,
      );
      _radius = effectiveArrivalRadius(widget.locationToEdit!.radius);
      _transportMode = widget.locationToEdit!.transportMode;
      _originalCreatedAt = widget.locationToEdit!.createdAt;
    } else {
      _selectedLatLng = LatLng(
        widget.initialPosition.latitude,
        widget.initialPosition.longitude,
      );
      _reverseGeocode(
        _selectedLatLng!.latitude,
        _selectedLatLng!.longitude,
      ).then((name) {
        setState(() {
          _selectedLocationName = name;
          // _searchController.text = name;
        });
      });
    }
  }

  @override
  void initState() {
    _init();
    super.initState();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            widget.locationToEdit != null
                ? labelEditLocation
                : labelAddLocation,
            style: const TextStyle(fontFamily: kDefaultFont),
          ),
          centerTitle: true,
        ),
        body: Column(
          children: [
            _buildSearchField(context),
            _buildTransportSelector(context),
            Expanded(
              child: MapWidget(
                initialPosition: _selectedLatLng!,
                isDark: isDark,
                onMapCreated: (controller) => _mapController = controller,
                selectedLatLng: _selectedLatLng,
                radius: _radius,
                currentPosition: widget.initialPosition,
                showRecenterControl: true,
                onTap: (latLng) async {
                  final name = await _reverseGeocode(
                    latLng.latitude,
                    latLng.longitude,
                  );
                  await _updateLocation(name, latLng);
                },
                onRadiusChanged: (radius) {
                  setState(() {
                    _radius = radius;
                    _radiusManuallyEdited = true;
                  });
                },
              ),
            ),
            _buildSaveButton(context),
          ],
        ),
      ),
    );
  }

  Widget _buildTransportSelector(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(s16, s10, s16, s10),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: .4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'How are you travelling?',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: s8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final mode in TransportMode.values)
                  Padding(
                    padding: const EdgeInsets.only(right: s8),
                    child: ChoiceChip(
                      avatar: Icon(_iconFor(mode), size: 18),
                      label: Text(mode.label),
                      selected: _transportMode == mode,
                      onSelected: (_) => _selectTransportMode(mode),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: s6),
          Text(
            _radiusManuallyEdited
                ? 'Radius manually set to ${_radius.round()} m.'
                : 'Suggested radius for ${_transportMode.label}: '
                      '${suggestedEffectiveRadius(_transportMode).round()} m'
                      '${suggestionWasClamped(_transportMode) ? ' (platform minimum)' : ''}.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  void _selectTransportMode(TransportMode mode) {
    if (mode == _transportMode) return;
    final radius = suggestedEffectiveRadius(mode);
    setState(() {
      _transportMode = mode;
      _radius = radius;
      _radiusManuallyEdited = false;
    });
    Fluttertoast.showToast(
      msg:
          'Radius set to ${radius.round()} m for ${mode.label}. '
          'Move the slider to override.',
    );
  }

  IconData _iconFor(TransportMode mode) {
    switch (mode) {
      case TransportMode.walking:
        return Icons.directions_walk;
      case TransportMode.bus:
        return Icons.directions_bus;
      case TransportMode.train:
        return Icons.train;
      case TransportMode.car:
        return Icons.directions_car;
      case TransportMode.bicycle:
        return Icons.directions_bike;
    }
  }

  Widget _buildSearchField(BuildContext context) {
    final theme = Theme.of(context);
    final borderSide = BorderSide(width: s08, color: theme.dividerColor);

    return Container(
      decoration: BoxDecoration(border: Border(bottom: borderSide)),
      child: AutoCompleteTextField(
        controller: _searchController,
        apiKey: googlePlacesApiKey,
        searchProvider: GoogleSearchProvider(),
        debounceTime: 800,
        latitude: widget.initialPosition.latitude,
        longitude: widget.initialPosition.longitude,
        decoration: InputDecoration(
          hintText: hintEnterPlace,
          hintStyle: TextStyle(
            fontFamily: kDefaultFont,
            color: theme.hintColor,
          ),
          filled: true,
          fillColor: theme.cardColor,
          prefixIcon: const Icon(Icons.search),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: s16,
            vertical: s12,
          ),
        ),
        onPlaceSelected: (Place place) async {
          final latLng = LatLng(
            place.latitude.toDouble(),
            place.longitude.toDouble(),
          );
          final name = place.name;
          _searchController.text = name;
          await _updateLocation(name, latLng);
        },
        onManualLatLngDetected: (lat, lng) async {
          final name = await _reverseGeocode(lat, lng);
          _searchController.text = name;
          await _updateLocation(name, LatLng(lat, lng));
          // FocusScope.of(context).unfocus();
        },
      ),
    );
  }

  Future<String?> _showNameDialog() async {
    final TextEditingController nameController =
        TextEditingController(text: _selectedLocationName)
          ..selection = TextSelection(
            baseOffset: 0,
            extentOffset: _selectedLocationName!.length,
          );

    return showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(labelNameLocation),
        content: TextField(
          controller: nameController,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: labelLocationName,
            hintText: hintLocationNameExample,
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text(btnCancel),
          ),
          ElevatedButton(
            onPressed: () {
              final text = nameController.text.trim();
              if (text.isNotEmpty) {
                Navigator.pop(context, text);
              }
            },
            child: const Text(btnSave),
          ),
        ],
      ),
    );
  }

  Widget _buildSaveButton(BuildContext context) {
    final isEnabled = _selectedLatLng != null && _selectedLocationName != null;
    final theme = Theme.of(context);

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(s16, s12, s16, s12),
        child: SizedBox(
          width: double.infinity,
          child: FilledButton.icon(
            onPressed: isEnabled
                ? () async {
                    final customName = await _showNameDialog();
                    if (customName != null) {
                      await _saveLocation(customName);
                    }
                  }
                : null,
            icon: const Icon(Icons.check_rounded),
            label: Text(
              widget.locationToEdit != null
                  ? 'Save changes'
                  : 'Save destination',
              style: TextStyle(
                fontSize: s16,
                fontWeight: FontWeight.bold,
                fontFamily: kDefaultFont,
              ),
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 15),
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
              disabledBackgroundColor: theme.colorScheme.primary.withValues(
                alpha: 0.3,
              ),
              disabledForegroundColor: theme.colorScheme.onPrimary.withValues(
                alpha: 0.5,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
