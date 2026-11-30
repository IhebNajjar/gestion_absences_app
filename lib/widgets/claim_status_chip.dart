import 'package:flutter/material.dart';

import '../models/reclamation.dart';
import '../theme/app_theme.dart';

class ClaimStatusChip extends StatelessWidget {
  final String status;
  final bool compact;

  const ClaimStatusChip({super.key, required this.status, this.compact = false});

  Color get _color {
    switch (status) {
      case 'validee':
        return AppColors.success;
      case 'rejetee':
        return AppColors.danger;
      case 'avis_enseignant':
        return AppColors.info;
      default:
        return AppColors.warning;
    }
  }

  String get _label {
    switch (status) {
      case 'validee':
        return 'Approved';
      case 'rejetee':
        return 'Rejected';
      case 'avis_enseignant':
        return 'Teacher review';
      default:
        return 'Pending';
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 7 : 9,
        vertical: compact ? 3 : 4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.09),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.22)),
      ),
      child: Text(
        _label,
        style: TextStyle(
          color: color,
          fontSize: compact ? 10 : 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class ClaimTimeline extends StatelessWidget {
  final Reclamation claim;

  const ClaimTimeline({super.key, required this.claim});

  @override
  Widget build(BuildContext context) {
    final steps = <_TimelineStep>[
      _TimelineStep(
        title: 'Submitted by student',
        subtitle: _format(claim.createdAt),
        done: true,
      ),
      _TimelineStep(
        title: 'Teacher review',
        subtitle: claim.avisEnseignant == null
            ? 'Waiting for the course teacher'
            : claim.avisEnseignant!,
        done: claim.avisEnseignant != null,
      ),
      _TimelineStep(
        title: 'Director decision',
        subtitle: claim.decisionDirecteur == null
            ? 'Final arbitration pending'
            : claim.decisionDirecteur!,
        done: claim.isResolved,
        isLast: true,
      ),
    ];

    return Column(
      children: steps,
    );
  }

  String _format(DateTime date) {
    final d = date;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} • ${two(d.hour)}:${two(d.minute)}';
  }
}

class _TimelineStep extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool done;
  final bool isLast;

  const _TimelineStep({
    required this.title,
    required this.subtitle,
    required this.done,
    this.isLast = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = done ? AppColors.success : AppColors.border;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: done ? AppColors.success : Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(
                    width: 2,
                    color: done ? AppColors.success.withValues(alpha: 0.35) : AppColors.border,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
