import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/presence.dart';
import '../../models/reclamation.dart';
import '../../models/seance.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/claim_provider.dart';
import '../../providers/timetable_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/attendance_badge.dart';
import '../../widgets/claim_status_chip.dart';
import '../../widgets/evidence_viewer.dart';
import '../../widgets/ui_kit.dart';
import '../../widgets/user_avatar.dart';
import 'claim_form_dialog.dart';

class StudentDashboardScreen extends StatefulWidget {
  final VoidCallback? onOpenClaims;
  final VoidCallback? onOpenTimetable;

  const StudentDashboardScreen({
    super.key,
    this.onOpenClaims,
    this.onOpenTimetable,
  });

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = context.read<AuthProvider>();
      final attendance = context.read<AttendanceProvider>();
      final user = auth.currentUser;
      if (user != null && attendance.studentPresences.isEmpty) {
        attendance.loadPresencesForStudent(user.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final attendance = context.watch<AttendanceProvider>();
    final claims = context.watch<ClaimProvider>();
    final timetable = context.watch<TimetableProvider>();
    final user = auth.currentUser;
    if (user == null) return const SizedBox.shrink();

    final atRisk = attendance.totalAbsent >= 3;
    final openSessions = timetable.seances
        .where((s) => s.autoDeclarationOuverte && !s.isFinished)
        .toList();

    final history = List.of(attendance.studentPresences)
      ..sort((a, b) => b.declaredAt.compareTo(a.declaredAt));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1320),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                eyebrow: 'Student workspace',
                title: 'Welcome back, ${user.fullName.split(' ').first}',
                subtitle:
                    'Track your attendance, declare your presence and follow every claim in real time.',
                actions: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_month_outlined, size: 16),
                    label: const Text('Open timetable'),
                    onPressed: widget.onOpenTimetable,
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.campaign_outlined, size: 16),
                    label: const Text('New claim'),
                    onPressed: () => _openClaim(context, null),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              _ProfileHero(
                name: user.fullName,
                email: user.email,
                studentNumber: user.id.replaceAll('-', '').substring(user.id.replaceAll('-', '').length - 5),
                rate: attendance.attendanceRate,
                atRisk: atRisk,
                absences: attendance.totalAbsent,
              ),
              if (atRisk) ...[
                const SizedBox(height: 14),
                _RiskBanner(absences: attendance.totalAbsent),
              ],
              const SizedBox(height: 14),
              _StatsGrid(attendance: attendance),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 1040;
                  final main = _AttendanceHistory(
                    history: history,
                    claims: claims.reclamations,
                    onOpenClaims: widget.onOpenClaims,
                    onClaim: (presence) => _openClaim(context, presence),
                  );
                  final side = _StudentSidebar(
                    attendance: attendance,
                    openSessions: openSessions,
                    onOpenTimetable: widget.onOpenTimetable,
                    onOpenClaims: widget.onOpenClaims,
                    onClaim: () => _openClaim(context, null),
                  );
                  if (!wide) {
                    return Column(
                      children: [
                        main,
                        const SizedBox(height: 16),
                        side,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 2, child: main),
                      const SizedBox(width: 16),
                      SizedBox(width: 350, child: side),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openClaim(BuildContext context, Presence? presence) async {
    final auth = context.read<AuthProvider>();
    final attendance = context.read<AttendanceProvider>();
    final user = auth.currentUser;
    if (user == null) return;

    final absences = presence != null
        ? [presence]
        : attendance.absenceRecords;
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => ClaimFormDialog(
        student: user,
        absences: absences,
        initialPresence: presence,
      ),
    );
    if (result == true && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text('Claim submitted. The teacher and director were notified.'),
        ),
      );
    }
  }
}

class _ProfileHero extends StatelessWidget {
  final String name;
  final String email;
  final String studentNumber;
  final double rate;
  final bool atRisk;
  final int absences;

