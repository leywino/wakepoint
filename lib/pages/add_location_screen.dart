import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/controller/google_search_provider.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/providers/location/location_notifier.dart';
import 'package:geocoding/geocoding.dart';
import 'package:wakepoint/models/place.dart';
import 'package:wakepoint/widgets/auto_complete_textfield.dart';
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
      // Preserve the original creation time when editing so the trip id
      // stays stable. New destinations get their id from the notifier.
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
      _radius = widget.locationToEdit!.radius;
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
            Expanded(
              child: MapWidget(
                initialPosition: _selectedLatLng!,
                isDark: isDark,
                onMapCreated: (controller) => _mapController = controller,
                selectedLatLng: _selectedLatLng,
                radius: _radius,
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
