import 'package:flutter/material.dart';

class AttendanceBadge extends StatelessWidget {
  final String status;

  const AttendanceBadge({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    String label;
    IconData icon;

    switch (status.toLowerCase()) {
      case 'present':
        bg = Colors.green.shade50;
        fg = Colors.green.shade800;
        label = 'Présent';
        icon = Icons.check_circle_outline;
        break;
      case 'absent':
        bg = Colors.red.shade50;
        fg = Colors.red.shade800;
        label = 'Absent';
        icon = Icons.cancel_outlined;
        break;
      case 'retard':
        bg = Colors.orange.shade50;
        fg = Colors.orange.shade800;
        label = 'En retard';
        icon = Icons.access_time;
        break;
      case 'justifie':
        bg = Colors.blue.shade50;
        fg = Colors.blue.shade800;
        label = 'Justifié';
        icon = Icons.verified_user_outlined;
        break;
      default:
        bg = Colors.grey.shade100;
        fg = Colors.grey.shade700;
        label = status;
        icon = Icons.help_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: fg,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
