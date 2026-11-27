import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/models/location_model.dart';
import 'package:wakepoint/models/transport_mode.dart';
import 'package:wakepoint/pages/add_location_screen.dart';
import 'package:wakepoint/pages/alarm_screen.dart';
import 'package:wakepoint/pages/settings_screen.dart';
import 'package:wakepoint/pages/trip_history_screen.dart';
import 'package:wakepoint/providers/alarm/alarm_notifier.dart';
import 'package:wakepoint/providers/app_providers.dart';
import 'package:wakepoint/providers/location/location_notifier.dart';
import 'package:wakepoint/providers/location/location_state.dart';
import 'package:wakepoint/providers/location/tracking_notifier.dart';
import 'package:wakepoint/providers/location/tracking_state.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';
import 'package:wakepoint/services/deep_link_service.dart';
import 'package:wakepoint/utils/error_handler.dart';
import 'package:wakepoint/utils/unit_converter.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  bool _isSelectionMode = false;
  bool _alarmRouteOpen = false;
  bool _isFetchingPosition = false;
  String? _locationError;
  final Set<int> _selectedItems = {};
  Position? _initialPosition;
  DeepLinkService? _deepLinks;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _maybeShowAlarm();
      _fetchInitialPosition();
      _initializeDeepLinks();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _deepLinks?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    // A snoozed alert may have come due while the app was in the background.
    ref.read(trackingNotifierProvider.notifier).checkSnoozeExpired();
    _maybeShowAlarm();
  }

  Future<void> _initializeDeepLinks() async {
    final service = ref.read(deepLinkServiceProvider);
    _deepLinks = service;
    await service.initialize(_handleDeepLink);
  }

  Future<void> _handleDeepLink(DeepLinkAction action) async {
    if (!mounted) return;
    // A cold start can deliver the link before persisted tracking has been
    // restored. Wait so `stop` is not silently ignored.
    await ref.read(trackingNotifierProvider.notifier).waitUntilReady();
    if (!mounted) return;
    switch (action.type) {
      case DeepLinkType.stop:
        if (ref.read(trackingNotifierProvider).isTracking) {
          await ref.read(trackingNotifierProvider.notifier).stopTracking();
          if (!mounted) return;
          Fluttertoast.showToast(msg: 'Trip stopped');
        }
        return;
      case DeepLinkType.start:
        final id = action.locationId;
        if (id == null) return;
        final locations = ref.read(locationNotifierProvider).locations;
        final index = locations.indexWhere(
          (location) => location.stableId == id || location.id == id,
        );
        if (index < 0) {
          if (!mounted) return;
          Fluttertoast.showToast(msg: 'That destination is no longer saved.');
          return;
        }
        final target = locations[index];
        if (!target.isEnabled) {
          Fluttertoast.showToast(
            msg: 'That destination is disabled. Enable it first.',
          );
          return;
        }
        final tracking = ref.read(trackingNotifierProvider);
        if (tracking.isTracking) {
          if (tracking.activeTripId == target.stableId) return;
          Fluttertoast.showToast(
            msg: 'A trip is already active. Stop it before starting another.',
          );
          return;
        }
        ref.read(locationNotifierProvider.notifier).setSelectedLocation(index);
        await ref.read(trackingNotifierProvider.notifier).toggleTracking();
        return;
    }
  }

  void _maybeShowAlarm() {
    if (!mounted || _alarmRouteOpen) return;
    final alarm = ref.read(alarmNotifierProvider);
    if (!alarm.isActive) return;
    _alarmRouteOpen = true;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const AlarmScreen()),
    ).whenComplete(() => _alarmRouteOpen = false);
  }

  void _navigateToLocationScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            AddLocationScreen(initialPosition: _initialPosition!),
      ),
    );
  }

  void _navigateToEditLocationScreen(LocationModel locationToEdit) {
    if (_initialPosition == null) {
      Fluttertoast.showToast(
        msg: 'Please wait, fetching current location first.',
      );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AddLocationScreen(
          initialPosition: _initialPosition!,
          locationToEdit: locationToEdit,
        ),
      ),
    ).then((_) {
      _clearSelection();
    });
  }

  void _goToSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SettingsScreen()),
    );
  }

  void _toggleSelectionMode(int index) {
    setState(() {
      if (_isSelectionMode) {
        if (_selectedItems.contains(index)) {
          _selectedItems.remove(index);
        } else {
          _selectedItems.add(index);
        }
        if (_selectedItems.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _isSelectionMode = true;
        _selectedItems.add(index);
      }
    });
  }

  void _deleteSelectedLocations(LocationState locationState) {
    final selected =
        _selectedItems
            .where(
              (index) => index >= 0 && index < locationState.locations.length,
            )
            .toList()
          ..sort();
    if (selected.isEmpty) return;
    final names = selected
        .map((index) => locationState.locations[index].name)
        .toList();
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          icon: Icon(
            Icons.delete_sweep_outlined,
            color: Theme.of(context).colorScheme.error,
            size: 32,
          ),
          title: Text(
            selected.length == 1
                ? 'Delete destination?'
                : 'Delete destinations?',
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                selected.length == 1
                    ? '“${names.first}” will be removed from your saved destinations.'
                    : '${selected.length} destinations will be removed from your saved destinations.',
              ),
              if (names.length > 1) ...[
                const SizedBox(height: 12),
                ...names
                    .take(3)
                    .map(
                      (name) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            const Icon(Icons.place_outlined, size: 16),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                if (names.length > 3)
                  Text(
                    'and ${names.length - 3} more',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
              ],
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
              },
              child: const Text('Keep'),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.error,
                foregroundColor: Theme.of(context).colorScheme.onError,
              ),
              onPressed: () async {
                Navigator.of(context).pop();
                final notifier = ref.read(locationNotifierProvider.notifier);
                for (var index in selected.reversed) {
                  await notifier.removeLocation(index);
                }
                if (!mounted) return;
                setState(() {
                  _selectedItems.clear();
                  _isSelectionMode = false;
                });
                Fluttertoast.showToast(
                  msg: selected.length == 1
                      ? 'Destination deleted'
                      : '${selected.length} destinations deleted',
                );
              },
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Delete'),
            ),
          ],
        );
      },
    );
  }

  /// Fetches the current position so a destination can be added or edited.
  ///
  /// A failure leaves the screen usable: it records a visible error instead of
  /// silently disabling the add/edit actions forever, and [announce] is only
  /// used for user-initiated retries so a normal launch stays quiet.
  Future<void> _fetchInitialPosition({bool announce = false}) async {
    if (_isFetchingPosition) return;

    if (announce) {
      Fluttertoast.showToast(
        msg: msgFetchingLocation,
        toastLength: Toast.LENGTH_SHORT,
      );
    }
    if (mounted) {
      setState(() {
        _isFetchingPosition = true;
        _locationError = null;
      });
    }

    try {
      final position = await ref
          .read(locationServiceProvider)
          .getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      if (!mounted) return;
      setState(() {
        _initialPosition = position;
        _isFetchingPosition = false;
      });
    } catch (error, stackTrace) {
      ErrorHandler.report(error, stackTrace: stackTrace, tag: 'HomeScreen');
      if (!mounted) return;
      setState(() {
        _initialPosition = null;
        _isFetchingPosition = false;
        _locationError =
            'We could not get your location. Turn on location services, '
            'then try again.';
      });
    }
  }

  void _clearSelection() {
    if (_isSelectionMode) {
      setState(() {
        _selectedItems.clear();
        _isSelectionMode = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final locationState = ref.watch(locationNotifierProvider);
    final trackingState = ref.watch(trackingNotifierProvider);
    final settings = ref.watch(settingsNotifierProvider);

    ref.listen<AlarmState>(alarmNotifierProvider, (previous, next) {
      if (next.isActive && !(previous?.isActive ?? false)) {
        _maybeShowAlarm();
      }
    });

    return GestureDetector(
      onTap: _clearSelection,
      behavior: HitTestBehavior.translucent,
      child: Scaffold(
        appBar: _buildAppBar(trackingState),
        body: _buildBody(locationState, trackingState, settings),
        floatingActionButton: _isSelectionMode
            ? null
            : _buildFloatingActionButton(),
        bottomNavigationBar: _isSelectionMode
            ? _buildSelectionBar(locationState)
            : null,
      ),
    );
  }

  AppBar _buildAppBar(TrackingState trackingState) {
    return AppBar(
      automaticallyImplyLeading: false,
      leading: _isSelectionMode
          ? IconButton(
              tooltip: 'Cancel selection',
              onPressed: _clearSelection,
              icon: const Icon(Icons.close_rounded),
            )
          : null,
      title: Text(
        _isSelectionMode ? '${_selectedItems.length} selected' : appName,
        style: const TextStyle(
          fontFamily: kDefaultFont,
          fontSize: s20,
          fontWeight: FontWeight.w600,
        ),
      ),
      actions: _isSelectionMode
          ? null
          : [
              IconButton(
                tooltip: 'Trip history',
                icon: const Icon(Icons.history),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const TripHistoryScreen(),
                  ),
                ),
              ),
              _buildTrackingAndSettingsButtons(),
            ],
    );
  }

  Widget _buildSelectionBar(LocationState locationState) {
    final theme = Theme.of(context);
    final singleSelection = _selectedItems.length == 1;
    final selectedIndex = singleSelection ? _selectedItems.first : null;
    final selectedLocation =
        selectedIndex != null && selectedIndex < locationState.locations.length
        ? locationState.locations[selectedIndex]
        : null;
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .06),
              blurRadius: 16,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Row(
          children: [
            _SelectionAction(
              icon: Icons.close_rounded,
              label: 'Cancel',
              onPressed: _clearSelection,
            ),
            if (singleSelection && selectedLocation != null) ...[
              _SelectionAction(
                icon: Icons.edit_location_alt_outlined,
                label: 'Edit',
                onPressed: () {
                  _clearSelection();
                  _navigateToEditLocationScreen(selectedLocation);
                },
              ),
              _SelectionAction(
                icon: Icons.drive_file_rename_outline,
                label: 'Rename',
                onPressed: () =>
                    _showRenameDialog(selectedLocation, locationState),
              ),
            ],
            _SelectionAction(
              icon: Icons.delete_outline_rounded,
              label: 'Delete',
              color: theme.colorScheme.error,
              onPressed: () => _deleteSelectedLocations(locationState),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrackingAndSettingsButtons() {
    return IconButton(
      tooltip: 'Settings',
      icon: const Icon(Icons.settings_outlined),
      onPressed: _goToSettings,
    );
  }

  Widget _buildBody(
    LocationState locationState,
    TrackingState trackingState,
    SettingsState settings,
  ) {
    final locations = locationState.locations;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_locationError != null) _buildLocationErrorBanner(),
        _buildOverview(locationState, trackingState),
        Padding(
          padding: const EdgeInsets.fromLTRB(s20, s24, s20, s12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      _isSelectionMode
                          ? 'Choose destinations'
                          : 'Your destinations',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  Text(
                    '${locations.length}',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ),
                ],
              ),
              if (locations.isNotEmpty && !_isSelectionMode) ...[
                const SizedBox(height: 3),
                Text(
                  'Tap to choose a trip · Long press to manage',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (_isSelectionMode)
          Padding(
            padding: const EdgeInsets.fromLTRB(s20, 0, s20, s12),
            child: Text(
              _selectedItems.length == 1
                  ? 'Select more places or use an action below.'
                  : 'Select the places you want to remove.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        Expanded(
          child: locations.isEmpty
              ? _buildNoAlarmsMessage()
              : _buildLocationList(locationState, trackingState, settings),
        ),
      ],
    );
  }

  Widget _buildOverview(
    LocationState locationState,
    TrackingState trackingState,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final active = locationState.selectedLocation;
    return Container(
      margin: const EdgeInsets.fromLTRB(s20, s12, s20, 0),
      padding: const EdgeInsets.all(s20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            scheme.primary,
            Color.lerp(scheme.primary, scheme.tertiary, .55)!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                trackingState.isTracking ? Icons.radar_rounded : Icons.route,
                color: scheme.onPrimary,
              ),
              const SizedBox(width: 10),
              Text(
                trackingState.isTracking
                    ? 'Tracking your trip'
                    : 'Ready for your next trip',
                style: TextStyle(
                  color: scheme.onPrimary.withValues(alpha: .82),
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            trackingState.isTracking
                ? (active?.name ?? 'Destination')
                : (active?.name ?? 'Choose a destination'),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: scheme.onPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            trackingState.isTracking
                ? 'WakePoint is monitoring the destination area in the background.'
                : active != null
                ? 'Selected destination · Tap Start when you are ready.'
                : 'Save a place, then select it to set your alarm.',
            style: TextStyle(
              color: scheme.onPrimary.withValues(alpha: .82),
              fontSize: 12,
            ),
          ),
          if (active != null) ...[
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor: scheme.surface,
                  foregroundColor: scheme.primary,
                  padding: const EdgeInsets.symmetric(vertical: 13),
                ),
                onPressed: trackingState.isInitializing
                    ? null
                    : () => ref
                          .read(trackingNotifierProvider.notifier)
                          .toggleTracking(),
                icon: trackingState.isInitializing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        trackingState.isTracking
                            ? Icons.stop_rounded
                            : Icons.play_arrow_rounded,
                      ),
                label: Text(
                  trackingState.isInitializing
                      ? 'Getting your location…'
                      : trackingState.isTracking
                      ? 'Stop trip'
                      : 'Start trip',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildNoAlarmsMessage() {
    // Scrollable so a short screen (or a large text scale) can never overflow
    // when a location error banner is also present.
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(s32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.location_on_outlined,
              size: 52,
              color: Theme.of(context).colorScheme.primary,
            ),
            const SizedBox(height: 14),
            Text(
              'No destinations yet',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              'Add your stop to get a wake up alert when you arrive.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: Theme.of(context).hintColor),
            ),
            const SizedBox(height: 18),
            FilledButton.icon(
              onPressed: _initialPosition != null
                  ? _navigateToLocationScreen
                  : null,
              icon: const Icon(Icons.add_location_alt),
              label: const Text('Add destination'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationList(
    LocationState locationState,
    TrackingState trackingState,
    SettingsState settings,
  ) {
    return RefreshIndicator(
      onRefresh: () => _fetchInitialPosition(),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(s16, 0, s16, 100),
        itemCount: locationState.locations.length,
        itemBuilder: (context, index) {
          final location = locationState.locations[index];
          final isSelected = _selectedItems.contains(index);
          final isActive = locationState.selectedIndex == index;

          // GestureDetector alone is not announced as actionable by screen
          // readers, so expose the row as a selectable button.
          return Semantics(
            button: true,
            selected: isActive,
            child: GestureDetector(
              onLongPress: () {
                if (trackingState.isTracking) {
                  Fluttertoast.showToast(msg: msgStopTrackingFirst);
                  return;
                }
                _toggleSelectionMode(index);
              },
              onTap: () {
                if (trackingState.isTracking) return;
                if (_isSelectionMode) {
                  _toggleSelectionMode(index);
                } else {
                  ref
                      .read(locationNotifierProvider.notifier)
                      .setSelectedLocation(index);
                }
              },
              child: Card(
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(
                    color: isActive
                        ? Theme.of(context).colorScheme.primary
                        : Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
                color: isSelected || isActive
                    ? Theme.of(
                        context,
                      ).colorScheme.primary.withValues(alpha: .07)
                    : Theme.of(context).colorScheme.surface,
                child: _buildLocationListItem(
                  location,
                  isActive,
                  trackingState,
                  settings,
                  index,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLocationListItem(
    LocationModel location,
    bool isActive,
    TrackingState trackingState,
    SettingsState settings,
    int index,
  ) {
    String distanceText = labelNotTracking;

    final currentPos = trackingState.isTracking
        ? trackingState.currentPosition
        : _initialPosition;

    if (currentPos != null) {
      double rawDistance = ref
          .read(locationServiceProvider)
          .calculateDistance(
            currentPos.latitude,
            currentPos.longitude,
            location.latitude,
            location.longitude,
          );

      double distanceToEdge = rawDistance - location.radius;
      if (distanceToEdge < 0) distanceToEdge = 0;

      distanceText =
          '\n$labelDistance ${UnitConverter.formatDistanceForDisplay(distanceToEdge, settings.preferredUnitSystem)}';
    } else {
      distanceText = '';
    }

    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(s16)),
      tileColor: isActive
          ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.1)
          : null,
      title: Text(
        location.name,
        style: TextStyle(
          fontFamily: kDefaultFont,
          fontSize: s16,
          fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      subtitle: Text(
        distanceText.trim().isEmpty
            ? 'Alert radius · ${location.radius < 100 ? 100 : location.radius.round()} m'
            : distanceText.trim(),
        style: TextStyle(
          fontFamily: kDefaultFont,
          fontSize: 13,
          color: Theme.of(context).hintColor,
        ),
      ),
      leading: CircleAvatar(
        backgroundColor: Theme.of(context).colorScheme.primaryContainer,
        foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
        child: Icon(
          isActive
              ? Icons.flag_rounded
              : _transportIcon(location.transportMode),
        ),
      ),
      trailing: _isSelectionMode
          ? Checkbox(
              value: _selectedItems.contains(index),
              onChanged: trackingState.isTracking
                  ? null
                  : (_) => _toggleSelectionMode(index),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(6),
              ),
            )
          : RadioGroup<int>(
              onChanged: (value) {
                if (!trackingState.isTracking && value != null) {
                  ref
                      .read(locationNotifierProvider.notifier)
                      .setSelectedLocation(value);
                }
              },
              groupValue: trackingState.isTracking ? null : locationStateIndex,
              child: Radio<int>(value: index),
            ),
    );
  }

  int? get locationStateIndex =>
      ref.read(locationNotifierProvider).selectedIndex;

  IconData _transportIcon(TransportMode mode) {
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

  FloatingActionButton _buildFloatingActionButton() {
    if (_initialPosition != null) {
      return FloatingActionButton(
        tooltip: 'Add destination',
        onPressed: _navigateToLocationScreen,
        child: const Icon(Icons.add_location_alt, size: s28),
      );
    }
    if (_isFetchingPosition) {
      return const FloatingActionButton(
        tooltip: 'Getting your location',
        onPressed: null,
        child: CircularProgressIndicator(),
      );
    }
    return FloatingActionButton(
      tooltip: 'Retry location',
      onPressed: () => _fetchInitialPosition(announce: true),
      child: const Icon(Icons.location_searching),
    );
  }

  Widget _buildLocationErrorBanner() {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(s20, s12, s20, 0),
      child: Card(
        elevation: 0,
        color: scheme.errorContainer,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(s16, s12, s8, s12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.location_off_outlined,
                color: scheme.onErrorContainer,
              ),
              const SizedBox(width: s12),
              Expanded(
                child: Text(
                  _locationError!,
                  style: TextStyle(color: scheme.onErrorContainer, fontSize: 13),
                ),
              ),
              const SizedBox(width: s8),
              TextButton(
                onPressed: _isFetchingPosition
                    ? null
                    : () => _fetchInitialPosition(announce: true),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showRenameDialog(
    LocationModel location,
    LocationState locationState,
  ) async {
    final TextEditingController controller = TextEditingController(
      text: location.name,
    );

    final name = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          icon: const Icon(Icons.drive_file_rename_outline),
          title: const Text('Rename destination'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 40,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Destination name',
              hintText: hintLocationNameExample,
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.place_outlined),
            ),
            onChanged: (_) => setDialogState(() {}),
            onSubmitted: (_) {
              final value = controller.text.trim();
              if (value.isNotEmpty) Navigator.pop(context, value);
            },
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: controller.text.trim().isEmpty
                  ? null
                  : () => Navigator.pop(context, controller.text.trim()),
              child: const Text('Save name'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    if (name == null || name == location.name || !mounted) return;
    await ref
        .read(locationNotifierProvider.notifier)
        .renameLocation(location, name);
    _clearSelection();
    Fluttertoast.showToast(msg: 'Destination renamed');
  }
}

class _SelectionAction extends StatelessWidget {
  const _SelectionAction({
    required this.icon,
    required this.label,
    required this.onPressed,
    this.color,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final foreground = color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    return Expanded(
      child: Semantics(
        button: true,
        label: label,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, color: foreground),
                const SizedBox(height: 3),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
