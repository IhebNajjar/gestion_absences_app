import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/audit_log.dart';
import '../../models/presence.dart';
import '../../models/reclamation.dart';
import '../../models/seance.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/audit_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/claim_provider.dart';
import '../../providers/timetable_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/claim_status_chip.dart';
import '../../widgets/evidence_viewer.dart';
import '../../widgets/seance_card.dart';
import '../../widgets/ui_kit.dart';
import '../../widgets/user_avatar.dart';

/// Teacher workspace: today's classes, pending self-declarations, corrections
/// and the shortcut to the course-owned claim desk.
class TeacherDashboardScreen extends StatefulWidget {
  final VoidCallback? onOpenClaims;
  final VoidCallback? onOpenTimetable;

  const TeacherDashboardScreen({
    super.key,
    this.onOpenClaims,
    this.onOpenTimetable,
  });

  @override
  State<TeacherDashboardScreen> createState() => _TeacherDashboardScreenState();
}

class _TeacherDashboardScreenState extends State<TeacherDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureData());
  }

  void _ensureData() {
    final auth = context.read<AuthProvider>();
    final attendance = context.read<AttendanceProvider>();
    final claims = context.read<ClaimProvider>();
    final user = auth.currentUser;
    if (user == null) return;
    if (attendance.teacherPresences.isEmpty) {
      attendance.loadPresencesForTeacher(user.id);
    }
    if (claims.reclamations.isEmpty) {
      claims.loadReclamations();
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final attendance = context.watch<AttendanceProvider>();
    final claims = context.watch<ClaimProvider>();
    final timetable = context.watch<TimetableProvider>();
    final audit = context.watch<AuditProvider>();
    final user = auth.currentUser;
    if (user == null) return const SizedBox.shrink();

    final pending = attendance.pendingDeclarations;
    final teacherClaims = claims.reclamations.where((c) => c.isPending).toList();
    final sessions = timetable.seances;
    final todaySessions = sessions.where((s) => s.isToday).toList();
    final openDeclarations = sessions.where((s) => s.autoDeclarationOuverte).length;
    final selectedLabel = DateFormat('EEEE, MMMM d').format(timetable.selectedDate);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1320),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                eyebrow: 'Teaching hub',
                title: 'Good day, ${user.firstName}',
                subtitle:
                    'Validate self-declarations, take roll call and keep every course record accurate.',
                actions: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.calendar_month_outlined, size: 16),
                    label: const Text('Open timetable'),
                    onPressed: widget.onOpenTimetable,
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.assignment_turned_in_outlined, size: 16),
                    label: Text('Claims desk (${teacherClaims.length})'),
                    onPressed: widget.onOpenClaims,
                  ),
                ],
              ),
              const SizedBox(height: 22),
              _TeacherMetrics(
                sessionsToday: todaySessions.length,
                pending: pending.length,
                openDeclarations: openDeclarations,
                claims: teacherClaims.length,
              ),
              const SizedBox(height: 20),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 1080;
                  final schedule = _ScheduleSection(
                    sessions: sessions,
                    selectedLabel: selectedLabel,
                    onOpenTimetable: widget.onOpenTimetable,
                  );
                  final sidebar = Column(
                    children: [
                      _PendingSection(
                        pending: pending,
                        onValidate: _validate,
                      ),
                      const SizedBox(height: 14),
                      _ClaimsShortcut(
                        claims: teacherClaims,
                        onOpenClaims: widget.onOpenClaims,
                      ),
                      const SizedBox(height: 14),
                      _RecentTeachingActivity(logs: audit.logs.take(6).toList()),
                    ],
                  );

                  if (!wide) {
                    return Column(
                      children: [
                        schedule,
                        const SizedBox(height: 16),
                        sidebar,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 2, child: schedule),
                      const SizedBox(width: 16),
                      SizedBox(width: 370, child: sidebar),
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

  Future<void> _validate(
    BuildContext context,
    Presence presence,
    String status,
  ) async {
    final auth = context.read<AuthProvider>();
    final attendance = context.read<AttendanceProvider>();
    final audit = context.read<AuditProvider>();
    final user = auth.currentUser;
    if (user == null) return;

    await attendance.validatePresence(
      presenceId: presence.id,
      status: status,
      validatorId: user.id,
      seanceId: presence.seanceId,
      studentId: presence.etudiantId,
    );

    final corrected = status != presence.status;
    final labels = {
      'present': 'present',
      'retard': 'late',
      'absent': 'absent',
      'justifie': 'excused',
    };
    audit.log(
      actor: user,
      action: corrected ? 'PRESENCE_CORRECTED' : 'PRESENCE_VALIDATED',
      description:
          '${corrected ? 'Corrected' : 'Validated'} ${presence.etudiantName ?? 'a student'}\'s '
          'self-declaration for ${presence.matiereLabel ?? 'a session'} as '
          '${labels[status] ?? status}.',
      category: 'attendance',
      targetTable: 'presences',
      targetId: presence.id,
    );

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.success,
        content: Text(
          '${presence.etudiantName ?? 'Student'} marked ${labels[status] ?? status}.',
        ),
      ),
    );
  }
}

