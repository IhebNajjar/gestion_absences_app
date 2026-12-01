import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/presence.dart';
import '../../models/reclamation.dart';
import '../../models/user_profile.dart';
import '../../providers/ai_assistant_provider.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/audit_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/claim_provider.dart';
import '../../providers/supervision_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/claim_status_chip.dart';
import '../../widgets/evidence_viewer.dart';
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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Decision note',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.auto_awesome, size: 14, color: AppColors.primary),
                    label: const Text('✨ Suggest AI Note', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                    onPressed: () {
                      final ai = ctx.read<AiAssistantProvider>();
                      final auth = ctx.read<AuthProvider>();
                      final user = auth.currentUser;
                      final isDirector = user?.isDirector ?? false;
                      final note = ai.suggestDecisionNote(
                        claim: Reclamation(
                          id: 'PREVIEW',
                          presenceId: '',
                          etudiantId: '',
                          etudiantName: 'Student',
                          matiereLabel: 'Course',
                          motif: 'Absence justification',
                          createdAt: DateTime.now(),
                        ),
                        approve: confirmColor == AppColors.success,
                        isDirector: isDirector,
                      );
                      controller.text = note;
                    },
                  ),
                ],
              ),
              const SizedBox(height: 4),
              TextField(
                controller: controller,
                maxLines: 3,
                decoration: const InputDecoration(hintText: 'Enter formal decision details...'),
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

class _ClaimList extends StatefulWidget {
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
  State<_ClaimList> createState() => _ClaimListState();
}

class _ClaimListState extends State<_ClaimList> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _statusFilter = 'all';
  String _sortBy = 'newest';
  bool _onlyWithAttachment = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearFilters() {
    setState(() {
      _searchController.clear();
      _searchQuery = '';
      _statusFilter = 'all';
      _sortBy = 'newest';
      _onlyWithAttachment = false;
    });
  }

  List<Reclamation> get _filteredClaims {
    final q = _searchQuery.trim().toLowerCase();
    var list = widget.claims.where((claim) {
      if (_statusFilter != 'all' && claim.status != _statusFilter) {
        return false;
      }
      if (_onlyWithAttachment &&
          (claim.pieceJointeUrl == null || claim.pieceJointeUrl!.isEmpty)) {
        return false;
      }
      if (q.isNotEmpty) {
        final student = claim.etudiantName?.toLowerCase() ?? '';
        final course = claim.matiereLabel?.toLowerCase() ?? '';
        final reason = claim.motif.toLowerCase();
        final teacherNote = claim.avisEnseignant?.toLowerCase() ?? '';
        final directorNote = claim.decisionDirecteur?.toLowerCase() ?? '';
        if (!student.contains(q) &&
            !course.contains(q) &&
            !reason.contains(q) &&
            !teacherNote.contains(q) &&
            !directorNote.contains(q)) {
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
        list.sort((a, b) =>
            (a.etudiantName ?? '').compareTo(b.etudiantName ?? ''));
        break;
      case 'course_az':
        list.sort((a, b) =>
            (a.matiereLabel ?? '').compareTo(b.matiereLabel ?? ''));
        break;
      case 'status':
        final order = {
          'en_attente': 0,
          'avis_enseignant': 1,
          'validee': 2,
          'rejetee': 3,
        };
        list.sort((a, b) =>
            (order[a.status] ?? 4).compareTo(order[b.status] ?? 4));
        break;
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    if (widget.claims.isEmpty) {
      return Card(
        child: EmptyState(
          icon: Icons.inbox_outlined,
          title: widget.emptyTitle,
          message: widget.emptyMessage,
        ),
      );
    }

    final filtered = _filteredClaims;
    final hasActiveFilter = _searchQuery.isNotEmpty ||
        _statusFilter != 'all' ||
        _onlyWithAttachment ||
        _sortBy != 'newest';

    final pendingCount =
        widget.claims.where((c) => c.isPending).length;
    final reviewCount =
        widget.claims.where((c) => c.hasTeacherOpinion).length;
    final approvedCount =
        widget.claims.where((c) => c.isAccepted).length;
    final rejectedCount =
        widget.claims.where((c) => c.isRejected).length;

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
              // Search Input + Sort Dropdown
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchController,
                      onChanged: (val) => setState(() => _searchQuery = val),
                      style: const TextStyle(fontSize: 13),
                      decoration: InputDecoration(
                        hintText: 'Search claims by student, course, reason, or notes...',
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
                            value: 'newest',
                            child: Text('Newest submitted'),
                          ),
                          DropdownMenuItem(
                            value: 'oldest',
                            child: Text('Oldest submitted'),
                          ),
                          DropdownMenuItem(
                            value: 'student_az',
                            child: Text('Student name (A-Z)'),
                          ),
                          DropdownMenuItem(
                            value: 'course_az',
                            child: Text('Course (A-Z)'),
                          ),
                          DropdownMenuItem(
                            value: 'status',
                            child: Text('Status priority'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Filter Chips Row
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  _filterChip(
                    label: 'All (${widget.claims.length})',
                    isSelected: _statusFilter == 'all',
                    onTap: () => setState(() => _statusFilter = 'all'),
                  ),
                  _filterChip(
                    label: '⏳ Pending ($pendingCount)',
                    isSelected: _statusFilter == 'en_attente',
                    activeColor: AppColors.warning,
                    onTap: () => setState(() => _statusFilter = 'en_attente'),
                  ),
                  _filterChip(
                    label: '💬 Teacher reviewed ($reviewCount)',
                    isSelected: _statusFilter == 'avis_enseignant',
                    activeColor: AppColors.info,
                    onTap: () => setState(() => _statusFilter = 'avis_enseignant'),
                  ),
                  _filterChip(
                    label: '✅ Approved ($approvedCount)',
                    isSelected: _statusFilter == 'validee',
                    activeColor: AppColors.success,
                    onTap: () => setState(() => _statusFilter = 'validee'),
                  ),
                  _filterChip(
                    label: '❌ Rejected ($rejectedCount)',
                    isSelected: _statusFilter == 'rejetee',
                    activeColor: AppColors.danger,
                    onTap: () => setState(() => _statusFilter = 'rejetee'),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => setState(() => _onlyWithAttachment = !_onlyWithAttachment),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _onlyWithAttachment
                            ? AppColors.primary.withValues(alpha: 0.1)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _onlyWithAttachment
                              ? AppColors.primary
                              : AppColors.border,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _onlyWithAttachment
                                ? Icons.check_box
                                : Icons.check_box_outline_blank,
                            size: 15,
                            color: _onlyWithAttachment
                                ? AppColors.primary
                                : AppColors.textSecondary,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'Has attachment',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: _onlyWithAttachment
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: _onlyWithAttachment
                                  ? AppColors.primary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              if (hasActiveFilter) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Showing ${filtered.length} of ${widget.claims.length} claims',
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

        // List or Empty Search Result
        if (filtered.isEmpty)
          Card(
            child: EmptyState(
              icon: Icons.search_off,
              title: 'No claims match your criteria',
              message: 'Try adjusting your search query or reset the filters to see more claims.',
              action: OutlinedButton.icon(
                icon: const Icon(Icons.refresh, size: 15),
                label: const Text('Reset filters'),
                onPressed: _clearFilters,
              ),
            ),
          )
        else
          ...filtered.map(
            (claim) => _ClaimCard(
              claim: claim,
              user: widget.user,
              showTimeline: widget.showTimeline,
              onTeacherReview: widget.onTeacherReview,
              onDirectorDecision: widget.onDirectorDecision,
              onStudentClaim: widget.onStudentClaim,
            ),
          ),
      ],
    );
  }

  Widget _filterChip({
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
              ],
            ),
            if (claim.pieceJointeUrl != null && claim.pieceJointeUrl!.trim().isNotEmpty)
              EvidenceAttachmentTile(claim: claim),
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
