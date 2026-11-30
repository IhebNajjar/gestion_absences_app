import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/audit_log.dart';
import '../../models/presence.dart';
import '../../models/reclamation.dart';
import '../../providers/audit_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/claim_provider.dart';
import '../../providers/supervision_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/attendance_badge.dart';
import '../../widgets/claim_status_chip.dart';
import '../../widgets/ui_kit.dart';
import '../../widgets/user_avatar.dart';

/// Institution-wide supervision centre for the director.
///
/// It combines computed indicators, the final arbitration queue and the
/// institutional rulebook with the live audit trail.
class DirectorDashboardScreen extends StatefulWidget {
  const DirectorDashboardScreen({super.key});

  @override
  State<DirectorDashboardScreen> createState() => _DirectorDashboardScreenState();
}

class _DirectorDashboardScreenState extends State<DirectorDashboardScreen> {
  int _tab = 0;
  String _auditFilter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureData());
  }

  void _ensureData() {
    final supervision = context.read<SupervisionProvider>();
    final claims = context.read<ClaimProvider>();
    final audit = context.read<AuditProvider>();
    if (supervision.presences.isEmpty) supervision.loadAll();
    if (claims.reclamations.isEmpty) claims.loadReclamations();
    if (audit.logs.isEmpty) audit.loadAuditLogs();
  }

  void _refresh() {
    context.read<SupervisionProvider>().loadAll();
    context.read<ClaimProvider>().loadReclamations();
    context.read<AuditProvider>().loadAuditLogs();
  }

  @override
  Widget build(BuildContext context) {
    final supervision = context.watch<SupervisionProvider>();
    final claims = context.watch<ClaimProvider>();
    final audit = context.watch<AuditProvider>();
    final pending = claims.reclamations.where((c) => c.isAwaitingDirector).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1320),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                eyebrow: 'Directorate supervision',
                title: 'Institution attendance control',
                subtitle:
                    'Global indicators, final arbitration and a complete audit of every decision.',
                actions: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Refresh data'),
                    onPressed: _refresh,
                  ),
                  ElevatedButton.icon(
                    icon: const Icon(Icons.gavel_outlined, size: 16),
                    label: Text('Arbitrate (${pending.length})'),
                    onPressed: () => setState(() => _tab = 1),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              _ResponsiveMetrics(
                tiles: [
                  MetricTile(
                    label: 'Global attendance',
                    value: '${supervision.attendanceRate.toStringAsFixed(1)}%',
                    hint: 'Present, late and excused',
                    icon: Icons.pie_chart_outline,
                    color: supervision.attendanceRate >= 80
                        ? AppColors.success
                        : AppColors.warning,
                  ),
                  MetricTile(
                    label: 'At-risk students',
                    value: '${supervision.atRiskCount}',
                    hint: '3+ unjustified absences',
                    icon: Icons.warning_amber_rounded,
                    color: supervision.atRiskCount == 0
                        ? AppColors.success
                        : AppColors.danger,
                  ),
                  MetricTile(
                    label: 'Final arbitrations',
                    value: '${pending.length}',
                    hint: 'Claims awaiting a decision',
                    icon: Icons.gavel_outlined,
                    color: pending.isEmpty ? AppColors.success : AppColors.warning,
                  ),
                  MetricTile(
                    label: 'Sessions this week',
                    value: '${supervision.sessionsThisWeek}',
                    hint: '${supervision.totalStudents} students tracked',
                    icon: Icons.calendar_month_outlined,
                    color: AppColors.info,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _DirectorTabs(
                index: _tab,
                pendingCount: pending.length,
                onChanged: (value) => setState(() => _tab = value),
              ),
              const SizedBox(height: 16),
              if (supervision.isLoading &&
                  supervision.presences.isEmpty &&
                  _tab == 0)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 70),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: switch (_tab) {
                    0 => _OverviewTab(
                        key: const ValueKey('overview'),
                        supervision: supervision,
                      ),
                    1 => _ArbitrationTab(
                        key: const ValueKey('arbitration'),
                        claims: pending,
                        onDecide: _decide,
                      ),
                    _ => _RulesAuditTab(
                        key: const ValueKey('rules'),
                        supervision: supervision,
                        audit: audit,
                        filter: _auditFilter,
                        onFilter: (value) => setState(() => _auditFilter = value),
                      ),
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _decide(
    BuildContext context,
    Reclamation claim,
    bool approve,
  ) async {
    final auth = context.read<AuthProvider>();
    final claims = context.read<ClaimProvider>();
    final audit = context.read<AuditProvider>();
    final supervision = context.read<SupervisionProvider>();
    final user = auth.currentUser;
    if (user == null) return;

    final controller = TextEditingController(
      text: approve
          ? 'Approved: the absence is converted to excused in accordance with the institution attendance policy.'
          : 'Rejected: the evidence does not meet the institution justification requirements.',
    );

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(approve ? 'Approve this claim?' : 'Reject this claim?'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 470),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${claim.etudiantName ?? 'Student'} • '
                '${claim.matiereLabel ?? 'Course'}\n'
                'This decision is final and recorded in the audit trail.'
                '${approve ? ' The linked absence becomes excused.' : ' The absence remains unjustified.'}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                maxLines: 3,
                decoration: const InputDecoration(labelText: 'Decision note'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: approve ? AppColors.success : AppColors.danger,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(approve ? 'Approve and excuse' : 'Reject claim'),
          ),
        ],
      ),
    );

    if (confirmed != true) {
      controller.dispose();
      return;
    }
    final decision = controller.text.trim();
    controller.dispose();

    await claims.arbitrateClaim(
      claimId: claim.id,
      isAccepted: approve,
      decision: decision,
      directorId: user.id,
    );
    await supervision.loadAll();
    audit.log(
      actor: user,
      action: 'DIRECTOR_DECISION',
      description:
          '${approve ? 'Approved' : 'Rejected'} ${claim.etudiantName ?? 'a student'}\'s '
          'claim for ${claim.matiereLabel ?? 'a course'}.'
          '${approve ? ' The absence was converted to excused.' : ''}',
      category: 'claims',
      targetTable: 'reclamations',
      targetId: claim.id,
    );

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: approve ? AppColors.success : AppColors.danger,
        content: Text(
          approve
              ? 'Claim approved. The absence is now excused.'
              : 'Claim rejected. The decision is auditable.',
        ),
      ),
    );
  }
}

