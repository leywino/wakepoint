import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geolocator/geolocator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/design/app_colors.dart';
import 'package:wakepoint/design/app_motion.dart';
import 'package:wakepoint/design/app_tokens.dart';
import 'package:wakepoint/design/widgets/wake_components.dart';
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
import 'package:wakepoint/providers/permissions/permission_repository.dart';
import 'package:wakepoint/providers/settings/settings_notifier.dart';
import 'package:wakepoint/providers/settings/settings_state.dart';
import 'package:wakepoint/services/deep_link_service.dart';
import 'package:wakepoint/utils/error_handler.dart';
import 'package:wakepoint/utils/radius_calculator.dart';
import 'package:wakepoint/utils/unit_converter.dart';

/// Application home: the active trip overview plus saved destinations.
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
  final Set<String> _selectedIds = {};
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

  // DEEP LINKS & ALARM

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

  // NAVIGATION

  Future<void> _openAddLocation() async {
    // Never gate the picker on a GPS fix: search, coordinates and Plus Codes
    // all work without one. The map falls back to the last known position or
    // a world view, and the picker autofocuses search.
    final position =
        _initialPosition ??
        ref.read(trackingNotifierProvider).lastKnownPosition;
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => AddLocationScreen(
          initialPosition: position,
          locationError: _locationError,
        ),
      ),
    );
  }

  Future<void> _openEditLocation(LocationModel location) async {
    await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => AddLocationScreen(
          initialPosition: _initialPosition,
          locationToEdit: location,
        ),
      ),
    );
    if (mounted) _clearSelection();
  }

  void _goToSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const SettingsScreen()),
    );
  }

  void _goToHistory() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const TripHistoryScreen()),
    );
  }

  // SELECTION MODE

  void _toggleSelectionMode(LocationModel location) {
    setState(() {
      if (_isSelectionMode) {
        if (!_selectedIds.remove(location.stableId)) {
          _selectedIds.add(location.stableId);
        }
        if (_selectedIds.isEmpty) _isSelectionMode = false;
      } else {
        _isSelectionMode = true;
        _selectedIds.add(location.stableId);
      }
    });
  }

  void _clearSelection() {
    if (!_isSelectionMode) return;
    setState(() {
      _selectedIds.clear();
      _isSelectionMode = false;
    });
  }

  Future<void> _deleteSelectedLocations(LocationState locationState) async {
    final selected = locationState.locations
        .where((location) => _selectedIds.contains(location.stableId))
        .toList();
    if (selected.isEmpty) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(
          Icons.delete_sweep_outlined,
          color: Theme.of(context).colorScheme.error,
          size: 32,
        ),
        title: Text(
          selected.length == 1 ? 'Delete destination?' : 'Delete destinations?',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              selected.length == 1
                  ? '“${selected.first.name}” will be removed from your saved destinations.'
                  : '${selected.length} destinations will be removed from your saved destinations.',
            ),
            if (selected.length > 1) ...[
              const SizedBox(height: AppSpace.sm),
              ...selected
                  .take(3)
                  .map(
                    (location) => Padding(
                      padding: const EdgeInsets.only(bottom: AppSpace.xxs),
                      child: Row(
                        children: [
                          const Icon(Icons.place_outlined, size: 16),
                          const SizedBox(width: AppSpace.xs),
                          Expanded(
                            child: Text(
                              location.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              if (selected.length > 3)
                Text(
                  'and ${selected.length - 3} more',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text(btnKeep),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text(btnDelete),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final notifier = ref.read(locationNotifierProvider.notifier);
    for (final location in selected) {
      await notifier.removeByStableId(location.stableId);
    }
    if (!mounted) return;
    setState(() {
      _selectedIds.clear();
      _isSelectionMode = false;
    });
    Fluttertoast.showToast(
      msg: selected.length == 1
          ? 'Destination deleted'
          : '${selected.length} destinations deleted',
    );
  }

  Future<void> _showRenameDialog(LocationModel location) async {
    final controller = TextEditingController(text: location.name)
      ..selection = TextSelection(
        baseOffset: 0,
        extentOffset: location.name.length,
      );
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(titleRenameDestination),
        content: TextField(
          controller: controller,
          autofocus: true,
          maxLength: 40,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Destination name'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text(btnCancel),
          ),
          FilledButton(
            onPressed: () {
              final text = controller.text.trim();
              if (text.isNotEmpty) Navigator.of(context).pop(text);
            },
            child: const Text(btnSaveName),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || !mounted) return;
    await ref
        .read(locationNotifierProvider.notifier)
        .renameLocation(location, name);
  }

  // LOCATION

  /// Fetches the current position so a destination can be added or edited.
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
          .getCurrentPosition(desiredAccuracy: LocationAccuracy.high)
          .timeout(kLocationFixTimeout);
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

  // TRIP CONTROL

  Future<void> _onPrimaryTripAction(LocationModel? target) async {
    final tracking = ref.read(trackingNotifierProvider);
    final notifier = ref.read(trackingNotifierProvider.notifier);
    if (tracking.isTracking) {
      await notifier.stopTracking();
      return;
    }
    if (tracking.isInitializing) return;
    if (target == null || !target.isEnabled) {
      Fluttertoast.showToast(msg: 'Choose an enabled destination first.');
      return;
    }
    final locations = ref.read(locationNotifierProvider).locations;
    final index = locations.indexWhere(
      (location) => location.stableId == target.stableId,
    );
    if (index >= 0) {
      ref.read(locationNotifierProvider.notifier).setSelectedLocation(index);
    }
    await notifier.toggleTracking();
  }

  LocationModel? _resolveTripTarget(
    LocationState locationState,
    TrackingState trackingState,
  ) {
    if (trackingState.activeTripId != null) {
      for (final location in locationState.locations) {
        if (location.stableId == trackingState.activeTripId) return location;
      }
    }
    final index = locationState.selectedIndex;
    if (index != null && index >= 0 && index < locationState.locations.length) {
      return locationState.locations[index];
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final locationState = ref.watch(locationNotifierProvider);
    final trackingState = ref.watch(trackingNotifierProvider);
    final alarmState = ref.watch(alarmNotifierProvider);
    final unitSystem = ref.watch(
      settingsNotifierProvider.select((state) => state.preferredUnitSystem),
    );

    ref.listen<AlarmState>(alarmNotifierProvider, (previous, next) {
      if (next.isActive && !(previous?.isActive ?? false)) {
        _maybeShowAlarm();
      }
    });

    ref.listen<LocationState>(locationNotifierProvider, (previous, next) {
      if (!_isSelectionMode) return;
      final live = next.locations.map((location) => location.stableId).toSet();
      if (_selectedIds.every(live.contains)) return;
      setState(() {
        _selectedIds.removeWhere((id) => !live.contains(id));
        if (_selectedIds.isEmpty) _isSelectionMode = false;
      });
    });

    final target = _resolveTripTarget(locationState, trackingState);

    return Scaffold(
      appBar: _buildAppBar(),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: _clearSelection,
        child: RefreshIndicator(
          onRefresh: () => _fetchInitialPosition(),
          child: _buildBody(
            locationState,
            trackingState,
            alarmState,
            target,
            unitSystem,
          ),
        ),
      ),
      floatingActionButton: _isSelectionMode ? null : _buildFab(),
      bottomNavigationBar: _isSelectionMode
          ? _buildSelectionBar(locationState)
          : null,
    );
  }

  // APP BAR

  AppBar _buildAppBar() {
    return AppBar(
      automaticallyImplyLeading: false,
      leading: _isSelectionMode
          ? IconButton(
              tooltip: 'Cancel selection',
              onPressed: _clearSelection,
              icon: const Icon(Icons.close_rounded),
            )
          : null,
      title: AnimatedSwitcher(
        duration: AppMotion.of(context, AppMotionTokens.fast),
        child: Text(
          _isSelectionMode ? '${_selectedIds.length} selected' : appName,
          key: ValueKey(_isSelectionMode),
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.w600),
        ),
      ),
      actions: _isSelectionMode
          ? null
          : [
              IconButton(
                tooltip: 'Trip history',
                icon: const Icon(Icons.history_rounded),
                onPressed: _goToHistory,
              ),
              IconButton(
                tooltip: 'Settings',
                icon: const Icon(Icons.settings_outlined),
                onPressed: _goToSettings,
              ),
              const SizedBox(width: AppSpace.xxs),
            ],
    );
  }

  // BODY

  Widget _buildBody(
    LocationState locationState,
    TrackingState trackingState,
    AlarmState alarmState,
    LocationModel? target,
    UnitSystem unitSystem,
  ) {
    final locations = locationState.locations;
    final reference = trackingState.currentPosition ?? _initialPosition;

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(
        AppSpace.screen,
        AppSpace.sm,
        AppSpace.screen,
        AppSpace.xxxl,
      ),
      itemCount: locations.isEmpty ? 3 : locations.length + 2,
      itemBuilder: (context, index) {
        if (index == 0) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_locationError != null) ...[
                WakeInfoBanner(
                  tone: WakeTone.warning,
                  icon: Icons.location_off_rounded,
                  title: 'Location unavailable',
                  message: _locationError!,
                  action: TextButton(
                    onPressed: () => _fetchInitialPosition(announce: true),
                    child: const Text('Retry'),
                  ),
                ),
                AppSpace.hMd,
              ],
              if (trackingState.errorMessage != null) ...[
                WakeInfoBanner(
                  tone: WakeTone.error,
                  title: 'Tracking stopped',
                  message: trackingState.errorMessage!,
                  dense: true,
                  action:
                      trackingState.errorKind ==
                          TrackingErrorKind.notificationPermission
                      ? TextButton(
                          onPressed: () async {
                            await ref
                                .read(permissionsRepositoryProvider)
                                .openAppSettingsPage();
                          },
                          child: const Text(btnOpenSettingsLink),
                        )
                      : TextButton(
                          onPressed: () => _onPrimaryTripAction(target),
                          child: const Text(btnTryAgain),
                        ),
                ),
                AppSpace.hSm,
              ],
              _buildOverview(
                locationState,
                trackingState,
                alarmState,
                target,
                reference,
                unitSystem,
              ),
              AppSpace.hXl,
              WakeSectionHeader(
                eyebrow: eyebrowDestinations,
                title: _isSelectionMode
                    ? titleChooseDestinations
                    : titleYourDestinations,
                subtitle: locations.isEmpty
                    ? null
                    : _isSelectionMode
                    ? subtitleSelectMorePlaces
                    : subtitleTapToChooseTrip,
                trailing: WakeStatusPill(
                  label: '${locations.length}',
                  color: Theme.of(context).colorScheme.primary,
                  background: Theme.of(context).colorScheme.primaryContainer,
                  compact: true,
                ),
              ),
              if (locations.isNotEmpty) AppSpace.hSm,
            ],
          );
        }

        if (locations.isEmpty) {
          if (index == 1) {
            return WakeEmptyState(
              compact: true,
              icon: Icons.explore_off_rounded,
              title: 'No destinations yet',
              message: 'Add your stop to get a wake up alert when you arrive.',
              action: FilledButton.icon(
                onPressed: _openAddLocation,
                icon: const Icon(Icons.add_location_alt_outlined),
                label: const Text(btnAddDestination),
              ),
            );
          }
          return AppSpace.hXxl;
        }

        if (index == locations.length + 1) return AppSpace.hXxl;

        final location = locations[index - 1];
        final distance = reference == null
            ? null
            : Geolocator.distanceBetween(
                reference.latitude,
                reference.longitude,
                location.latitude,
                location.longitude,
              );
        final isTripTarget =
            target?.stableId == location.stableId ||
            locationState.selectedIndex != null &&
                locationState.selectedIndex == index - 1;

        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpace.xs),
          child: _DestinationCard(
            location: location,
            distanceMeters: distance,
            isTripTarget: isTripTarget,
            isSelectionMode: _isSelectionMode,
            isChecked: _selectedIds.contains(location.stableId),
            unitSystem: unitSystem,
            onTap: () {
              if (_isSelectionMode) {
                _toggleSelectionMode(location);
              } else {
                ref
                    .read(locationNotifierProvider.notifier)
                    .setSelectedLocation(index - 1);
              }
            },
            onLongPress: () {
              if (ref.read(trackingNotifierProvider).isTracking) {
                Fluttertoast.showToast(msg: msgStopTrackingFirst);
                return;
              }
              _toggleSelectionMode(location);
            },
          ),
        );
      },
    );
  }

  // OVERVIEW

  Widget _buildOverview(
    LocationState locationState,
    TrackingState trackingState,
    AlarmState alarmState,
    LocationModel? target,
    Position? reference,
    UnitSystem unitSystem,
  ) {
    final theme = Theme.of(context);
    final wake = context.wakeColors;
    final colors = theme.colorScheme;

    if (locationState.locations.isEmpty) {
      return const SizedBox.shrink();
    }

    final bool tracking = trackingState.isTracking;
    final bool approaching = trackingState.isApproaching;
    final bool alarm = alarmState.isActive;

    final (
      String eyebrow,
      String status,
      Color statusColor,
      Color statusBg,
    ) = alarm
        ? ('Alarm active', 'Arrived', wake.alarm, wake.alarmContainer)
        : approaching
        ? ('Live trip', 'Approaching', wake.approach, wake.warningContainer)
        : tracking
        ? ('Live trip', 'Tracking', colors.primary, colors.primaryContainer)
        : target != null
        ? ('Next stop', 'Ready', colors.primary, colors.primaryContainer)
        : (
            'Plan a trip',
            'Idle',
            colors.onSurfaceVariant,
            colors.surfaceContainerHighest,
          );

    final title = target?.name ?? 'Choose a destination';
    final subtitle = alarm
        ? 'Your alarm is ringing at the destination.'
        : approaching
        ? 'You are close. The alarm is about to ring.'
        : tracking
        ? 'Tracking your trip'
        : target != null
        ? 'Start the trip when you head out. The alarm rings as you arrive.'
        : 'Pick a saved stop below to start tracking.';

    final distance = target == null || reference == null
        ? null
        : Geolocator.distanceBetween(
            reference.latitude,
            reference.longitude,
            target.latitude,
            target.longitude,
          );
    final effectiveRadius = target == null
        ? null
        : effectiveArrivalRadius(target.radius);

    final showStartStop = tracking || target != null;
    final canStart = target?.isEnabled ?? false;

    return WakeSurface(
      padding: const EdgeInsets.all(AppSpace.lg),
      color: tracking ? colors.primaryContainer.withValues(alpha: .32) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                eyebrow.toUpperCase(),
                style: theme.textTheme.labelSmall?.copyWith(
                  color: statusColor,
                  letterSpacing: 1.1,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              AnimatedSwitcher(
                duration: AppMotion.of(context, AppMotionTokens.fast),
                child: WakeStatusPill(
                  key: ValueKey(status),
                  label: status,
                  color: statusColor,
                  background: statusBg,
                  compact: true,
                  icon: tracking && !approaching
                      ? Icons.navigation_rounded
                      : null,
                ),
              ),
            ],
          ),
          AppSpace.hSm,
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w600,
              letterSpacing: -.4,
            ),
          ),
          const SizedBox(height: AppSpace.xxs),
          Text(
            subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.4,
            ),
          ),
          if (target != null) ...[
            AppSpace.hSm,
            Wrap(
              spacing: AppSpace.xs,
              runSpacing: AppSpace.xs,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _MetaChip(
                  icon: _iconFor(target.transportMode),
                  label: target.transportMode.label,
                ),
                _MetaChip(
                  icon: Icons.radar_rounded,
                  label: UnitConverter.formatDistanceForDisplay(
                    effectiveRadius!,
                    unitSystem,
                  ),
                ),
                if (distance != null)
                  _MetaChip(
                    icon: Icons.straighten_rounded,
                    label: distance <= effectiveRadius
                        ? 'Inside arrival zone'
                        : '${UnitConverter.formatDistanceForDisplay(distance, unitSystem)} away',
                    highlight: distance <= effectiveRadius,
                  ),
                if (!target.isEnabled)
                  _MetaChip(
                    icon: Icons.pause_circle_outline_rounded,
                    label: 'Disabled',
                    highlight: true,
                  ),
              ],
            ),
          ],
          if (showStartStop) ...[
            AppSpace.hMd,
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: trackingState.isInitializing
                    ? null
                    : () => _onPrimaryTripAction(target),
                icon: trackingState.isInitializing
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        tracking
                            ? Icons.stop_circle_outlined
                            : Icons.play_arrow_rounded,
                      ),
                label: Text(
                  trackingState.isInitializing
                      ? 'Getting your location…'
                      : tracking
                      ? 'Stop trip'
                      : 'Start trip',
                ),
                style: tracking
                    ? FilledButton.styleFrom(
                        backgroundColor: colors.errorContainer,
                        foregroundColor: colors.onErrorContainer,
                      )
                    : !canStart
                    ? FilledButton.styleFrom(
                        backgroundColor: colors.surfaceContainerHighest,
                        foregroundColor: colors.onSurfaceVariant,
                      )
                    : null,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // FAB & SELECTION BAR

  Widget _buildFab() {
    if (_locationError != null) {
      return FloatingActionButton(
        tooltip: 'Retry location',
        onPressed: () => _fetchInitialPosition(announce: true),
        child: const Icon(Icons.my_location_rounded),
      );
    }
    if (_isFetchingPosition) {
      return FloatingActionButton(
        tooltip: 'Finding location',
        onPressed: null,
        child: const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return FloatingActionButton(
      tooltip: 'Add destination',
      onPressed: _openAddLocation,
      child: const Icon(Icons.add_rounded),
    );
  }

  Widget _buildSelectionBar(LocationState locationState) {
    final theme = Theme.of(context);
    final selected = locationState.locations
        .where((location) => _selectedIds.contains(location.stableId))
        .toList();
    final single = selected.length == 1 ? selected.first : null;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.sm,
          AppSpace.xs,
          AppSpace.sm,
          AppSpace.xs,
        ),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          border: Border(
            top: BorderSide(color: theme.colorScheme.outlineVariant),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _SelectionAction(
              icon: Icons.close_rounded,
              label: 'Cancel',
              onPressed: _clearSelection,
            ),
            if (single != null) ...[
              _SelectionAction(
                icon: Icons.edit_location_alt_outlined,
                label: 'Edit',
                onPressed: () => _openEditLocation(single),
              ),
              _SelectionAction(
                icon: Icons.drive_file_rename_outline,
                label: 'Rename',
                onPressed: () => _showRenameDialog(single),
              ),
            ],
            _SelectionAction(
              icon: Icons.delete_outline_rounded,
              label: btnDelete,
              color: theme.colorScheme.error,
              onPressed: () => _deleteSelectedLocations(locationState),
            ),
          ],
        ),
      ),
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