  const _ProfileHero({
    required this.name,
    required this.email,
    required this.studentNumber,
    required this.rate,
    required this.atRisk,
    required this.absences,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary, Color(0xFF3657B7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 680;
          final profile = Row(
            children: [
              UserAvatar(
                name: name,
                radius: 30,
                background: Colors.white.withValues(alpha: 0.14),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$email  •  DSI 3.1 — Computer Science',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.72),
                        fontSize: 11.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 7,
                      runSpacing: 6,
                      children: [
                        _heroPill('Student ID • $studentNumber'),
                        _heroPill(atRisk ? 'At-risk status' : 'Good standing'),
                        _heroPill('$absences unjustified absence${absences == 1 ? '' : 's'}'),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );

          final ring = SizedBox(
            width: 104,
            height: 104,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 92,
                  height: 92,
                  child: CircularProgressIndicator(
                    value: (rate / 100).clamp(0, 1),
                    strokeWidth: 8,
                    backgroundColor: Colors.white.withValues(alpha: 0.16),
                    valueColor: AlwaysStoppedAnimation(
                      atRisk ? const Color(0xFFFF8A80) : AppColors.accent,
                    ),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${rate.toStringAsFixed(0)}%',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Text(
                      'attendance',
                      style: TextStyle(color: Colors.white60, fontSize: 9),
                    ),
                  ],
                ),
              ],
            ),
          );

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                profile,
                const SizedBox(height: 18),
                Row(
                  children: [
                    ring,
                    const SizedBox(width: 18),
                    const Expanded(
                      child: Text(
                        'Target: stay above 80% attendance and below 3 unjustified absences per course.',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          height: 1.45,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            );
          }

          return Row(
            children: [
              Expanded(child: profile),
              const SizedBox(width: 20),
              ring,
            ],
          );
        },
      ),
    );
  }

  Widget _heroPill(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 9.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _RiskBanner extends StatelessWidget {
  final int absences;

  const _RiskBanner({required this.absences});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.danger.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.danger.withValues(alpha: 0.2)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.warning_amber_rounded,
              color: AppColors.danger, size: 22),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Elimination threshold reached',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.danger,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'You have $absences unjustified absences. Submit a claim with supporting evidence before the 48-hour window closes.',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textPrimary,
                    height: 1.4,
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

class _StatsGrid extends StatelessWidget {
  final AttendanceProvider attendance;

  const _StatsGrid({required this.attendance});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 4
            : constraints.maxWidth >= 520
                ? 2
                : 1;
        const gap = 12.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        final tiles = [
          MetricTile(
            label: 'Attendance rate',
            value: '${attendance.attendanceRate.toStringAsFixed(1)}%',
            hint: 'Target above 80%',
            icon: Icons.pie_chart_outline,
            color: attendance.attendanceRate >= 80
                ? AppColors.success
                : AppColors.warning,
          ),
          MetricTile(
            label: 'Unjustified absences',
            value: '${attendance.totalAbsent}',
            hint: 'Institution limit: 3',
            icon: Icons.cancel_outlined,
            color: attendance.totalAbsent >= 3
                ? AppColors.danger
                : AppColors.primary,
          ),
          MetricTile(
            label: 'Late arrivals',
            value: '${attendance.totalLate}',
            hint: 'Arrivals after roll call',
            icon: Icons.schedule_outlined,
            color: AppColors.warning,
          ),
          MetricTile(
            label: 'Excused absences',
            value: '${attendance.totalExcused}',
            hint: 'Approved by the director',
            icon: Icons.verified_outlined,
            color: AppColors.info,
          ),
        ];
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: tiles
              .map((tile) => SizedBox(width: width, child: tile))
              .toList(),
        );
      },
    );
  }
}

class _AttendanceHistory extends StatelessWidget {
  final List<Presence> history;
  final List<Reclamation> claims;
  final VoidCallback? onOpenClaims;
  final ValueChanged<Presence> onClaim;

