import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/presence.dart';
import '../../models/reclamation.dart';
import '../../models/user_profile.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/audit_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/claim_provider.dart';
import '../../providers/supervision_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/claim_status_chip.dart';
import '../../widgets/ui_kit.dart';
import '../../widgets/user_avatar.dart';
import 'claim_form_dialog.dart';

class ClaimsScreen extends StatefulWidget {
  const ClaimsScreen({super.key});

  @override
  State<ClaimsScreen> createState() => _ClaimsScreenState();
}

class _ClaimsScreenState extends State<ClaimsScreen> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureData());
  }

  void _ensureData() {
    final auth = context.read<AuthProvider>();
    final claims = context.read<ClaimProvider>();
    final attendance = context.read<AttendanceProvider>();
    final user = auth.currentUser;
    if (user == null) return;
    if (claims.reclamations.isEmpty) {
      claims.loadReclamations(studentId: user.isStudent ? user.id : null);
    }
    if (user.isStudent && attendance.studentPresences.isEmpty) {
      attendance.loadPresencesForStudent(user.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final claims = context.watch<ClaimProvider>();
    final attendance = context.watch<AttendanceProvider>();
    final user = auth.currentUser;
    if (user == null) return const SizedBox.shrink();

    final isStudent = user.isStudent;
    final pending = claims.reclamations.where((c) => c.isPending).length;
    final review = claims.reclamations.where((c) => c.hasTeacherOpinion).length;
    final approved = claims.reclamations.where((c) => c.isAccepted).length;
    final rejected = claims.reclamations.where((c) => c.isRejected).length;

    final firstTabClaims = isStudent
        ? claims.reclamations
        : user.isTeacher
            ? claims.reclamations.where((c) => c.isPending).toList()
            : claims.reclamations.where((c) => c.isAwaitingDirector).toList();
    final secondTabClaims = claims.reclamations;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                eyebrow: isStudent
                    ? 'Claims & justifications'
                    : user.isTeacher
                        ? 'Claims desk'
                        : 'Final arbitration',
                title: isStudent
                    ? 'Contest an absence'
                    : user.isTeacher
                        ? 'Review student claims'
                        : 'Claims awaiting a decision',
                subtitle: isStudent
                    ? 'Submit evidence, follow the teacher review and receive the director’s final decision.'
                    : user.isTeacher
                        ? 'Examine the evidence for the courses you teach and send a recommendation to the directorate.'
                        : 'Weigh the teacher recommendation, the evidence and institutional rules to issue a final, auditable decision.',
                actions: [
                  if (isStudent)
                    ElevatedButton.icon(
                      icon: const Icon(Icons.add, size: 17),
                      label: const Text('Start a claim'),
                      onPressed: () => _openNewClaim(context),
                    ),
                  OutlinedButton.icon(
                    icon: const Icon(Icons.refresh, size: 16),
                    label: const Text('Refresh'),
                    onPressed: () => claims.loadReclamations(
                      studentId: isStudent ? user.id : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  InfoPill(
                    label: '${claims.reclamations.length} total claims',
                    color: AppColors.primary,
                    icon: Icons.folder_open_outlined,
                  ),
                  InfoPill(
                    label: '$pending pending',
                    color: AppColors.warning,
                    icon: Icons.hourglass_top,
                  ),
                  InfoPill(
                    label: '$review teacher-reviewed',
                    color: AppColors.info,
                    icon: Icons.rate_review_outlined,
                  ),
                  InfoPill(
                    label: '$approved approved',
                    color: AppColors.success,
                    icon: Icons.check_circle_outline,
                  ),
                  InfoPill(
                    label: '$rejected rejected',
                    color: AppColors.danger,
                    icon: Icons.cancel_outlined,
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _tabSwitcher(
                isStudent
                    ? ['New claim', 'My claims (${claims.reclamations.length})']
                    : user.isTeacher
                        ? ['To review ($pending)', 'All claims (${claims.reclamations.length})']
                        : ['Awaiting decision (${firstTabClaims.length})', 'All claims (${claims.reclamations.length})'],
              ),
              const SizedBox(height: 16),
              if (claims.isLoading && claims.reclamations.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 60),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_tab == 0 && isStudent)
                _StudentNewClaim(
                  attendance: attendance,
                  onStart: () => _openNewClaim(context),
                  onOpenClaims: () => setState(() => _tab = 1),
                )
              else
                _ClaimList(
                  claims: _tab == 0 ? firstTabClaims : secondTabClaims,
                  user: user,
                  showTimeline: !isStudent || _tab == 1,
                  onTeacherReview: (claim, approve) =>
                      _teacherReview(context, claim, approve),
                  onDirectorDecision: (claim, approve) =>
                      _directorDecision(context, claim, approve),
                  onStudentClaim: (claim) => _openNewClaim(context),
                  emptyTitle: _tab == 0
                      ? 'Nothing waiting here'
                      : 'No claims yet',
                  emptyMessage: _tab == 0
                      ? (isStudent
                          ? 'You have not submitted any claim yet. Start a claim from an unjustified absence.'
                          : 'All claims have been handled. New submissions will appear here.')
                      : 'Claims will be listed here as soon as they are submitted.',
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tabSwitcher(List<String> labels) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFFEDF1F8),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(labels.length, (i) {
          final selected = _tab == i;
          return Padding(
            padding: const EdgeInsets.only(right: 4),
            child: InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => setState(() => _tab = i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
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
                child: Text(
                  labels[i],
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                    color: selected ? AppColors.primary : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Future<void> _openNewClaim(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final attendance = context.read<AttendanceProvider>();
    final user = auth.currentUser;
    if (user == null) return;
    if (!user.isStudent) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Only students can submit a claim.')),
      );
      return;
    }
    if (attendance.studentPresences.isEmpty) {
      await attendance.loadPresencesForStudent(user.id);
    }
    if (!context.mounted) return;
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => ClaimFormDialog(
        student: user,
        absences: attendance.absenceRecords,
      ),
    );
    if (result == true && context.mounted) {
      setState(() => _tab = 1);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text('Claim submitted and forwarded for review.'),
        ),
      );
    }
  }

  Future<void> _teacherReview(
    BuildContext context,
    Reclamation claim,
    bool approve,
  ) async {
    final auth = context.read<AuthProvider>();
    final claims = context.read<ClaimProvider>();
    final audit = context.read<AuditProvider>();
    final user = auth.currentUser;
    if (user == null) return;

    final controller = TextEditingController(
      text: approve
          ? 'Favourable — the evidence is consistent and supports the student’s explanation.'
          : 'Unfavourable — the evidence is missing or does not justify the absence.',
    );
    final confirmed = await _decisionDialog(
      context,
      title: approve ? 'Recommend approval' : 'Recommend rejection',
      description:
          'Your recommendation is sent to the director, who makes the final decision.',
      controller: controller,
      confirmLabel: approve ? 'Send recommendation' : 'Send recommendation',
      confirmColor: approve ? AppColors.success : AppColors.danger,
    );
    if (confirmed != true) {
      controller.dispose();
      return;
    }
    final opinion = controller.text.trim();
    controller.dispose();
    await claims.setTeacherOpinion(claim.id, opinion);
    audit.log(
      actor: user,
      action: 'TEACHER_OPINION',
      description:
          '${approve ? 'Recommended approval' : 'Recommended rejection'} for '
          '${claim.etudiantName ?? 'a student'}’s claim in '
          '${claim.matiereLabel ?? 'a course'}.',
      category: 'claims',
      targetTable: 'reclamations',
      targetId: claim.id,
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: AppColors.success,
        content: Text('Recommendation sent to the directorate.'),
      ),
    );
  }

  Future<void> _directorDecision(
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
          : 'Rejected: the claim does not meet the institution’s justification requirements.',
    );
    final confirmed = await _decisionDialog(
      context,
      title: approve ? 'Approve claim' : 'Reject claim',
      description:
          'This decision is final. ${approve ? 'The linked attendance record will be converted to excused.' : 'The absence will remain unjustified.'}',
      controller: controller,
      confirmLabel: approve ? 'Approve and excuse' : 'Reject claim',
      confirmColor: approve ? AppColors.success : AppColors.danger,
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
          '${approve ? 'Approved' : 'Rejected'} ${claim.etudiantName ?? 'a student'}’s claim for ${claim.matiereLabel ?? 'a course'}.',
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
              : 'Claim rejected. The decision is recorded in the audit trail.',
        ),
      ),
    );
  }

  Future<bool?> _decisionDialog(
    BuildContext context, {
    required String title,
    required String description,
    required TextEditingController controller,
    required String confirmLabel,
    required Color confirmColor,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                description,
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
            style: ElevatedButton.styleFrom(backgroundColor: confirmColor),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
  }
}

class _StudentNewClaim extends StatelessWidget {
  final AttendanceProvider attendance;
  final VoidCallback onStart;
  final VoidCallback onOpenClaims;

  const _StudentNewClaim({
    required this.attendance,
    required this.onStart,
    required this.onOpenClaims,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ContentCard(
          padding: const EdgeInsets.all(22),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final compact = constraints.maxWidth < 720;
              final intro = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.campaign_outlined,
                          color: AppColors.primary, size: 20),
                      SizedBox(width: 8),
                      Text(
                        'Contest or justify an absence',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Your claim first goes to the course teacher for a recommendation, then to the director for the final decision.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      InfoPill(
                        label: '48-hour claim window',
                        color: AppColors.warning,
                        icon: Icons.timer_outlined,
                      ),
                      InfoPill(
                        label: 'Evidence recommended',
                        color: AppColors.info,
                        icon: Icons.attach_file,
                      ),
                      InfoPill(
                        label: 'Fully auditable',
                        color: AppColors.success,
                        icon: Icons.security,
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ElevatedButton.icon(
                        onPressed: onStart,
                        icon: const Icon(Icons.add, size: 17),
                        label: const Text('Start a new claim'),
                      ),
                      OutlinedButton.icon(
                        onPressed: onOpenClaims,
                        icon: const Icon(Icons.history, size: 16),
                        label: const Text('View my claims'),
                      ),
                    ],
                  ),
                ],
              );

              final records = Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Your unjustified absences',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 9),
                  if (attendance.absenceRecords.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.success.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: AppColors.success.withValues(alpha: 0.16),
                        ),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.check_circle_outline,
                              color: AppColors.success, size: 18),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'No unjustified absence on record. Keep it up!',
                              style: TextStyle(fontSize: 11),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    ...attendance.absenceRecords.take(4).map((presence) {
                      return _AbsenceRow(presence: presence);
                    }),
                ],
              );

              if (compact) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [intro, const Divider(height: 28), records],
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: intro),
                  const SizedBox(width: 28),
                  Expanded(flex: 2, child: records),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        ContentCard(
          padding: const EdgeInsets.all(18),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline, color: AppColors.info, size: 20),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'An absence notice can also be declared before a session from the timetable. '
                  'It creates a traceable claim immediately so the teacher can review it.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AbsenceRow extends StatelessWidget {
  final Presence presence;

  const _AbsenceRow({required this.presence});

  @override
  Widget build(BuildContext context) {
    final date = presence.seanceDate ?? presence.declaredAt;
    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFD),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(Icons.event_busy_outlined,
              color: AppColors.danger, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  presence.matiereLabel ?? 'Course',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  DateFormat('MMM d, yyyy').format(date),
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const InfoPill(label: 'Absent', color: AppColors.danger),
        ],
      ),
    );
  }
}

