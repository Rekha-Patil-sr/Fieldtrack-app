import 'package:flutter/material.dart';
import 'package:ft_core/ft_core.dart';
import 'package:ft_ui/ft_ui.dart';
import 'package:permission_handler/permission_handler.dart';

/// Employee profile: identity from `public.profiles`, face-registration status from the
/// face service, and the device permissions live tracking / check-in depend on.
class ProfilePage extends StatelessWidget {
  const ProfilePage({
    super.key,
    required this.profile,
    required this.face,
    required this.onOpenLiveTracking,
    required this.onReplaceFace,
    required this.onSignOut,
  });

  final EmployeeProfile? profile;
  final FaceStatus? face;
  final VoidCallback onOpenLiveTracking;
  final VoidCallback onReplaceFace;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final p = profile;
    final name = (p?.fullName?.trim().isNotEmpty ?? false)
        ? p!.fullName!.trim()
        : (p?.email ?? 'Employee');
    final initial = name.isNotEmpty ? name[0].toUpperCase() : '?';

    return Scaffold(
      backgroundColor: FtTheme.slate50,
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        children: [
          FtCard(
            child: Row(
              children: [
                CircleAvatar(
                  radius: 30,
                  backgroundColor: FtTheme.emeraldSoft,
                  child: Text(
                    initial,
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.w800,
                      color: FtTheme.emeraldDark,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(name,
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700)),
                      if ((p?.employeeCode ?? '').isNotEmpty)
                        Text(
                          'Employee ID · ${p!.employeeCode}',
                          style: const TextStyle(color: FtTheme.slate700),
                        ),
                      if ((p?.email ?? '').isNotEmpty)
                        Text(p!.email,
                            style: const TextStyle(color: FtTheme.slate700)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          FtCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Row(
                        children: [
                          Icon(
                            Icons.face_retouching_natural,
                            color: FtTheme.emeraldDark,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Face registration',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                    ),
                    FtStatusChip(
                      label: face == null
                          ? 'Unknown'
                          : face!.enrolled
                              ? 'Registered'
                              : 'Not registered',
                      ok: face?.enrolled == true,
                    ),
                  ],
                ),
                if (face == null)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                      'Status could not be loaded. Pull to refresh on the home screen.',
                      style: TextStyle(color: FtTheme.slate700),
                    ),
                  ),
                if (face?.enrolled == true) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: onReplaceFace,
                    icon: const Icon(Icons.face_retouching_natural),
                    label: const Text('Replace face registration'),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          FtCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Row(
                  children: [
                    Icon(Icons.location_on_outlined,
                        color: FtTheme.emeraldDark),
                    SizedBox(width: 8),
                    Text(
                      'Live tracking',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  (p?.locationSharing ?? true)
                      ? 'Location sharing is on during your shift.'
                      : 'Location sharing is off.',
                  style: const TextStyle(color: FtTheme.slate700),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: onOpenLiveTracking,
                  icon: const Icon(Icons.my_location),
                  label: const Text('Open live tracking'),
                ),
                const SizedBox(height: 6),
                OutlinedButton.icon(
                  onPressed: openAppSettings,
                  icon: const Icon(Icons.settings),
                  label: const Text('Camera / location permissions'),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Samsung phones: Settings > Apps > FieldTrack > Battery > Unrestricted, '
                  'so tracking is not stopped when the screen is off.',
                  style: TextStyle(
                      color: FtTheme.slate700, fontSize: 12.5, height: 1.35),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: onSignOut,
            icon: const Icon(Icons.logout),
            label: const Text('Sign out'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFB42318),
              side: const BorderSide(color: Color(0xFFF1B6B2)),
            ),
          ),
        ],
      ),
    );
  }
}
