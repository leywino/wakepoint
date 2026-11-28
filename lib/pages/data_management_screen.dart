import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakepoint/design/app_tokens.dart';
import 'package:wakepoint/design/widgets/wake_components.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/providers/location/location_notifier.dart';
import 'package:wakepoint/providers/location/tracking_notifier.dart';
import 'package:wakepoint/providers/trip/trip_notifier.dart';
import 'package:wakepoint/services/data_transfer_service.dart';
import 'package:wakepoint/utils/exceptions.dart';

/// Reads a backup file chosen by the user. Injected in tests; the default
/// implementation opens the system picker.
typedef BackupFileReader = Future<Uint8List?> Function();

class DataManagementScreen extends ConsumerStatefulWidget {
  const DataManagementScreen({super.key, this.readBackupFile});

  /// Test seam for the file picker. Production uses [FilePicker].
  final BackupFileReader? readBackupFile;

  @override
  ConsumerState<DataManagementScreen> createState() =>
      _DataManagementScreenState();
}

class _DataManagementScreenState extends ConsumerState<DataManagementScreen> {
  final DataTransferService _transfer = const DataTransferService();
  bool _busy = false;
  bool _includeRoutes = true;
  String? _lastMessage;
  bool _lastWasError = false;

  @override
  Widget build(BuildContext context) {
    final tracking = ref.watch(trackingNotifierProvider);
    final trips = ref.watch(tripNotifierProvider).history;
    final hasRoutes = trips.any((trip) => trip.hasRoute);

    return Scaffold(
      appBar: AppBar(title: const Text('Data & backup')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          AppSpace.screen,
          AppSpace.xs,
          AppSpace.screen,
          AppSpace.xxxl,
        ),
        children: [
          const WakeSectionHeader(
            eyebrow: 'Your data',
            title: 'Back up and restore',
            subtitle:
                'Plain JSON files with your destinations and trip history. '
                'Nothing is uploaded to a server.',
          ),
          AppSpace.hSm,
          const WakeInfoBanner(
            tone: WakeTone.warning,
            icon: Icons.lock_open_outlined,
            title: 'Backups are not encrypted',
            message:
                'They contain your saved locations, trip history and (if '
                'enabled) recorded routes. Treat them like location history '
                'and share only with people you trust.',
            dense: true,
          ),
          AppSpace.hXl,
          const WakeSectionHeader(eyebrow: 'Export', title: 'Create a backup'),
          AppSpace.hXs,
          WakeSurface(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpace.md,
              vertical: AppSpace.xxs,
            ),
            child: Column(
              children: [
                Material(
                  color: Colors.transparent,
                  child: SwitchListTile.adaptive(
                    contentPadding: EdgeInsets.zero,
                    secondary: const Icon(Icons.route_rounded),
                    title: const Text('Include recorded routes'),
                    subtitle: const Text(
                      'Only applies to trips where WakePoint stored breadcrumbs.',
                    ),
                    value: _includeRoutes,
                    onChanged: _busy
                        ? null
                        : (value) => setState(() => _includeRoutes = value),
                  ),
                ),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpace.sm),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      FilledButton.icon(
                        onPressed: _busy ? null : () => _exportJson(trips),
                        icon: const Icon(Icons.upload_file_rounded),
                        label: const Text('Export JSON backup'),
                      ),
                      AppSpace.hXs,
                      OutlinedButton.icon(
                        onPressed: _busy || !hasRoutes
                            ? null
                            : () => _exportGpx(trips),
                        icon: const Icon(Icons.map_outlined),
                        label: Text(
                          hasRoutes
                              ? 'Export GPX (recorded routes)'
                              : 'No routes to export',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          AppSpace.hXl,
          const WakeSectionHeader(eyebrow: 'Restore', title: 'Import a backup'),
          AppSpace.hXs,
          WakeSurface(
            padding: const EdgeInsets.all(AppSpace.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _import(tracking.isTracking),
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('Import backup'),
                ),
                AppSpace.hXs,
                Text(
                  'Import validates the complete file before writing anything. '
                  'Duplicates are skipped by default; replacing existing data '
                  'is an explicit choice.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.4,
                  ),
                ),
                if (tracking.isTracking) ...[
                  AppSpace.hSm,
                  const WakeInfoBanner(
                    tone: WakeTone.error,
                    icon: Icons.stop_circle_outlined,
                    message:
                        'Stop the active trip before importing. Importing '
                        'while a trip is being monitored would leave native '
                        'geofences and saved destinations out of sync.',
                    dense: true,
                  ),
                ],
              ],
            ),
          ),
          if (_busy) ...[
            const SizedBox(height: AppSpace.lg),
            const LinearProgressIndicator(minHeight: 3),
            const SizedBox(height: AppSpace.xs),
            Text(
              'Working…',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          if (_lastMessage != null) ...[
            AppSpace.hLg,
            WakeInfoBanner(
              tone: _lastWasError ? WakeTone.error : WakeTone.success,
              message: _lastMessage!,
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _exportJson(List<TripModel> trips) async {
    setState(() {
      _busy = true;
      _lastMessage = null;
      _lastWasError = false;
    });
    try {
      final locations = ref.read(locationNotifierProvider).locations;
      final json = _transfer.exportToJson(
        locations: locations,
        trips: trips,
        includeRoutes: _includeRoutes,
      );
      final file = await _writeTempFile(
        'wakepoint-backup-${_stamp()}.json',
        json,
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/json')],
          subject: 'WakePoint backup',
          text: 'WakePoint destinations and trip history.',
        ),
      );
      if (!mounted) return;
      setState(() => _lastMessage = 'Backup prepared and shared.');
    } catch (error, stackTrace) {
      _handleError(error, stackTrace, 'Unable to export your data');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _exportGpx(List<TripModel> trips) async {
    setState(() {
      _busy = true;
      _lastMessage = null;
      _lastWasError = false;
    });
    try {
      final gpx = _transfer.exportGpx(trips);
      if (gpx == null) {
        if (mounted) {
          setState(() => _lastMessage = 'No recorded route data to export.');
        }
        return;
      }
      final file = await _writeTempFile(
        'wakepoint-routes-${_stamp()}.gpx',
        gpx,
      );
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'application/gpx+xml')],
          subject: 'WakePoint routes',
          text: 'Recorded WakePoint trip routes.',
        ),
      );
      if (!mounted) return;
      setState(() => _lastMessage = 'GPX prepared and shared.');
    } catch (error, stackTrace) {
      _handleError(error, stackTrace, 'Unable to export GPX');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _import(bool isTracking) async {
    if (isTracking) {
      if (!mounted) return;
      setState(
        () => _lastMessage = 'Stop the active trip before importing a backup.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _lastMessage = null;
      _lastWasError = false;
    });
    try {
      final bytes = await (widget.readBackupFile?.call() ?? _pickBackup());
      if (bytes == null) return;
      // Check the size before decoding so an oversized file cannot exhaust
      // memory on the way in.
      if (bytes.length > kMaxImportBytes) {
        if (!mounted) return;
        await _showDetails('Import failed', const [
          'The selected file is larger than 20 MB. Choose a smaller backup.',
        ]);
        return;
      }
      final source = utf8.decode(bytes);
      final parsed = _transfer.parseImport(source);
      if (!mounted) return;

      final replace = await _chooseStrategy(parsed);
      if (replace == null || !mounted) return;

      final locationNotifier = ref.read(locationNotifierProvider.notifier);
      final tripNotifier = ref.read(tripNotifierProvider.notifier);
      if (replace) {
        await locationNotifier.replaceAll(parsed.locations);
        await tripNotifier.replaceHistory(parsed.trips);
        if (!mounted) return;
        setState(() {
          _lastMessage =
              'Replaced data with ${parsed.locations.length} destination(s) '
              'and ${parsed.trips.length} trip(s).';
        });
      } else {
        final result = _transfer.merge(
          existingLocations: ref.read(locationNotifierProvider).locations,
          existingTrips: ref.read(tripNotifierProvider).history,
          imported: parsed,
        );
        await locationNotifier.replaceAll(result.locations);
        await tripNotifier.replaceHistory(result.trips);
        if (!mounted) return;
        setState(() {
          _lastMessage = result.summary.message;
        });
        if (result.summary.warnings.isNotEmpty && mounted) {
          await _showDetails('Import warnings', result.summary.warnings);
        }
      }
    } on DataTransferException catch (error) {
      if (!mounted) return;
      await _showDetails(error.message, error.details);
    } catch (error, stackTrace) {
      _handleError(error, stackTrace, 'Unable to import the backup');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<Uint8List?> _pickBackup() async {
    final picked = await FilePicker.pickFiles(
      dialogTitle: 'Choose a WakePoint backup',
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (picked.isEmpty) return null;
    return picked.first.readAsBytes();
  }

  Future<bool?> _chooseStrategy(ParsedImport parsed) {
    return showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Import backup'),
        content: Text(
          'The file contains ${parsed.locations.length} destination(s) and '
          '${parsed.trips.length} trip(s).\n\n'
          'Merge keeps your existing data and skips duplicate ids. Replace '
          'removes existing destinations and trip history first.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Replace'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Merge'),
          ),
        ],
      ),
    );
  }

  Future<void> _showDetails(String title, List<String> details) {
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Text(
            details.isEmpty
                ? 'No additional details were provided.'
                : details.take(25).join('\n\n'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _handleError(Object error, StackTrace stackTrace, String fallback) {
    if (!mounted) return;
    setState(() {
      _lastWasError = true;
      _lastMessage = error is DataTransferException
          ? error.message
          : '$fallback. Please try again.';
    });
  }

  Future<File> _writeTempFile(String name, String content) async {
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$name');
    await file.writeAsString(content, flush: true);
    return file;
  }

  String _stamp() {
    final now = DateTime.now();
    String two(int value) => value.toString().padLeft(2, '0');
    return '${now.year}${two(now.month)}${two(now.day)}-'
        '${two(now.hour)}${two(now.minute)}';
  }
}