class _TeacherMetrics extends StatelessWidget {
  final int sessionsToday;
  final int pending;
  final int openDeclarations;
  final int claims;

  const _TeacherMetrics({
    required this.sessionsToday,
    required this.pending,
    required this.openDeclarations,
    required this.claims,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 980
            ? 4
            : constraints.maxWidth >= 520
                ? 2
                : 1;
        const gap = 12.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        final tiles = [
          MetricTile(
            label: 'Sessions today',
            value: '$sessionsToday',
            hint: 'Across your courses',
            icon: Icons.event_available_outlined,
            color: AppColors.primary,
          ),
          MetricTile(
            label: 'Awaiting validation',
            value: '$pending',
            hint: 'Student self-declarations',
            icon: Icons.hourglass_top_rounded,
            color: pending == 0 ? AppColors.success : AppColors.warning,
          ),
          MetricTile(
            label: 'Open declarations',
            value: '$openDeclarations',
            hint: 'PIN check-in active',
            icon: Icons.qr_code_2_rounded,
            color: AppColors.info,
          ),
          MetricTile(
            label: 'Claims to review',
            value: '$claims',
            hint: 'Your course recommendations',
            icon: Icons.rate_review_outlined,
            color: claims == 0 ? AppColors.success : AppColors.danger,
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

class _ScheduleSection extends StatelessWidget {
  final List<Seance> sessions;
  final String selectedLabel;
  final VoidCallback? onOpenTimetable;

  const _ScheduleSection({
    required this.sessions,
    required this.selectedLabel,
    required this.onOpenTimetable,
  });

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Teaching schedule',
            subtitle: '$selectedLabel • take attendance directly from a session.',
            trailing: TextButton.icon(
              onPressed: onOpenTimetable,
              icon: const Icon(Icons.date_range_outlined, size: 15),
              label: const Text('Week view'),
            ),
          ),
          const SizedBox(height: 14),
          if (sessions.isEmpty)
            const EmptyState(
              icon: Icons.event_busy_outlined,
              title: 'No session on this day',
              message:
                  'Use the timetable to select another day and open its attendance sheet.',
            )
          else
            LayoutBuilder(
              builder: (context, constraints) {
                final columns = constraints.maxWidth >= 760 ? 2 : 1;
                const gap = 12.0;
                final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: sessions
                      .map(
                        (session) => SizedBox(
                          width: width,
                          child: SeanceCard(seance: session),
                        ),
                      )
                      .toList(),
                );
              },
            ),
        ],
      ),
    );
  }
}

class _PendingSection extends StatelessWidget {
  final List<Presence> pending;
  final Future<void> Function(BuildContext, Presence, String) onValidate;