class _ClaimList extends StatelessWidget {
  final List<Reclamation> claims;
  final UserProfile user;
  final bool showTimeline;
  final void Function(Reclamation claim, bool approve) onTeacherReview;
  final void Function(Reclamation claim, bool approve) onDirectorDecision;
  final ValueChanged<Reclamation> onStudentClaim;
  final String emptyTitle;
  final String emptyMessage;

  const _ClaimList({
    required this.claims,
    required this.user,
    required this.showTimeline,
    required this.onTeacherReview,
    required this.onDirectorDecision,
    required this.onStudentClaim,
    required this.emptyTitle,
    required this.emptyMessage,
  });

  @override
  Widget build(BuildContext context) {
    if (claims.isEmpty) {
      return Card(
        child: EmptyState(
          icon: Icons.inbox_outlined,
          title: emptyTitle,
          message: emptyMessage,
        ),
      );
    }

    return Column(
      children: claims
          .map(
            (claim) => _ClaimCard(
              claim: claim,
              user: user,
              showTimeline: showTimeline,
              onTeacherReview: onTeacherReview,
              onDirectorDecision: onDirectorDecision,
              onStudentClaim: onStudentClaim,
            ),
          )
          .toList(),
    );
  }
}

class _ClaimCard extends StatelessWidget {
  final Reclamation claim;
  final UserProfile user;
  final bool showTimeline;
  final void Function(Reclamation claim, bool approve) onTeacherReview;
  final void Function(Reclamation claim, bool approve) onDirectorDecision;
  final ValueChanged<Reclamation> onStudentClaim;

