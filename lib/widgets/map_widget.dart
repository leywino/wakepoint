import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';
import 'package:wakepoint/utils/utils.dart';

const String _logTag = 'MapWidget';
void logHere(String message) => log(message, tag: _logTag);

class MapWidget extends StatefulWidget {
  const MapWidget({
    super.key,
    this.selectedLatLng,
    required this.initialPosition,
    required this.onMapCreated,
    this.isDark = false,
    this.onTap,
    this.onRadiusChanged,
    this.radius,
    this.currentPosition,
    this.showRecenterControl = false,
  });

  final LatLng? selectedLatLng;
  final LatLng initialPosition;
  final Function(GoogleMapController) onMapCreated;
  final bool isDark;
  final Function(LatLng)? onTap;
  final Function(double)? onRadiusChanged;
  final double? radius;
  final Position? currentPosition;
  final bool showRecenterControl;

  @override
  State<MapWidget> createState() => _MapWidgetState();
}

class _MapWidgetState extends State<MapWidget> {
  late GoogleMapController _mapController;
  late Debouncer _debouncer;
  double _radius = 150;
  double _currentZoom = 15;
  String? _mapStyle;
  bool _cameraMoved = false;

  @override
  void initState() {
    super.initState();
    _init();
    _loadMapStyle();
    _debouncer = Debouncer(duration: const Duration(milliseconds: 300));
  }

  void _init() {
    final configuredRadius = widget.radius ?? 150;
    _radius = configuredRadius < 100 ? 100 : configuredRadius;
    _currentZoom = _calculateZoomLevel(_radius);
  }

  @override
  void didUpdateWidget(covariant MapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextRadius = widget.radius;
    if (nextRadius != null && nextRadius != oldWidget.radius) {
      setState(() {
        _radius = nextRadius < 100 ? 100 : nextRadius;
        _currentZoom = _calculateZoomLevel(_radius);
      });
    }
  }

  Future<void> _loadMapStyle() async {
    if (widget.isDark) {
      final style = await rootBundle.loadString(kaDarkModeJson);
      if (mounted) {
        setState(() => _mapStyle = style);
      }
    }
  }

