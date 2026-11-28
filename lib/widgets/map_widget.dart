import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/design/app_colors.dart';
import 'package:wakepoint/design/app_tokens.dart';
import 'package:wakepoint/services/map_availability.dart';
import 'package:wakepoint/utils/utils.dart';

const String _logTag = 'MapWidget';
void logHere(String message) => log(message, tag: _logTag);

/// Map surface with a selected destination marker, arrival radius and GPS
/// accuracy overlay. The map style follows the active brightness at runtime.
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
    this.markerDraggable = true,
    this.mapPadding = EdgeInsets.zero,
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
  final bool markerDraggable;
  final EdgeInsets mapPadding;

  @override
  State<MapWidget> createState() => _MapWidgetState();
}

class _MapWidgetState extends State<MapWidget> {
  static String? _cachedDarkStyle;

  GoogleMapController? _mapController;
  double _radius = 150;
  double _zoom = 17.5;
  String? _mapStyle;
  bool? _isDark;
  LatLng? _lastCameraTarget;
  double? _lastZoomRadius;
  bool? _mapConfigured;

  @override
  void initState() {
    super.initState();
    _radius = (widget.radius ?? 150).clamp(50, 20000).toDouble();
    _zoom = _zoomForRadius(_radius);
    _mapConfigured = defaultTargetPlatform == TargetPlatform.iOS ? null : true;
    _checkMapAvailability();
    logHere('Map widget initialized');
  }

  Future<void> _checkMapAvailability() async {
    final configured = await MapAvailability.isConfigured();
    logHere('Native map configured: $configured');
    if (!mounted) return;
    setState(() => _mapConfigured = configured);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isDark =
        widget.isDark || Theme.of(context).brightness == Brightness.dark;
    if (_isDark != isDark) {
      _isDark = isDark;
      _applyStyle(isDark);
    }
  }

  Future<void> _applyStyle(bool isDark) async {
    if (!isDark) {
      if (mounted) setState(() => _mapStyle = null);
      return;
    }
    if (_cachedDarkStyle != null) {
      if (mounted) setState(() => _mapStyle = _cachedDarkStyle);
      return;
    }
    try {
      final style = await rootBundle.loadString(kaDarkModeJson);
      _cachedDarkStyle = style;
      if (mounted && _isDark == true) setState(() => _mapStyle = style);
    } catch (error) {
      logHere('Failed to load dark map style: $error');
    }
  }

  @override
  void didUpdateWidget(covariant MapWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    final radius = widget.radius;
    if (radius != null && radius != _lastZoomRadius) {
      _radius = radius.clamp(50, 20000).toDouble();
      _lastZoomRadius = radius;
      _zoom = _zoomForRadius(_radius);
      _animateTo(
        _mapController,
        widget.selectedLatLng ?? widget.initialPosition,
      );
    }

    final selection = widget.selectedLatLng;
    if (selection != null && selection != oldWidget.selectedLatLng) {
      _zoom = _zoomForRadius(_radius);
      _animateTo(_mapController, selection);
    }
  }

  Widget _buildUnavailableState() {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerHighest,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpace.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.map_outlined,
                size: 40,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(height: AppSpace.sm),
              Text('Map unavailable', style: theme.textTheme.titleMedium),
              const SizedBox(height: AppSpace.xxs),
              Text(
                'This build is missing the Google Maps iOS API key. '
                'Install a build produced by tool/build_ipa.sh.',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  double _zoomForRadius(double radius) {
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

  void _animateTo(GoogleMapController? controller, LatLng target) {
    if (controller == null) return;
    if (_lastCameraTarget != null &&
        _lastCameraTarget!.latitude == target.latitude &&
        _lastCameraTarget!.longitude == target.longitude) {
      // Same target: only the zoom can change.
      controller.animateCamera(CameraUpdate.zoomTo(_zoom));
      return;
    }
    _lastCameraTarget = target;
    controller.animateCamera(CameraUpdate.newLatLngZoom(target, _zoom));
  }

  void _recenter() {
    final position = widget.currentPosition;
    if (position == null) return;
    _lastCameraTarget = LatLng(position.latitude, position.longitude);
    _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(_lastCameraTarget!, _zoom),
    );
  }

  void _onTap(LatLng latLng) {
    widget.onTap?.call(latLng);
  }

  @override
  Widget build(BuildContext context) {
    if (_mapConfigured == false) {
      return _buildUnavailableState();
    }
    if (_mapConfigured != true) {
      return ColoredBox(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        child: const Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final wake = context.wakeColors;

    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(
            target: widget.selectedLatLng ?? widget.initialPosition,
            zoom: _zoom,
          ),
          myLocationEnabled: true,
          myLocationButtonEnabled: false,
          compassEnabled: false,
          mapToolbarEnabled: false,
          padding: widget.mapPadding,
          markers: _buildMarkers(colors),
          circles: _buildCircles(colors, wake),
          onMapCreated: (controller) {
            logHere('Platform map view created');
            _mapController = controller;
            widget.onMapCreated(controller);
          },
          onTap: _onTap,
          style: _mapStyle,
        ),
        if (widget.showRecenterControl && widget.currentPosition != null)
          Positioned(
            right: AppSpace.md,
            bottom: AppSpace.md,
            child: SafeArea(
              top: false,
              left: false,
              child: Material(
                elevation: 3,
                color: colors.surfaceContainerHigh,
                shape: const CircleBorder(),
                child: IconButton(
                  tooltip: 'Recenter on my location',
                  onPressed: _recenter,
                  icon: Icon(Icons.my_location_rounded, color: colors.primary),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Set<Marker> _buildMarkers(ColorScheme colors) {
    final selection = widget.selectedLatLng;
    if (selection == null) return {};
    return {
      Marker(
        markerId: const MarkerId('selected'),
        position: selection,
        draggable: widget.markerDraggable,
        onDragEnd: _onTap,
        icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueCyan),
        infoWindow: const InfoWindow(title: 'Destination'),
      ),
    };
  }

  Set<Circle> _buildCircles(ColorScheme colors, WakeColors wake) {
    final circles = <Circle>{};
    final selection = widget.selectedLatLng;
    if (selection != null) {
      circles.add(
        Circle(
          circleId: const CircleId('arrival'),
          center: selection,
          radius: _radius,
          strokeWidth: 2,
          strokeColor: colors.primary,
          fillColor: colors.primary.withValues(alpha: .14),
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
          strokeColor: wake.tracking.withValues(alpha: .55),
          fillColor: wake.tracking.withValues(alpha: .10),
        ),
      );
    }
    return circles;
  }
}