  const _AttendanceHistory({
    required this.history,
    required this.claims,
    required this.onOpenClaims,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Attendance history',
            subtitle:
                'Every recorded session, with its declaration source and claim status.',
            trailing: TextButton(
              onPressed: onOpenClaims,
              child: const Text('All claims'),
            ),
          ),
          const SizedBox(height: 14),
          if (history.isEmpty)
            const EmptyState(
              icon: Icons.history_toggle_off,
              title: 'No attendance records yet',
              message:
                  'Your attendance will appear here as soon as a teacher validates a session.',
            )
          else
            ...history.map((presence) {
              Reclamation? claim;
              for (final item in claims) {
                if (item.presenceId == presence.id) {
                  claim = item;
                  break;
                }
              }
              return _HistoryTile(
                presence: presence,
                claim: claim,
                onClaim: () => onClaim(presence),
                onOpenClaims: onOpenClaims,
              );
            }),
        ],
      ),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final Presence presence;
  final Reclamation? claim;
  final VoidCallback onClaim;
  final VoidCallback? onOpenClaims;

  const _HistoryTile({
    required this.presence,
    required this.claim,
    required this.onClaim,
    required this.onOpenClaims,
  });

  @override
  Widget build(BuildContext context) {
    final date = presence.seanceDate ?? presence.declaredAt;
    final color = presence.isAttended
        ? (presence.isExcused ? AppColors.info : AppColors.success)
        : AppColors.danger;
    final icon = presence.isPresent
        ? Icons.check_circle_outline
        : presence.isLate
            ? Icons.access_time
            : presence.isExcused
                ? Icons.verified_outlined
                : Icons.cancel_outlined;

    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        presence.matiereLabel ?? 'Course session',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    AttendanceBadge(status: presence.status),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${DateFormat('EEE, MMM d, yyyy').format(date)} • '
                  '${presence.heureDebut ?? '—'} – ${presence.heureFin ?? '—'} • '
                  '${presence.salle ?? 'Room'}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 7,
                  runSpacing: 5,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    InfoPill(
                      label: presence.declarationLabel,
                      color: presence.isSelfDeclared
                          ? AppColors.info
                          : AppColors.textSecondary,
                      icon: presence.isSelfDeclared
                          ? Icons.person_outline
                          : Icons.co_present_outlined,
                    ),
                    if (presence.isPendingValidation)
                      const InfoPill(
                        label: 'Awaiting validation',
                        color: AppColors.warning,
                        icon: Icons.hourglass_top,
                      ),
                    if (claim != null) ...[
                      ClaimStatusChip(status: claim!.status),
                    ] else if (presence.isAbsent)
                      TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: const Size(0, 28),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: onClaim,
                        icon: const Icon(Icons.campaign_outlined, size: 14),
                        label: const Text('Contest'),
                      ),
                  ],
                ),
                if (claim != null && claim!.pieceJointeUrl != null && claim!.pieceJointeUrl!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  EvidenceAttachmentTile(claim: claim!, compact: true),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentSidebar extends StatelessWidget {
  final AttendanceProvider attendance;
  final List<Seance> openSessions;
  final VoidCallback? onOpenTimetable;
  final VoidCallback? onOpenClaims;
  final VoidCallback onClaim;

  const _StudentSidebar({
    required this.attendance,
    required this.openSessions,
    required this.onOpenTimetable,
    required this.onOpenClaims,
    required this.onClaim,
  });

  @override
  Widget build(BuildContext context) {
    final courseMap = <String, List<Presence>>{};
    for (final presence in attendance.studentPresences) {
      final key = presence.matiereLabel ?? 'Other';
      courseMap.putIfAbsent(key, () => []).add(presence);
    }

    return Column(
      children: [
        ContentCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(title: 'Quick actions'),
              const SizedBox(height: 13),
              if (openSessions.isNotEmpty) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.success.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.success.withValues(alpha: 0.16),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Self-declaration is open for ${openSessions.length} session${openSessions.length == 1 ? '' : 's'} today.',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 9),
              ],
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.how_to_reg, size: 16),
                  label: const Text('Declare my attendance'),
                  onPressed: onOpenTimetable,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.campaign_outlined, size: 16),
                  label: const Text('Contest an absence'),
                  onPressed: onClaim,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: TextButton.icon(
                  icon: const Icon(Icons.fact_check_outlined, size: 16),
                  label: const Text('Follow my claims'),
                  onPressed: onOpenClaims,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ContentCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader(
                title: 'Attendance by course',
                subtitle: 'Attended sessions over recorded sessions.',
              ),
              const SizedBox(height: 14),
              if (courseMap.isEmpty)
                const Text(
                  'Course breakdown will appear after your first validated session.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                    height: 1.4,
                  ),
                )
              else
                ...courseMap.entries.map((entry) {
                  final records = entry.value;
                  final attended = records.where((p) => p.isAttended).length;
                  final rate =
                      records.isEmpty ? 100.0 : attended / records.length * 100;
                  final color = rate >= 80
                      ? AppColors.success
                      : rate >= 60
                          ? AppColors.warning
                          : AppColors.danger;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                entry.key,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${rate.toStringAsFixed(0)}%',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: color,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 5),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: (rate / 100).clamp(0, 1),
                            minHeight: 5,
                            backgroundColor: const Color(0xFFEDF1F8),
                            valueColor: AlwaysStoppedAnimation(color),
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$attended of ${records.length} sessions attended',
                          style: const TextStyle(
                            fontSize: 9.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }
}