class _DestinationCard extends StatelessWidget {
  const _DestinationCard({
    required this.location,
    required this.distanceMeters,
    required this.isTripTarget,
    required this.isSelectionMode,
    required this.isChecked,
    required this.unitSystem,
    required this.onTap,
    required this.onLongPress,
  });

  final LocationModel location;
  final double? distanceMeters;
  final bool isTripTarget;
  final bool isSelectionMode;
  final bool isChecked;
  final UnitSystem unitSystem;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDisabled = !location.isEnabled;

    return PressableScale(
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: AppMotion.of(context, AppMotionTokens.fast),
        curve: AppMotionTokens.standard,
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.md,
          vertical: AppSpace.sm,
        ),
        decoration: BoxDecoration(
          color: isTripTarget
              ? colors.primaryContainer.withValues(alpha: .35)
              : colors.surfaceContainerLow,
          borderRadius: AppRadius.card,
          border: Border.all(
            color: isTripTarget
                ? colors.primary.withValues(alpha: .55)
                : colors.outlineVariant,
            width: isTripTarget ? 1.2 : .8,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isTripTarget
                    ? colors.primary
                    : colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(
                _iconFor(location.transportMode),
                size: 21,
                color: isTripTarget
                    ? colors.onPrimary
                    : colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: AppSpace.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          location.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: isDisabled
                                ? colors.onSurfaceVariant
                                : colors.onSurface,
                          ),
                        ),
                      ),
                      if (isDisabled) ...[
                        const SizedBox(width: AppSpace.xs),
                        WakeStatusPill(
                          label: 'Disabled',
                          color: colors.onSurfaceVariant,
                          background: colors.surfaceContainerHighest,
                          compact: true,
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      location.transportMode.label,
                      UnitConverter.formatDistanceForDisplay(
                        effectiveArrivalRadius(location.radius),
                        unitSystem,
                      ),
                      if (distanceMeters != null)
                        distanceMeters! <=
                                effectiveArrivalRadius(location.radius)
                            ? 'Inside zone'
                            : '${UnitConverter.formatDistanceForDisplay(distanceMeters!, unitSystem)} away',
                    ].join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpace.xs),
            if (isSelectionMode)
              Checkbox(value: isChecked, onChanged: (_) => onTap())
            else
              Icon(
                isTripTarget
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 22,
                color: isTripTarget ? colors.primary : colors.outline,
              ),
          ],
        ),
      ),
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

class _MetaChip extends StatelessWidget {
  const _MetaChip({
    required this.icon,
    required this.label,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final wake = context.wakeColors;
    final color = highlight ? wake.success : colors.onSurfaceVariant;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: highlight
            ? wake.successContainer
            : colors.surfaceContainerHighest.withValues(alpha: .7),
        borderRadius: AppRadius.pill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: color, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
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
    final resolved = color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    return TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20, color: resolved),
      label: Text(label, style: TextStyle(color: resolved)),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpace.sm,
          vertical: AppSpace.xs,
        ),
      ),
    );
  }
}
