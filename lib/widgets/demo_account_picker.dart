import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../models/user_profile.dart';
import '../theme/app_theme.dart';
import 'user_avatar.dart';

/// Opens the directory of seeded demo profiles and returns the chosen account.
Future<UserProfile?> showDemoAccountPicker(BuildContext context) {
  return showDialog<UserProfile>(
    context: context,
    builder: (_) => const _DemoAccountPicker(),
  );
}

/// Full directory of the seeded demo profiles.
///
/// The login screen keeps three shortcut tiles for the main presentation flow;
/// this picker exposes every account so each student history and claim can be
/// inspected without leaving the app.
class _DemoAccountPicker extends StatelessWidget {
  const _DemoAccountPicker();

  @override
  Widget build(BuildContext context) {
    final groups = <_AccountGroup>[
      _AccountGroup(
        title: 'Directorate',
        profiles: DemoData.profiles.where((p) => p.isDirector).toList(),
      ),
      _AccountGroup(
        title: 'Teaching staff',
        profiles: DemoData.profiles.where((p) => p.isTeacher).toList(),
      ),
      _AccountGroup(
        title: 'Students — DSI 3.1',
        profiles: DemoData.students,
      ),
    ];

    return AlertDialog(
      insetPadding: const EdgeInsets.all(20),
      titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
      contentPadding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      actionsPadding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
      title: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Demo accounts',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 3),
                Text(
                  'Every profile is one click away. Any password works.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${DemoData.profiles.length} profiles',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 460,
        height: 430,
        child: ListView(
          children: [
            for (final group in groups) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 6),
                child: Text(
                  group.title.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              for (final profile in group.profiles)
                ListTile(
                  dense: true,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  leading: UserAvatar(name: profile.fullName, radius: 17),
                  title: Text(
                    profile.fullName,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${profile.email}  •  ${_roleLabel(profile.role)}',
                    style: const TextStyle(fontSize: 10),
                  ),
                  trailing: const Icon(
                    Icons.login,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  onTap: () => Navigator.of(context).pop(profile),
                ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  static String _roleLabel(String role) {
    switch (role) {
      case 'enseignant':
        return 'Teacher';
      case 'directeur':
        return 'Director';
      default:
        return 'Student';
    }
  }
}

class _AccountGroup {
  final String title;
  final List<UserProfile> profiles;

  const _AccountGroup({required this.title, required this.profiles});
}