  const _PendingSection({required this.pending, required this.onValidate});

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Self-declarations',
            subtitle: 'Confirm or correct before they reach the register.',
            trailing: InfoPill(
              label: '${pending.length} waiting',
              color: pending.isEmpty ? AppColors.success : AppColors.warning,
            ),
          ),
          const SizedBox(height: 13),
          if (pending.isEmpty)
            const EmptyState(
              icon: Icons.task_alt,
              title: 'Everything is validated',
              message: 'New student declarations will appear here instantly.',
            )
          else
            ...pending.take(5).map(
                  (presence) => _PendingRow(
                    presence: presence,
                    onValidate: (status) => onValidate(context, presence, status),
                  ),
                ),
        ],
      ),
    );
  }
}

class _PendingRow extends StatelessWidget {
  final Presence presence;
  final ValueChanged<String> onValidate;

  const _PendingRow({required this.presence, required this.onValidate});

  @override
  Widget build(BuildContext context) {
    final date = presence.seanceDate ?? presence.declaredAt;
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFD),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              UserAvatar(name: presence.etudiantName ?? 'Student', radius: 16),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      presence.etudiantName ?? 'Student',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${presence.matiereLabel ?? 'Course'} • '
                      '${DateFormat('MMM d').format(date)} at '
                      '${presence.heureDebut ?? '—'}',
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const InfoPill(
                label: 'Self-declared',
                color: AppColors.info,
                icon: Icons.person_outline,
              ),
            ],
          ),
          const SizedBox(height: 9),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    foregroundColor: AppColors.success,
                  ),
                  onPressed: () => onValidate('present'),
                  icon: const Icon(Icons.check, size: 14),
                  label: const Text('Validate'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    foregroundColor: AppColors.warning,
                  ),
                  onPressed: () => onValidate('retard'),
                  icon: const Icon(Icons.schedule, size: 14),
                  label: const Text('Late'),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    foregroundColor: AppColors.danger,
                  ),
                  onPressed: () => onValidate('absent'),
                  icon: const Icon(Icons.close, size: 14),
                  label: const Text('Absent'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ClaimsShortcut extends StatelessWidget {
  final List<Reclamation> claims;
  final VoidCallback? onOpenClaims;

  const _ClaimsShortcut({required this.claims, required this.onOpenClaims});

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Claims desk',
            subtitle: 'Your preliminary recommendation guides the director.',
            trailing: InfoPill(
              label: '${claims.length} pending',
              color: claims.isEmpty ? AppColors.success : AppColors.warning,
            ),
          ),
          const SizedBox(height: 12),
          if (claims.isEmpty)
            const Text(
              'No student claim is waiting for your review.',
              style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
            )
          else
            ...claims.take(3).map(
                  (claim) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFD),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            UserAvatar(name: claim.etudiantName ?? 'Student', radius: 14),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    claim.etudiantName ?? 'Student',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    claim.matiereLabel ?? 'Course',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 9.5,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ClaimStatusChip(status: claim.status),
                          ],
                        ),
                        if (claim.pieceJointeUrl != null && claim.pieceJointeUrl!.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          EvidenceAttachmentTile(claim: claim, compact: true),
                        ],
                      ],
                    ),
                  ),
                ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onOpenClaims,
              icon: const Icon(Icons.rate_review_outlined, size: 16),
              label: const Text('Open claims desk'),
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentTeachingActivity extends StatelessWidget {
  final List<AuditLog> logs;

  const _RecentTeachingActivity({required this.logs});

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Recent activity',
            subtitle: 'Traceable actions from your workspace.',
          ),
          const SizedBox(height: 12),
          if (logs.isEmpty)
            const Text(
              'Activity will be listed here as you validate attendance.',
              style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
            )
          else
            ...logs.map(
              (log) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      margin: const EdgeInsets.only(top: 4),
                      width: 6,
                      height: 6,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            log.description,
                            style: const TextStyle(
                              fontSize: 10.5,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${log.actorName} • '
                            '${DateFormat('MMM d, HH:mm').format(log.createdAt)}',
                            style: const TextStyle(
                              fontSize: 9,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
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