class _DirectorTabs extends StatelessWidget {
  final int index;
  final int pendingCount;
  final ValueChanged<int> onChanged;

  const _DirectorTabs({
    required this.index,
    required this.pendingCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tabs = [
      (Icons.insights_outlined, 'Overview'),
      (Icons.gavel_outlined, 'Arbitration ($pendingCount)'),
      (Icons.policy_outlined, 'Rules & audit'),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF1F8),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(tabs.length, (i) {
          final selected = index == i;
          return Padding(
            padding: const EdgeInsets.only(right: 4),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
                decoration: BoxDecoration(
                  color: selected ? Colors.white : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: selected
                      ? [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      tabs[i].$1,
                      size: 14,
                      color: selected ? AppColors.primary : AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      tabs[i].$2,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight:
                            selected ? FontWeight.w800 : FontWeight.w500,
                        color:
                            selected ? AppColors.primary : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _OverviewTab extends StatelessWidget {
  final SupervisionProvider supervision;

  const _OverviewTab({super.key, required this.supervision});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 1000;
            final composition = _AttendanceComposition(
              present: supervision.presentCount,
              late: supervision.lateCount,
              excused: supervision.excusedCount,
              absent: supervision.absentCount,
              rate: supervision.attendanceRate,
            );
            final courses = _CoursePerformance(stats: supervision.courseStats);
            if (!wide) {
              return Column(
                children: [
                  composition,
                  const SizedBox(height: 14),
                  courses,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 4, child: composition),
                const SizedBox(width: 14),
                Expanded(flex: 5, child: courses),
              ],
            );
          },
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 1000;
            final risk = _AtRiskList(risks: supervision.atRiskStudents);
            final activity = _RecentActivity(
              presences: supervision.recentActivity,
            );
            if (!wide) {
              return Column(
                children: [
                  risk,
                  const SizedBox(height: 14),
                  activity,
                ],
              );
            }
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 3, child: risk),
                const SizedBox(width: 14),
                Expanded(flex: 2, child: activity),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _AttendanceComposition extends StatelessWidget {
  final int present;
  final int late;
  final int excused;
  final int absent;
  final double rate;

  const _AttendanceComposition({
    required this.present,
    required this.late,
    required this.excused,
    required this.absent,
    required this.rate,
  });

  @override
  Widget build(BuildContext context) {
    final total = present + late + excused + absent;
    return ContentCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Attendance composition',
            subtitle: 'Every recorded presence across the institution.',
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${rate.toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  height: 1,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(width: 8),
              const Padding(
                padding: EdgeInsets.only(bottom: 3),
                child: Text(
                  'global attendance',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const Spacer(),
              InfoPill(
                label: '$total records',
                color: AppColors.textSecondary,
                icon: Icons.dataset_outlined,
              ),
            ],
          ),
          const SizedBox(height: 14),
          ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: SizedBox(
              height: 14,
              child: Row(
                children: [
                  _segment(present, total, AppColors.success),
                  _segment(late, total, AppColors.warning),
                  _segment(excused, total, AppColors.info),
                  _segment(absent, total, AppColors.danger),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: [
              _legend('Present', present, AppColors.success),
              _legend('Late', late, AppColors.warning),
              _legend('Excused', excused, AppColors.info),
              _legend('Unjustified', absent, AppColors.danger),
            ],
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.04),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb_outline, size: 17, color: AppColors.primary),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Late arrivals count as attended but are monitored separately. '
                    'Only unjustified absences trigger the elimination threshold.',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                      height: 1.4,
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

  Widget _segment(int value, int total, Color color) {
    if (total == 0 || value == 0) return const SizedBox.shrink();
    return Expanded(
      flex: value,
      child: Container(color: color),
    );
  }

  Widget _legend(String label, int value, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          '$label $value',
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _CoursePerformance extends StatelessWidget {
  final List<CourseStat> stats;

  const _CoursePerformance({required this.stats});

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Course performance',
            subtitle: 'Attended sessions over recorded sessions.',
          ),
          const SizedBox(height: 14),
          if (stats.isEmpty)
            const Text(
              'Course indicators will appear after the first validated sessions.',
              style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
            )
          else
            ...stats.map((stat) {
              final color = stat.rate >= 80
                  ? AppColors.success
                  : stat.rate >= 60
                      ? AppColors.warning
                      : AppColors.danger;
              return Padding(
                padding: const EdgeInsets.only(bottom: 13),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.07),
                            borderRadius: BorderRadius.circular(5),
                          ),
                          child: Text(
                            stat.matiere.code,
                            style: const TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            stat.matiere.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        Text(
                          '${stat.rate.toStringAsFixed(0)}%',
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
                        value: (stat.rate / 100).clamp(0, 1),
                        minHeight: 5,
                        backgroundColor: const Color(0xFFEDF1F8),
                        valueColor: AlwaysStoppedAnimation(color),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${stat.attended} attended • ${stat.absent} unjustified • '
                      'cap ${stat.matiere.maxAbsencesAllowed}',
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
    );
  }
}

class _AtRiskList extends StatelessWidget {
  final List<StudentRisk> risks;

  const _AtRiskList({required this.risks});

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Elimination watchlist',
            subtitle: 'Students crossing an institutional absence threshold.',
            trailing: InfoPill(
              label: '${risks.length} flagged',
              color: risks.isEmpty ? AppColors.success : AppColors.danger,
            ),
          ),
          const SizedBox(height: 14),
          if (risks.isEmpty)
            const EmptyState(
              icon: Icons.verified_outlined,
              title: 'No student at risk',
              message:
                  'Every student is currently below the institutional elimination threshold.',
            )
          else
            ...risks.map(
              (risk) => Container(
                margin: const EdgeInsets.only(bottom: 9),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.035),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: AppColors.danger.withValues(alpha: 0.16),
                  ),
                ),
                child: Row(
                  children: [
                    UserAvatar(name: risk.student.fullName, radius: 17),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            risk.student.fullName,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${risk.totalAbsences} unjustified • '
                            '${risk.rate.toStringAsFixed(0)}% attendance'
                            '${risk.flaggedCourses.isEmpty ? '' : ' • ${risk.flaggedCourses.join(', ')}'}',
                            style: const TextStyle(
                              fontSize: 10,
                              color: AppColors.textSecondary,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const InfoPill(
                      label: 'Threshold',
                      color: AppColors.danger,
                      icon: Icons.warning_amber_rounded,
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

class _RecentActivity extends StatelessWidget {
  final List<Presence> presences;

  const _RecentActivity({required this.presences});

  @override
  Widget build(BuildContext context) {
    return ContentCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Live attendance feed',
            subtitle: 'Latest records across all courses.',
          ),
          const SizedBox(height: 12),
          if (presences.isEmpty)
            const Text(
              'Attendance activity will appear here in real time.',
              style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
            )
          else
            ...presences.take(8).map((presence) {
              final date = presence.seanceDate ?? presence.declaredAt;
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            presence.etudiantName ?? 'Student',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            '${presence.matiereLabel ?? 'Course'} • '
                            '${DateFormat('MMM d, HH:mm').format(date)}',
                            style: const TextStyle(
                              fontSize: 9.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AttendanceBadge(status: presence.status),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _ArbitrationTab extends StatelessWidget {
  final List<Reclamation> claims;
  final Future<void> Function(BuildContext, Reclamation, bool) onDecide;

  const _ArbitrationTab({
    super.key,
    required this.claims,
    required this.onDecide,
  });

  @override
  Widget build(BuildContext context) {
    if (claims.isEmpty) {
      return ContentCard(
        padding: const EdgeInsets.all(20),
        child: const EmptyState(
          icon: Icons.done_all,
          title: 'No claim awaiting arbitration',
          message:
              'Every submitted claim has received a final decision. New disputes will appear here.',
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.warning.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.warning.withValues(alpha: 0.18)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.gavel_outlined, color: AppColors.warning, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${claims.length} claim${claims.length == 1 ? '' : 's'} require a final decision. '
                  'Weigh the evidence, the teacher recommendation and institutional rules before deciding.',
                  style: const TextStyle(fontSize: 11.5, height: 1.45),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ...claims.map(
          (claim) => _ArbitrationCard(
            claim: claim,
            onDecide: (approve) => onDecide(context, claim, approve),
          ),
        ),
      ],
    );
  }
}

class _ArbitrationCard extends StatelessWidget {
  final Reclamation claim;
  final ValueChanged<bool> onDecide;

  const _ArbitrationCard({required this.claim, required this.onDecide});

  @override
  Widget build(BuildContext context) {
    final date = claim.dateSeance ?? claim.createdAt;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                UserAvatar(name: claim.etudiantName ?? 'Student', radius: 19),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        claim.etudiantName ?? 'Student',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${claim.matiereLabel ?? 'Course'} • '
                        '${DateFormat('MMM d, yyyy').format(date)} • '
                        'submitted ${DateFormat('MMM d, HH:mm').format(claim.createdAt)}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                ClaimStatusChip(status: claim.status),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFD),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                claim.motif,
                style: const TextStyle(fontSize: 12, height: 1.45),
              ),
            ),
            const SizedBox(height: 9),
            Wrap(
              spacing: 7,
              runSpacing: 6,
              children: [
                if (claim.pieceJointeUrl != null)
                  const InfoPill(
                    label: 'Evidence attached',
                    color: AppColors.info,
                    icon: Icons.attach_file,
                  ),
                InfoPill(
                  label: claim.avisEnseignant == null
                      ? 'No teacher recommendation yet'
                      : 'Teacher recommendation available',
                  color: claim.avisEnseignant == null
                      ? AppColors.warning
                      : AppColors.success,
                  icon: Icons.rate_review_outlined,
                ),
              ],
            ),
            if (claim.avisEnseignant != null) ...[
              const SizedBox(height: 10),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.info.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: AppColors.info.withValues(alpha: 0.15)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.rate_review_outlined,
                        size: 15, color: AppColors.info),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Teacher recommendation',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: AppColors.info,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            claim.avisEnseignant!,
                            style: const TextStyle(fontSize: 11, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const Divider(height: 22),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.end,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                  ),
                  onPressed: () => onDecide(false),
                  icon: const Icon(Icons.close, size: 15),
                  label: const Text('Reject claim'),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                  ),
                  onPressed: () => onDecide(true),
                  icon: const Icon(Icons.check, size: 15),
                  label: const Text('Approve and excuse'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RulesAuditTab extends StatelessWidget {
  final SupervisionProvider supervision;
  final AuditProvider audit;
  final String filter;
  final ValueChanged<String> onFilter;

  const _RulesAuditTab({
    super.key,
    required this.supervision,
    required this.audit,
    required this.filter,
    required this.onFilter,
  });

  @override
  Widget build(BuildContext context) {
    final logs = audit.byCategory(filter);
    final courseRules = supervision.matieres;
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = constraints.maxWidth >= 1000
                ? 4
                : constraints.maxWidth >= 620
                    ? 2
                    : 1;
            const gap = 12.0;
            final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
            final rules = [
              _RuleCard(
                icon: Icons.percent,
                color: AppColors.success,
                title: 'Attendance target',
                value: '80%',
                description:
                    'Students should attend at least four out of five sessions every course.',
              ),
              _RuleCard(
                icon: Icons.block,
                color: AppColors.danger,
                title: 'Elimination threshold',
                value: '3',
                description:
                    'Three unjustified absences trigger an institutional elimination alert.',
              ),
              _RuleCard(
                icon: Icons.timer_outlined,
                color: AppColors.warning,
                title: 'Claim window',
                value: '48 h',
                description:
                    'A claim must be submitted within 48 hours of the recorded session.',
              ),
              _RuleCard(
                icon: Icons.rule_folder_outlined,
                color: AppColors.info,
                title: 'Evidence',
                value: 'Required',
                description:
                    'Medical certificates, summonses or transport receipts support every claim.',
              ),
            ];
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: rules
                  .map((rule) => SizedBox(width: width, child: rule))
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 14),
        ContentCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: 'Course-specific caps',
                subtitle:
                    'Institution rules applied automatically to every course calculation.',
                trailing: InfoPill(
                  label: '${courseRules.length} courses',
                  color: AppColors.primary,
                  icon: Icons.menu_book_outlined,
                ),
              ),
              const SizedBox(height: 14),
              if (courseRules.isEmpty)
                const Text(
                  'Course rules will appear after the academic catalogue loads.',
                  style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                )
              else
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: courseRules.map((matiere) {
                    return Container(
                      padding: const EdgeInsets.all(12),
                      constraints: const BoxConstraints(minWidth: 210),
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
                              Text(
                                matiere.code,
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                              const Spacer(),
                              InfoPill(
                                label:
                                    'max ${matiere.maxAbsencesAllowed} absences',
                                color: AppColors.warning,
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            matiere.label,
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Coefficient ${matiere.coefficient}',
                            style: const TextStyle(
                              fontSize: 9.5,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        ContentCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SectionHeader(
                title: 'Institutional audit trail',
                subtitle:
                    'Immutable record of declarations, corrections, claims and decisions.',
                trailing: InfoPill(
                  label: '${logs.length} events',
                  color: AppColors.primary,
                  icon: Icons.security,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  _filterChip('all', 'All'),
                  _filterChip('attendance', 'Attendance'),
                  _filterChip('claims', 'Claims'),
                  _filterChip('declarations', 'Declarations'),
                  _filterChip('system', 'System'),
                ],
              ),
              const SizedBox(height: 14),
              if (logs.isEmpty)
                const EmptyState(
                  icon: Icons.history_toggle_off,
                  title: 'No event in this category',
                  message:
                      'Actions performed in the platform will be recorded here automatically.',
                )
              else
                ...logs.take(25).map((log) => _AuditRow(log: log)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _filterChip(String value, String label) {
    final selected = filter == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onFilter(value),
      selectedColor: AppColors.primary.withValues(alpha: 0.12),
      labelStyle: TextStyle(
        fontSize: 10.5,
        fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
        color: selected ? AppColors.primary : AppColors.textSecondary,
      ),
      side: BorderSide(
        color: selected ? AppColors.primary.withValues(alpha: 0.25) : AppColors.border,
      ),
    );
  }
}

class _RuleCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String value;
  final String description;

  const _RuleCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.value,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 16, color: color),
              ),
              const Spacer(),
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            title,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}

class _AuditRow extends StatelessWidget {
  final AuditLog log;

  const _AuditRow({required this.log});

  @override
  Widget build(BuildContext context) {
    final color = switch (log.category) {
      'attendance' => AppColors.success,
      'claims' => AppColors.warning,
      'declarations' => AppColors.info,
      _ => AppColors.textSecondary,
    };
    final icon = switch (log.category) {
      'attendance' => Icons.fact_check_outlined,
      'claims' => Icons.gavel_outlined,
      'declarations' => Icons.qr_code_2,
      _ => Icons.settings_outlined,
    };
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFD),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        log.actionLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Text(
                      DateFormat('MMM d, HH:mm').format(log.createdAt),
                      style: const TextStyle(
                        fontSize: 9,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  log.description,
                  style: const TextStyle(fontSize: 10.5, height: 1.35),
                ),
                const SizedBox(height: 3),
                Text(
                  '${log.actorName} • ${_roleLabel(log.actorRole)} • '
                  '${log.targetTable}',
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
    );
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'enseignant':
        return 'Teacher';
      case 'directeur':
        return 'Director';
      case 'etudiant':
        return 'Student';
      default:
        return 'System';
    }
  }
}

class _ResponsiveMetrics extends StatelessWidget {
  final List<Widget> tiles;

  const _ResponsiveMetrics({required this.tiles});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth >= 1000
            ? 4
            : constraints.maxWidth >= 540
                ? 2
                : 1;
        const gap = 12.0;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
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
