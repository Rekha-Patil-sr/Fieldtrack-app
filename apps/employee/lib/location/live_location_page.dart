import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:ft_core/ft_core.dart';
import 'package:ft_supabase/ft_supabase.dart';
import 'package:ft_ui/ft_ui.dart';
import 'package:latlong2/latlong.dart';

import 'live_location_tracker.dart';

class LiveLocationPage extends StatefulWidget {
  const LiveLocationPage({
    super.key,
    required this.tracker,
    required this.onShift,
    required this.profile,
  });

  final LiveLocationTracker tracker;
  final bool onShift;
  final EmployeeProfile? profile;

  @override
  State<LiveLocationPage> createState() => _LiveLocationPageState();
}

class _LiveLocationPageState extends State<LiveLocationPage>
    with SingleTickerProviderStateMixin {
  List<LocationPing> _history = [];
  String? _listError;
  bool _loadingHistory = true;
  final _mapController = MapController();
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  bool get _sharing => widget.profile?.locationSharing ?? true;

  @override
  void initState() {
    super.initState();
    _pulse.repeat(reverse: true);
    widget.tracker.addListener(_onTracker);
    _loadHistory();
    // Ensure tracker is aligned when page opens.
    widget.tracker.syncShiftAndSharing(
      onShift: widget.onShift,
      locationSharing: _sharing,
    );
  }

  @override
  void dispose() {
    widget.tracker.removeListener(_onTracker);
    _pulse.dispose();
    super.dispose();
  }

  void _onTracker() {
    if (!mounted) return;
    final latest = widget.tracker.latest;
    if (latest != null) {
      setState(() {
        _history = [latest, ..._history.where((p) => p.id != latest.id)]
            .take(50)
            .toList();
      });
      try {
        _mapController.move(LatLng(latest.lat, latest.lng), 16);
      } catch (_) {}
    } else {
      setState(() {});
    }
  }

  Future<void> _loadHistory() async {
    setState(() => _loadingHistory = true);
    final r = await LocationsRepository().listMine();
    if (!mounted) return;
    r.when(
      ok: (list) => setState(() {
        _history = list;
        _loadingHistory = false;
        _listError = null;
      }),
      err: (m) => setState(() {
        _listError = m;
        _loadingHistory = false;
      }),
    );
  }

  String get _subtitle {
    final t = widget.tracker.state;
    if (!_sharing) {
      return 'Location sharing is disabled in Profile settings. Turn it on there '
          'to resume automatic shift tracking.';
    }
    if (!widget.onShift) {
      return 'Check in to start live tracking. Tracking runs from 09:30 to 18:30.';
    }
    switch (t) {
      case LiveTrackingState.pausedHours:
        return 'Live tracking pauses outside 09:30–18:30 and resumes during working hours.';
      case LiveTrackingState.blocked:
        return widget.tracker.error ??
            'You are checked in, but location is blocked. Allow it in settings to resume.';
      case LiveTrackingState.waitingForFix:
        return 'Waiting for a GPS fix. Keep this page open and allow location access.';
      case LiveTrackingState.live:
        return 'Live tracking is on for this shift. Your position updates as you move.';
      case LiveTrackingState.uploadFailed:
        return widget.tracker.error ??
            'A GPS fix was received, but it could not be saved to Supabase.';
      case LiveTrackingState.sharingOff:
        return 'Location sharing is off.';
      case LiveTrackingState.needShift:
        return 'Check in to start live tracking.';
      case LiveTrackingState.off:
        return 'Live tracking is idle.';
    }
  }

  @override
  Widget build(BuildContext context) {
    final point =
        widget.tracker.latest ?? (_history.isNotEmpty ? _history.first : null);
    final lat = point?.lat;
    final lng = point?.lng;
    final live = widget.tracker.isLive && point != null;
    final trail =
        _history.map((p) => LatLng(p.lat, p.lng)).toList().reversed.toList();

    return Scaffold(
      backgroundColor: FtTheme.slate50,
      appBar: AppBar(
        title: const Text('My location'),
        actions: [
          IconButton(onPressed: _loadHistory, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FtCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  live
                                      ? 'Live location'
                                      : point != null
                                          ? 'Latest location'
                                          : 'No location shared yet',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  _subtitle,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                                if (point != null)
                                  Text(
                                    '${_sharing ? 'Sharing on' : 'Sharing off'}'
                                    ' · ${point.lat.toFixed(5)}, ${point.lng.toFixed(5)}'
                                    '${point.sharedAt.isNotEmpty ? ' · ${point.sharedAt}' : ''}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color: FtTheme.slate700,
                                        ),
                                  ),
                              ],
                            ),
                          ),
                          FtStatusChip(
                            label: live
                                ? 'LIVE'
                                : widget.tracker.state ==
                                        LiveTrackingState.blocked
                                    ? 'BLOCKED'
                                    : widget.tracker.state ==
                                            LiveTrackingState.uploadFailed
                                        ? 'SYNC ERROR'
                                        : widget.tracker.state ==
                                                LiveTrackingState.waitingForFix
                                            ? 'WAITING'
                                            : _sharing
                                                ? 'READY'
                                                : 'OFF',
                            ok: live,
                          ),
                        ],
                      ),
                      if (widget.tracker.error != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          widget.tracker.error!,
                          style: const TextStyle(color: Colors.red),
                        ),
                      ],
                      const SizedBox(height: 12),
                      const SizedBox(height: 12),
                      (lat != null && lng != null)
                          ? SizedBox(
                              height: 340,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: FlutterMap(
                                  mapController: _mapController,
                                  options: MapOptions(
                                    initialCenter: LatLng(lat, lng),
                                    initialZoom: 15,
                                  ),
                                  children: [
                                    TileLayer(
                                      urlTemplate:
                                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                                      userAgentPackageName:
                                          'app.fieldtrack.employee',
                                    ),
                                    if (trail.length >= 2)
                                      PolylineLayer(
                                        polylines: [
                                          Polyline(
                                            points: trail,
                                            strokeWidth: 4,
                                            color: FtTheme.emerald
                                                .withValues(alpha: 0.85),
                                          ),
                                        ],
                                      ),
                                    MarkerLayer(
                                      markers: [
                                        Marker(
                                          point: LatLng(lat, lng),
                                          width: 56,
                                          height: 56,
                                          alignment: Alignment.center,
                                          child: _LiveLocationMarker(
                                            animation: _pulse,
                                            live: live,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : const SizedBox(
                              height: 120,
                              child: Center(
                                child: Text(
                                  'Waiting for the first GPS fix…',
                                  style: TextStyle(color: Colors.black54),
                                ),
                              ),
                            ),
                      const SizedBox(height: 4),
                      Text(
                        '© OpenStreetMap contributors',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: FtTheme.slate700,
                            ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    const Icon(
                      Icons.history_rounded,
                      color: FtTheme.emeraldDark,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Location history',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ],
                ),
                if (_loadingHistory) const LinearProgressIndicator(),
                if (_listError != null) ...[
                  const SizedBox(height: 8),
                  FtCard(
                    child: Text(
                      _listError!,
                      style: const TextStyle(color: Colors.red),
                    ),
                  ),
                ],
                if (!_loadingHistory && _history.isEmpty)
                  const FtCard(
                    child: Text('No locations shared yet.'),
                  ),
                ..._history.map(
                  (p) => Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: FtCard(
                      padding: EdgeInsets.zero,
                      child: ListTile(
                        leading: const Icon(
                          Icons.place_outlined,
                          color: FtTheme.emeraldDark,
                        ),
                        title: Text(p.address.isNotEmpty ? p.address : p.label),
                        subtitle: Text(
                          '${p.sharedAt} · ${p.lat.toFixed(5)}, ${p.lng.toFixed(5)}',
                        ),
                        dense: true,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveLocationMarker extends StatelessWidget {
  const _LiveLocationMarker({
    required this.animation,
    required this.live,
  });

  final Animation<double> animation;
  final bool live;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: animation,
        builder: (context, child) {
          final scale = live ? 0.75 + animation.value * 0.55 : 0.0;
          return SizedBox(
            width: 52,
            height: 52,
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (live)
                  Transform.scale(
                    scale: scale,
                    child: Container(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: FtTheme.emerald.withValues(
                          alpha: 0.28 * (1 - animation.value * 0.6),
                        ),
                      ),
                    ),
                  ),
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: live ? FtTheme.emerald : Colors.redAccent,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 5,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      );
}

extension on double {
  String toFixed(int n) => toStringAsFixed(n);
}