  const _ClaimCard({
    required this.claim,
    required this.user,
    required this.showTimeline,
    required this.onTeacherReview,
    required this.onDirectorDecision,
    required this.onStudentClaim,
  });

  @override
  Widget build(BuildContext context) {
    final isTeacher = user.isTeacher;
    final isDirector = user.isDirector;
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
                      const SizedBox(height: 2),
                      Text(
                        '${claim.matiereLabel ?? 'Course'} • '
                        '${DateFormat('MMM d, yyyy').format(date)}',
                        style: const TextStyle(
                          fontSize: 11,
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
                InfoPill(
                  label: 'Submitted ${DateFormat('MMM d, HH:mm').format(claim.createdAt)}',
                  color: AppColors.textSecondary,
                  icon: Icons.send_outlined,
                ),
                if (claim.pieceJointeUrl != null)
                  const InfoPill(
                    label: 'Evidence attached',
                    color: AppColors.info,
                    icon: Icons.attach_file,
                  ),
              ],
            ),
            if (claim.avisEnseignant != null) ...[
              const SizedBox(height: 10),
              _DecisionBox(
                icon: Icons.rate_review_outlined,
                color: AppColors.info,
                title: 'Teacher recommendation',
                text: claim.avisEnseignant!,
              ),
            ],
            if (claim.decisionDirecteur != null) ...[
              const SizedBox(height: 8),
              _DecisionBox(
                icon: claim.isAccepted ? Icons.verified : Icons.cancel,
                color: claim.isAccepted ? AppColors.success : AppColors.danger,
                title: 'Director decision',
                text: claim.decisionDirecteur!,
              ),
            ],
            if (showTimeline) ...[
              const Divider(height: 24),
              ClaimTimeline(claim: claim),
            ],
            if (isTeacher && claim.isPending) ...[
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
                    onPressed: () => onTeacherReview(claim, false),
                    icon: const Icon(Icons.thumb_down_outlined, size: 15),
                    label: const Text('Recommend rejection'),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                    ),
                    onPressed: () => onTeacherReview(claim, true),
                    icon: const Icon(Icons.thumb_up_outlined, size: 15),
                    label: const Text('Recommend approval'),
                  ),
                ],
              ),
            ],
            if (isDirector && claim.isAwaitingDirector) ...[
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
                    onPressed: () => onDirectorDecision(claim, false),
                    icon: const Icon(Icons.close, size: 15),
                    label: const Text('Reject claim'),
                  ),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                    ),
                    onPressed: () => onDirectorDecision(claim, true),
                    icon: const Icon(Icons.check, size: 15),
                    label: const Text('Approve and excuse'),
                  ),
                ],
              ),
            ],
            if (!isTeacher && !isDirector && claim.isResolved) ...[
              const Divider(height: 18),
              Row(
                children: [
                  Icon(
                    claim.isAccepted ? Icons.check_circle : Icons.cancel,
                    color: claim.isAccepted ? AppColors.success : AppColors.danger,
                    size: 15,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      claim.isAccepted
                          ? 'Your absence has been excused.'
                          : 'Your claim was rejected. The absence remains unjustified.',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DecisionBox extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final String text;

  const _DecisionBox({
    required this.icon,
    required this.color,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: color.withValues(alpha: 0.14)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 7),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  text,
                  style: const TextStyle(
                    fontSize: 11,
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
