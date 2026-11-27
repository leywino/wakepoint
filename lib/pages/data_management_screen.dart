import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wakepoint/config/constants.dart';
import 'package:wakepoint/models/trip_model.dart';
import 'package:wakepoint/providers/location/location_notifier.dart';
import 'package:wakepoint/providers/location/tracking_notifier.dart';
import 'package:wakepoint/providers/trip/trip_notifier.dart';
import 'package:wakepoint/services/data_transfer_service.dart';
import 'package:wakepoint/utils/exceptions.dart';

class DataManagementScreen extends ConsumerStatefulWidget {
  const DataManagementScreen({super.key});

  @override
  ConsumerState<DataManagementScreen> createState() =>
      _DataManagementScreenState();
}

class _DataManagementScreenState extends ConsumerState<DataManagementScreen> {
  final DataTransferService _transfer = const DataTransferService();
  bool _busy = false;
  bool _includeRoutes = true;
  String? _lastMessage;

  @override
  Widget build(BuildContext context) {
    final tracking = ref.watch(trackingNotifierProvider);
    final trips = ref.watch(tripNotifierProvider).history;
    final hasRoutes = trips.any((trip) => trip.hasRoute);

    return Scaffold(
      appBar: AppBar(title: const Text('Data & backup')),
      body: ListView(
        padding: const EdgeInsets.all(s16),
        children: [
          Text(
            'Backups are plain JSON files. They include your saved destinations '
            'and trip history. Nothing is uploaded to a server.',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
          const SizedBox(height: s12),
          Card(
            elevation: 0,
            color: Theme.of(context).colorScheme.tertiaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(s12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.lock_open_outlined,
                    color: Theme.of(context).colorScheme.onTertiaryContainer,
                  ),
                  const SizedBox(width: s12),
                  Expanded(
                    child: Text(
                      'Backups are not encrypted. They contain your saved '
                      'locations, trip history and (if enabled) recorded '
                      'routes. Treat them like location history and share '
                      'only with people you trust.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(
                          context,
                        ).colorScheme.onTertiaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: s16),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(Icons.route),
            title: const Text('Include recorded routes'),
            subtitle: const Text(
              'Only applies to trips where WakePoint stored breadcrumbs.',
            ),
            value: _includeRoutes,
            onChanged: (value) => setState(() => _includeRoutes = value),
          ),
          const SizedBox(height: s16),
          FilledButton.icon(
            onPressed: _busy ? null : () => _exportJson(trips),
            icon: const Icon(Icons.upload_file),
            label: const Text('Export JSON backup'),
          ),
          const SizedBox(height: s8),
          OutlinedButton.icon(
            onPressed: _busy || !hasRoutes ? null : () => _exportGpx(trips),
            icon: const Icon(Icons.map_outlined),
            label: Text(
              hasRoutes
                  ? 'Export GPX (recorded routes)'
                  : 'No routes to export',
            ),
          ),
          const SizedBox(height: s24),
          const Divider(),
          const SizedBox(height: s8),
          FilledButton.tonalIcon(
            onPressed: _busy ? null : () => _import(tracking.isTracking),
            icon: const Icon(Icons.download),
            label: const Text('Import backup'),
          ),
          const SizedBox(height: s8),
          Text(
            'Import validates the complete file before writing anything. '
            'Duplicates are skipped by default; replacing existing data is an '
            'explicit choice.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          if (tracking.isTracking) ...[
            const SizedBox(height: s12),
            Card(
              color: Theme.of(context).colorScheme.tertiaryContainer,
              child: const Padding(
                padding: EdgeInsets.all(s12),
                child: Text(
                  'Stop the active trip before importing. Importing while a '
                  'trip is being monitored would leave native geofences and '
                  'saved destinations out of sync.',
                ),
              ),
            ),
          ],
          if (_busy) ...[
            const SizedBox(height: s24),
            const Center(child: CircularProgressIndicator()),
          ],
          if (_lastMessage != null) ...[
            const SizedBox(height: s16),
            Text(
              _lastMessage!,
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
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
    });
    try {
      final picked = await FilePicker.pickFiles(
        dialogTitle: 'Choose a WakePoint backup',
        type: FileType.custom,
        allowedExtensions: const ['json'],
      );
      if (picked.isEmpty) return;
      final bytes = await picked.first.readAsBytes();
      // Check the size before decoding so an oversized file cannot exhaust
      // memory on the way in.
      if (bytes.length > kMaxImportBytes) {
        if (!mounted) return;
        await _showDetails(
          'Import failed',
          const [
            'The selected file is larger than 20 MB. Choose a smaller backup.',
          ],
        );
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