  double _calculateZoomLevel(double radius) {
    if (radius <= 50) return 18.5;
    if (radius <= 100) return 18.0;
    if (radius <= 150) return 17.5;
    if (radius <= 200) return 17.0;
    if (radius <= 250) return 16.5;
    if (radius <= 300) return 16.0;
    if (radius <= 400) return 15.5;
    if (radius <= 500) return 15.0;
    if (radius <= 750) return 14.5;
    if (radius <= 1000) return 14.0;
    if (radius <= 1500) return 13.5;
    if (radius <= 2000) return 13.0;
    if (radius <= 2500) return 12.5;
    if (radius <= 3000) return 12.4;
    if (radius <= 3500) return 12.3;
    if (radius <= 4000) return 12.2;
    if (radius <= 4500) return 12.1;
    if (radius <= 5000) return 12.0;
    return 9.0;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(child: _buildMap()),
        if (widget.selectedLatLng != null) _buildRadiusSlider(),
      ],
    );
  }

  Widget _buildMap() {
    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(
            target: widget.initialPosition,
            zoom: _currentZoom,
          ),
          myLocationEnabled: true,
          myLocationButtonEnabled: false,
          markers: _buildMarkers(),
          circles: _buildCircles(),
          onMapCreated: (controller) {
            _mapController = controller;
            widget.onMapCreated(controller);
          },
          onCameraMoveStarted: () {
            if (!_cameraMoved) setState(() => _cameraMoved = true);
          },
          onTap: (latLng) {
            widget.onTap?.call(latLng);
            if (widget.selectedLatLng != null) {
              _mapController.animateCamera(
                CameraUpdate.newLatLngZoom(latLng, _currentZoom),
              );
            }
          },
          style: _mapStyle,
        ),
        if (widget.showRecenterControl && widget.currentPosition != null)
          Positioned(
            right: s12,
            bottom: s12,
            child: SafeArea(
              child: FloatingActionButton.small(
                heroTag: 'map-recenter',
                tooltip: 'Recenter on my location',
                onPressed: _recenter,
                child: const Icon(Icons.my_location),
              ),
            ),
          ),
      ],
    );
  }

  void _recenter() {
    final position = widget.currentPosition;
    if (position == null) return;
    setState(() => _cameraMoved = false);
    _mapController.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(position.latitude, position.longitude),
        _currentZoom,
      ),
    );
  }

  Set<Marker> _buildMarkers() {
    if (widget.selectedLatLng == null) return {};
    return {
      Marker(
        markerId: const MarkerId('selected'),
        position: widget.selectedLatLng!,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
      ),
    };
  }

  Set<Circle> _buildCircles() {
    final circles = <Circle>{};
    if (widget.selectedLatLng != null) {
      circles.add(
        Circle(
          circleId: const CircleId('selected'),
          center: widget.selectedLatLng!,
          radius: _radius,
          strokeWidth: 2,
          strokeColor: Colors.red,
          fillColor: Colors.red.withValues(alpha: 0.2),
        ),
      );
    }
    final position = widget.currentPosition;
    if (position != null &&
        position.accuracy.isFinite &&
        position.accuracy > 0) {
      circles.add(
        Circle(
          circleId: const CircleId('accuracy'),
          center: LatLng(position.latitude, position.longitude),
          radius: position.accuracy,
          strokeWidth: 1,
          strokeColor: Colors.blue.withValues(alpha: .6),
          fillColor: Colors.blue.withValues(alpha: .08),
        ),
      );
    }
    return circles;
  }

  Widget _buildRadiusSlider() {
    final theme = Theme.of(context);
    return Consumer(
      builder: (context, ref, child) {
        final unitSystem = ref.watch(
          settingsNotifierProvider.select((state) => state.preferredUnitSystem),
        );
        return _buildRadiusSliderContent(theme, unitSystem);
      },
    );
  }

  Widget _buildRadiusSliderContent(ThemeData theme, UnitSystem unitSystem) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: s15, vertical: s12),
      child: Row(
        children: [
          Text(
            'Radius',
            style: TextStyle(
              fontSize: s14,
              fontWeight: FontWeight.bold,
              fontFamily: kDefaultFont,
              color: theme.colorScheme.onSurface,
            ),
          ),
          horizontalSpaceMedium,
          Expanded(
            child: Semantics(
              label: 'Alarm radius',
              value: '${_radius.round()} metres',
              child: Slider(
                padding: EdgeInsets.zero,
                value: _radius,
                min: ksRadiusOptions.first.toDouble(),
                max: ksRadiusOptions.last.toDouble(),
                // divisions: ksRadiusOptions.length - 1,
                onChanged: (newVal) {
                  final snapped = ksRadiusOptions.reduce(
                    (a, b) => (a - newVal).abs() < (b - newVal).abs() ? a : b,
                  );

                  setState(() {
                    _radius = newVal;
                  });

                  _debouncer.run(() {
                    logHere('Radius changed (debounced): $snapped');
                    setState(() {
                      _radius = snapped.toDouble();
                      _currentZoom = _calculateZoomLevel(_radius);
                      widget.onRadiusChanged?.call(_radius);
                    });

                    if (widget.selectedLatLng != null) {
                      _mapController.animateCamera(
                        CameraUpdate.newLatLngZoom(
                          widget.selectedLatLng!,
                          _currentZoom,
                        ),
                      );
                    }
                  });
                },
                label: _radius.round().toString(),
                activeColor: theme.colorScheme.primary,
                inactiveColor: theme.colorScheme.primary.withValues(alpha: 0.3),
              ),
            ),
          ),
          horizontalSpaceMedium,
          Text(UnitConverter.formatDistanceForDisplay(_radius, unitSystem)),
        ],
      ),
    );
  }
}
