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
import '../../widgets/evidence_viewer.dart';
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
                    onPressed: () => setState(() => _tab = 2),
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
                studentCount: supervision.totalStudents,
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
                    1 => _StudentsDirectoryTab(
                        key: const ValueKey('students'),
                        supervision: supervision,
                      ),
                    2 => _ArbitrationTab(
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
  final int studentCount;
  final int pendingCount;
  final ValueChanged<int> onChanged;

  const _DirectorTabs({
    required this.index,
    required this.studentCount,
    required this.pendingCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tabs = [
      (Icons.insights_outlined, 'Overview'),
      (Icons.people_outline, 'Students ($studentCount)'),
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
              const Expanded(
                child: Text(
                  'global attendance',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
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

class _StudentsDirectoryTab extends StatefulWidget {
  final SupervisionProvider supervision;

  const _StudentsDirectoryTab({super.key, required this.supervision});

  @override
  State<_StudentsDirectoryTab> createState() => _StudentsDirectoryTabState();
}

class _StudentsDirectoryTabState extends State<_StudentsDirectoryTab> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _riskFilter = 'all';
  String _sortBy = 'lowest_rate';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _riskFilter = 'all';
      _sortBy = 'lowest_rate';
    });
  }

  List<StudentSummary> get _filteredStudents {
    final q = _searchQuery.trim().toLowerCase();
    var list = widget.supervision.studentSummaries.where((s) {
      if (_riskFilter == 'at_risk' && !s.isAtRisk) return false;
      if (_riskFilter == 'warning' && !s.hasWarning) return false;
      if (_riskFilter == 'good' && !s.isGoodStanding) return false;

      if (q.isNotEmpty) {
        final name = s.student.fullName.toLowerCase();
        final email = s.student.email.toLowerCase();
        if (!name.contains(q) && !email.contains(q)) return false;
      }
      return true;
    }).toList();

    switch (_sortBy) {
      case 'lowest_rate':
        list.sort((a, b) => a.rate.compareTo(b.rate));
        break;
      case 'highest_rate':
        list.sort((a, b) => b.rate.compareTo(a.rate));
        break;
      case 'most_absent':
        list.sort((a, b) => b.absent.compareTo(a.absent));
        break;
      case 'name_az':
        list.sort((a, b) => a.student.fullName.compareTo(b.student.fullName));
        break;
    }
    return list;
  }

  void _inspectStudent(StudentSummary summary) {
    final studentPresences = widget.supervision.presences
        .where((p) => p.etudiantId == summary.student.id)
        .toList()
      ..sort((a, b) => (b.seanceDate ?? b.declaredAt).compareTo(a.seanceDate ?? a.declaredAt));

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            UserAvatar(name: summary.student.fullName, radius: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    summary.student.fullName,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
                  ),
                  Text(
                    '${summary.student.email} • Class ${summary.student.classId ?? 'DSI31'}',
                    style: const TextStyle(fontSize: 10.5, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 580, maxHeight: 480),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  InfoPill(
                    label: '${summary.rate.toStringAsFixed(1)}% attendance',
                    color: summary.rate >= 80 ? AppColors.success : AppColors.danger,
                  ),
                  InfoPill(
                    label: '${summary.attended} attended',
                    color: AppColors.success,
                  ),
                  InfoPill(
                    label: '${summary.late} late',
                    color: AppColors.warning,
                  ),
                  InfoPill(
                    label: '${summary.excused} excused',
                    color: AppColors.info,
                  ),
                  InfoPill(
                    label: '${summary.absent} unjustified',
                    color: AppColors.danger,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Text(
                'Complete session attendance history:',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: studentPresences.isEmpty
                    ? const Center(
                        child: Text(
                          'No attendance records recorded for this student.',
                          style: TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                        ),
                      )
                    : ListView.separated(
                        itemCount: studentPresences.length,
                        separatorBuilder: (_, __) => const Divider(height: 8),
                        itemBuilder: (ctx, i) {
                          final p = studentPresences[i];
                          final date = p.seanceDate ?? p.declaredAt;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 4),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        p.matiereLabel ?? 'Course',
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        DateFormat('EEEE, MMM d, yyyy • HH:mm').format(date),
                                        style: const TextStyle(
                                          fontSize: 9.5,
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                AttendanceBadge(status: p.status),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final all = widget.supervision.studentSummaries;
    final filtered = _filteredStudents;
    final atRiskCount = all.where((s) => s.isAtRisk).length;
    final warningCount = all.where((s) => s.hasWarning).length;
    final goodCount = all.where((s) => s.isGoodStanding).length;

    final hasActiveFilter = _searchQuery.isNotEmpty ||
        _riskFilter != 'all' ||
        _sortBy != 'lowest_rate';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Search & Filter Toolbar
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() => _searchQuery = val),
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Search student by name, email, or class...',
                        hintStyle: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                        prefixIcon: const Icon(Icons.search, size: 20),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        filled: true,
                        fillColor: const Color(0xFFF8FAFD),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: AppColors.border),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Sort Dropdown
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFD),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _sortBy,
                        icon: const Icon(Icons.sort, size: 18, color: AppColors.primary),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                        onChanged: (val) {
                          if (val != null) setState(() => _sortBy = val);
                        },
                        items: const [
                          DropdownMenuItem(
                            value: 'lowest_rate',
                            child: Text('Lowest attendance rate'),
                          ),
                          DropdownMenuItem(
                            value: 'highest_rate',
                            child: Text('Highest attendance rate'),
                          ),
                          DropdownMenuItem(
                            value: 'most_absent',
                            child: Text('Most unjustified absences'),
                          ),
                          DropdownMenuItem(
                            value: 'name_az',
                            child: Text('Name (A-Z)'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _chip(
                    label: 'All students (${all.length})',
                    isSelected: _riskFilter == 'all',
                    onTap: () => setState(() => _riskFilter = 'all'),
                  ),
                  _chip(
                    label: '🚨 At risk ($atRiskCount)',
                    isSelected: _riskFilter == 'at_risk',
                    activeColor: AppColors.danger,
                    onTap: () => setState(() => _riskFilter = 'at_risk'),
                  ),
                  _chip(
                    label: '⚠️ Warning ($warningCount)',
                    isSelected: _riskFilter == 'warning',
                    activeColor: AppColors.warning,
                    onTap: () => setState(() => _riskFilter = 'warning'),
                  ),
                  _chip(
                    label: '✅ Good standing ($goodCount)',
                    isSelected: _riskFilter == 'good',
                    activeColor: AppColors.success,
                    onTap: () => setState(() => _riskFilter = 'good'),
                  ),
                ],
              ),
              if (hasActiveFilter) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Showing ${filtered.length} of ${all.length} students',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    TextButton.icon(
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      icon: const Icon(Icons.clear_all, size: 15),
                      label: const Text('Clear filters', style: TextStyle(fontSize: 11)),
                      onPressed: _clearFilters,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),

        // Students List
        if (filtered.isEmpty)
          Card(
            child: EmptyState(
              icon: Icons.person_search_outlined,
              title: 'No student matches your search',
              message: 'Try adjusting your search query or reset the filters.',
              action: OutlinedButton.icon(
                icon: const Icon(Icons.refresh, size: 15),
                label: const Text('Reset filters'),
                onPressed: _clearFilters,
              ),
            ),
          )
        else
          ...filtered.map(
            (s) => Container(
              margin: const EdgeInsets.only(bottom: 11),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(13),
                border: Border.all(
                  color: s.isAtRisk
                      ? AppColors.danger.withValues(alpha: 0.28)
                      : s.hasWarning
                          ? AppColors.warning.withValues(alpha: 0.28)
                          : AppColors.border,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      UserAvatar(name: s.student.fullName, radius: 20),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  s.student.fullName,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFEDF1F8),
                                    borderRadius: BorderRadius.circular(5),
                                  ),
                                  child: Text(
                                    s.student.classId ?? 'DSI31',
                                    style: const TextStyle(
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              s.student.email,
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (s.isAtRisk)
                        const InfoPill(
                          label: '🚨 At Risk',
                          color: AppColors.danger,
                        )
                      else if (s.hasWarning)
                        const InfoPill(
                          label: '⚠️ Warning',
                          color: AppColors.warning,
                        )
                      else
                        const InfoPill(
                          label: '✅ Regular',
                          color: AppColors.success,
                        ),
                      const SizedBox(width: 10),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.history, size: 14),
                        label: const Text('Inspect', style: TextStyle(fontSize: 11)),
                        style: OutlinedButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        ),
                        onPressed: () => _inspectStudent(s),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Progress Bar & Percentage
                  Row(
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: (s.rate / 100).clamp(0, 1),
                            minHeight: 7,
                            backgroundColor: const Color(0xFFEDF1F8),
                            valueColor: AlwaysStoppedAnimation(
                              s.rate >= 80
                                  ? AppColors.success
                                  : s.rate >= 60
                                      ? AppColors.warning
                                      : AppColors.danger,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        '${s.rate.toStringAsFixed(1)}%',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: s.rate >= 80
                              ? AppColors.success
                              : s.rate >= 60
                                  ? AppColors.warning
                                  : AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      Text(
                        '${s.totalRecorded} sessions recorded',
                        style: const TextStyle(fontSize: 10, color: AppColors.textSecondary),
                      ),
                      const Text('•', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                      Text(
                        '${s.attended} attended',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.success),
                      ),
                      const Text('•', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                      Text(
                        '${s.late} late',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.warning),
                      ),
                      const Text('•', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                      Text(
                        '${s.excused} excused',
                        style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: AppColors.info),
                      ),
                      const Text('•', style: TextStyle(fontSize: 10, color: AppColors.textSecondary)),
                      Text(
                        '${s.absent} unjustified absent',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: s.absent > 0 ? AppColors.danger : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                  if (s.flaggedCourses.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.warning_amber_rounded, size: 14, color: AppColors.danger),
                          const SizedBox(width: 5),
                          Text(
                            'Exceeded course threshold: ${s.flaggedCourses.join(', ')}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.danger,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _chip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    Color activeColor = AppColors.primary,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? activeColor.withValues(alpha: 0.12) : const Color(0xFFF3F5FA),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? activeColor : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
            color: isSelected ? activeColor : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _ArbitrationTab extends StatefulWidget {
  final List<Reclamation> claims;
  final Future<void> Function(BuildContext, Reclamation, bool) onDecide;

  const _ArbitrationTab({
    super.key,
    required this.claims,
    required this.onDecide,
  });

  @override
  State<_ArbitrationTab> createState() => _ArbitrationTabState();
}

class _ArbitrationTabState extends State<_ArbitrationTab> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _sortBy = 'newest';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Reclamation> get _filteredClaims {
    final q = _searchQuery.trim().toLowerCase();
    var list = widget.claims.where((claim) {
      if (q.isNotEmpty) {
        final student = claim.etudiantName?.toLowerCase() ?? '';
        final course = claim.matiereLabel?.toLowerCase() ?? '';
        final reason = claim.motif.toLowerCase();
        final teacherNote = claim.avisEnseignant?.toLowerCase() ?? '';
        if (!student.contains(q) &&
            !course.contains(q) &&
            !reason.contains(q) &&
            !teacherNote.contains(q)) {
          return false;
        }
      }
      return true;
    }).toList();

    switch (_sortBy) {
      case 'newest':
        list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        break;
      case 'oldest':
        list.sort((a, b) => a.createdAt.compareTo(b.createdAt));
        break;
      case 'student_az':
        list.sort((a, b) => (a.etudiantName ?? '').compareTo(b.etudiantName ?? ''));
        break;
      case 'course_az':
        list.sort((a, b) => (a.matiereLabel ?? '').compareTo(b.matiereLabel ?? ''));
        break;
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.claims.isEmpty) {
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

    final filtered = _filteredClaims;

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
                  '${widget.claims.length} claim${widget.claims.length == 1 ? '' : 's'} require a final decision. '
                  'Weigh the evidence, the teacher recommendation and institutional rules before deciding.',
                  style: const TextStyle(fontSize: 11.5, height: 1.45),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Search & Sort bar
        Container(
          padding: const EdgeInsets.all(14),
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  onChanged: (val) => setState(() => _searchQuery = val),
                  style: const TextStyle(fontSize: 12.5),
                  decoration: InputDecoration(
                    hintText: 'Search claims by student, course, or reason...',
                    hintStyle: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    prefixIcon: const Icon(Icons.search, size: 18),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear, size: 16),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    filled: true,
                    fillColor: const Color(0xFFF8FAFD),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(9),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFD),
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: AppColors.border),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _sortBy,
                    icon: const Icon(Icons.sort, size: 16, color: AppColors.primary),
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: AppColors.textPrimary),
                    onChanged: (val) {
                      if (val != null) setState(() => _sortBy = val);
                    },
                    items: const [
                      DropdownMenuItem(value: 'newest', child: Text('Newest')),
                      DropdownMenuItem(value: 'oldest', child: Text('Oldest')),
                      DropdownMenuItem(value: 'student_az', child: Text('Student (A-Z)')),
                      DropdownMenuItem(value: 'course_az', child: Text('Course (A-Z)')),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        if (filtered.isEmpty)
          Card(
            child: EmptyState(
              icon: Icons.search_off,
              title: 'No claims match your search',
              message: 'Try clearing the search query to view all pending arbitrations.',
              action: OutlinedButton(
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
                child: const Text('Clear search'),
              ),
            ),
          )
        else
          ...filtered.map(
            (claim) => _ArbitrationCard(
              claim: claim,
              onDecide: (approve) => widget.onDecide(context, claim, approve),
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
            if (claim.pieceJointeUrl != null && claim.pieceJointeUrl!.trim().isNotEmpty)
              EvidenceAttachmentTile(claim: claim),
            const SizedBox(height: 6),
            Wrap(
              spacing: 7,
              runSpacing: 6,
              children: [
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
                              Expanded(
                                child: Text(
                                  matiere.code,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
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
