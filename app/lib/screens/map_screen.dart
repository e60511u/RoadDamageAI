import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../services/location_service.dart';
import '../widgets/bottom_action_bar.dart';
import 'camera_screen.dart';
import 'settings_screen.dart';

/// Écran principal : carte centrée sur l'utilisateur et actions rapides.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  static const LatLng _fallbackCenter = LatLng(46.6, 2.4);
  static const double _fallbackZoom = 5.5;
  static const double _userZoom = 16;

  final MapController _mapController = MapController();
  final LocationService _locationService = LocationService();

  StreamSubscription<Position>? _positionSubscription;
  Position? _position;
  bool _mapReady = false;
  bool _centeredOnUser = false;
  bool _locating = true;

  @override
  void initState() {
    super.initState();
    _locateUser();
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _locateUser() async {
    if (mounted && !_locating) {
      setState(() => _locating = true);
    }

    try {
      final permission = await _locationService.ensurePermission();

      if (permission == LocationPermission.deniedForever) {
        _showMessage(
          'Localisation bloquée. Autorisez-la dans les paramètres du téléphone.',
          actionLabel: 'Paramètres',
          onAction: () => Geolocator.openAppSettings(),
        );
        return;
      }

      if (permission == LocationPermission.denied) {
        _showMessage(
          'Localisation refusée. La carte reste centrée sur la France.',
        );
        return;
      }

      _positionSubscription ??= _locationService.positionStream().listen(
        (position) => _onPosition(position, center: !_centeredOnUser),
        onError: (_) {},
      );

      final position = await _locationService.getCurrentPosition();
      _onPosition(position, center: !_centeredOnUser);
    } on TimeoutException {
      _showMessage(
        'La localisation met trop de temps. Réessayez à l’extérieur.',
      );
    } on LocationDisabledException {
      _showMessage(
        'Activez la localisation pour centrer la carte sur votre position.',
        actionLabel: 'Activer',
        onAction: () => Geolocator.openLocationSettings(),
      );
    } catch (_) {
      _showMessage('Impossible de récupérer votre position.');
    } finally {
      if (mounted) {
        setState(() => _locating = false);
      }
    }
  }

  void _onPosition(Position position, {bool center = false}) {
    if (!mounted) return;

    setState(() {
      _position = position;
      _locating = false;
    });

    if (center) {
      _centerOn(position);
    }
  }

  void _onMapReady() {
    _mapReady = true;
    final position = _position;
    if (position != null && !_centeredOnUser) {
      _centerOn(position);
    }
  }

  void _centerOn(Position position) {
    if (!_mapReady) return;
    _mapController.move(
      LatLng(position.latitude, position.longitude),
      _userZoom,
    );
    _centeredOnUser = true;
  }

  Future<void> _recenter() async {
    final position = _position;
    if (position != null) {
      _centerOn(position);
      return;
    }
    await _locateUser();
  }

  Future<void> _openFilters() {
    return showModalBottomSheet<void>(
      context: context,
      builder: (context) => const SafeArea(
        top: false,
        child: SizedBox(width: double.infinity, height: 240),
      ),
    );
  }

  Future<void> _openCamera() async {
    final path = await Navigator.of(context)
        .push<String>(MaterialPageRoute(builder: (_) => const CameraScreen()));
    if (path == null || !mounted) return;

    _showMessage('Photo capturée. L’analyse du dommage sera branchée ici.');
  }

  void _openSettings() {
    Navigator.of(context)
        .push<void>(MaterialPageRoute(builder: (_) => const SettingsScreen()));
  }

  void _showMessage(
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 108),
        action: actionLabel != null && onAction != null
            ? SnackBarAction(label: actionLabel, onPressed: onAction)
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final position = _position;
    final userLatLng = position == null
        ? null
        : LatLng(position.latitude, position.longitude);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark.copyWith(
        statusBarColor: Colors.transparent,
        systemNavigationBarColor: Colors.transparent,
      ),
      child: Scaffold(
        body: Stack(
          children: [
            FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: _fallbackCenter,
                initialZoom: _fallbackZoom,
                minZoom: 3,
                maxZoom: 19,
                onMapReady: _onMapReady,
                interactionOptions: const InteractionOptions(
                  flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
                ),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.roaddamage.road_damage_ai',
                  maxNativeZoom: 19,
                ),
                if (userLatLng != null && position != null)
                  CircleLayer(
                    circles: [
                      CircleMarker(
                        point: userLatLng,
                        radius: position.accuracy,
                        useRadiusInMeter: true,
                        color: const Color(0x1A2196F3),
                        borderColor: const Color(0x4D2196F3),
                        borderStrokeWidth: 1,
                      ),
                      CircleMarker(
                        point: userLatLng,
                        radius: 8,
                        color: const Color(0xFF2196F3),
                        borderColor: Colors.white,
                        borderStrokeWidth: 3,
                      ),
                    ],
                  ),
              ],
            ),
            if (_locating)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Center(child: _LocatingChip()),
                  ),
                ),
              ),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Row(
                        children: [
                          const _AttributionBadge(),
                          const Spacer(),
                          _MapRoundButton(
                            icon: Icons.my_location_rounded,
                            tooltip: 'Recentrer sur ma position',
                            onTap: _recenter,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    BottomActionBar(
                      onFiltersTap: _openFilters,
                      onCameraTap: _openCamera,
                      onSettingsTap: _openSettings,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LocatingChip extends StatelessWidget {
  const _LocatingChip();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 14,
            height: 14,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: scheme.primary,
            ),
          ),
          const SizedBox(width: 10),
          Text(
            'Recherche de votre position…',
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _AttributionBadge extends StatelessWidget {
  const _AttributionBadge();

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          child: Text(
            '© OpenStreetMap contributors',
            style: TextStyle(fontSize: 10, color: Color(0xFF4B5563)),
          ),
        ),
      ),
    );
  }
}

class _MapRoundButton extends StatelessWidget {
  const _MapRoundButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Tooltip(
      message: tooltip,
      child: Material(
        color: scheme.surface,
        elevation: 3,
        shadowColor: Colors.black26,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 22, color: scheme.onSurface),
          ),
        ),
      ),
    );
  }
}
