import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/presence.dart';
import '../models/seance.dart';
import '../providers/attendance_provider.dart';
import '../providers/audit_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/claim_provider.dart';
import '../providers/timetable_provider.dart';
import '../screens/teacher/roll_call_screen.dart';
import '../theme/app_theme.dart';
import 'ui_kit.dart';

class SeanceCard extends StatelessWidget {
  final Seance seance;

  const SeanceCard({super.key, required this.seance});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final attendance = context.watch<AttendanceProvider>();
    final user = auth.currentUser;
    final isTeacher = user?.isTeacher ?? false;
    final isStudent = user?.isStudent ?? false;

    Presence? myPresence;
    for (final presence in attendance.studentPresences) {
      if (presence.seanceId == seance.id) {
        myPresence = presence;
        break;
      }
    }

    final statusColor = _statusColor(seance.status);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.schedule, size: 14, color: AppColors.primary),
                      const SizedBox(width: 5),
                      Text(
                        '${seance.heureDebut} – ${seance.heureFin}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    seance.isToday
                        ? 'Today'
                        : DateFormat('EEE, MMM d').format(seance.dateSeance),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InfoPill(label: seance.statusLabel, color: statusColor),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              seance.matiereLabel ?? 'Course',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 7),
            Wrap(
              spacing: 12,
              runSpacing: 6,
              children: [
                _meta(Icons.tag, seance.matiereCode ?? '—'),
                _meta(Icons.room_outlined, seance.salle),
                _meta(Icons.groups_outlined, seance.classCode ?? 'DSI31'),
                _meta(Icons.person_outline, seance.enseignantName ?? 'Teacher'),
              ],
            ),
            const Divider(height: 22),
            if (isStudent) _studentActions(context, myPresence),
            if (isTeacher) _teacherActions(context),
            if (!isStudent && !isTeacher) ...[
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.visibility_outlined, size: 16),
                  label: const Text('Inspect attendance sheet'),
                  onPressed: () => _openSheet(context, readOnly: true),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _studentActions(BuildContext context, Presence? presence) {
    if (presence != null) {
      final color = presence.isAttended ? AppColors.success : AppColors.danger;
      return Row(
        children: [
          Icon(
            presence.isAttended ? Icons.check_circle : Icons.cancel,
            size: 18,
            color: color,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              presence.isPendingValidation
                  ? 'Declared ${presence.statusLabel.toLowerCase()} — awaiting teacher validation'
                  : 'Attendance recorded: ${presence.statusLabel}',
              style: TextStyle(
                fontSize: 12,
                color: color,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(
          child: seance.autoDeclarationOuverte
              ? ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                  ),
                  icon: const Icon(Icons.how_to_reg, size: 17),
                  label: const Text('Self-declare present'),
                  onPressed: () => _selfDeclare(context),
                )
              : Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7F8FC),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.lock_outline, size: 15, color: AppColors.textSecondary),
                      SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          'Self-declaration is closed by the teacher.',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        if (!seance.isFinished) ...[
          const SizedBox(width: 8),
          OutlinedButton.icon(
            icon: const Icon(Icons.event_busy, size: 16),
            label: const Text('Declare absence'),
            onPressed: () => _declareAbsence(context),
          ),
        ],
      ],
    );
  }

  Widget _teacherActions(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            icon: const Icon(Icons.fact_check_outlined, size: 17),
            label: const Text('Take roll call'),
            onPressed: () => _openSheet(context),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: seance.autoDeclarationOuverte
                  ? AppColors.warning
                  : AppColors.primary,
            ),
            icon: Icon(
              seance.autoDeclarationOuverte
                  ? Icons.lock_outline
                  : Icons.qr_code_2,
              size: 17,
            ),
            label: Text(
              seance.autoDeclarationOuverte
                  ? 'Close declaration'
                  : 'Open declaration',
            ),
            onPressed: () => _toggleDeclaration(context),
          ),
        ),
      ],
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: AppColors.textSecondary),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(
            fontSize: 11,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'en_cours':
        return AppColors.success;
      case 'terminee':
        return AppColors.textSecondary;
      case 'annulee':
        return AppColors.danger;
      default:
        return AppColors.info;
    }
  }

  void _openSheet(BuildContext context, {bool readOnly = false}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RollCallScreen(seance: seance, readOnly: readOnly),
      ),
    );
  }

  Future<void> _selfDeclare(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final attendance = context.read<AttendanceProvider>();
    final audit = context.read<AuditProvider>();
    final user = auth.currentUser;
    if (user == null) return;

    final pinController = TextEditingController();
    final pin = seance.codePin;
    bool success = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Session PIN required'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              pin == null || pin.isEmpty
                  ? 'Confirm your attendance for this session.'
                  : 'Enter the 4-digit PIN shared by your teacher.',
              style: const TextStyle(fontSize: 13),
            ),
            if (pin != null && pin.isNotEmpty) ...[
              const SizedBox(height: 14),
              TextField(
                controller: pinController,
                keyboardType: TextInputType.number,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  letterSpacing: 8,
                  fontWeight: FontWeight.w700,
                ),
                decoration: const InputDecoration(
                  hintText: '0000',
                  counterText: '',
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              success = await attendance.autoDeclarePresence(
                seance,
                user,
                pinEntered: pinController.text.trim(),
              );
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Confirm attendance'),
          ),
        ],
      ),
    );
    pinController.dispose();

    if (!context.mounted) return;
    if (success) {
      audit.log(
        actor: user,
        action: 'SELF_DECLARATION',
        description:
            'Self-declared attendance for ${seance.matiereLabel ?? 'a session'}.',
        category: 'attendance',
        targetId: seance.id,
        targetTable: 'seances',
      );
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: success ? AppColors.success : AppColors.danger,
        content: Text(
          success
              ? 'Attendance recorded. Your teacher will validate it.'
              : 'Declaration failed. Check the PIN or ask your teacher.',
        ),
      ),
    );
  }

  Future<void> _declareAbsence(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final attendance = context.read<AttendanceProvider>();
    final claims = context.read<ClaimProvider>();
    final audit = context.read<AuditProvider>();
    final user = auth.currentUser;
    if (user == null) return;

    final reasonController = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Declare an absence'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${seance.matiereLabel ?? 'Course'} • '
              '${DateFormat('EEE, MMM d').format(seance.dateSeance)} at ${seance.heureDebut}',
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: const InputDecoration(
                hintText: 'Explain the reason for your absence...',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final reason = reasonController.text.trim();
              if (reason.isEmpty) return;
              final presence =
                  await attendance.declareAbsence(seance, user);
              if (presence != null) {
                await claims.submitClaim(
                  presenceId: presence.id,
                  studentId: user.id,
                  studentName: user.fullName,
                  matiereLabel: seance.matiereLabel ?? 'Course',
                  dateSeance: seance.dateSeance,
                  motif: '[Absence notice] $reason',
                );
                audit.log(
                  actor: user,
                  action: 'ABSENCE_NOTICE',
                  description:
                      'Declared an anticipated absence for ${seance.matiereLabel ?? 'a session'} with a justification claim.',
                  category: 'claims',
                  targetId: presence.id,
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Submit notice'),
          ),
        ],
      ),
    );
    reasonController.dispose();

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Absence notice submitted and forwarded for review.'),
      ),
    );
  }

  Future<void> _toggleDeclaration(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final timetable = context.read<TimetableProvider>();
    final audit = context.read<AuditProvider>();
    final user = auth.currentUser;
    if (user == null) return;

    final opening = !seance.autoDeclarationOuverte;
    String pin = '1234';

    if (opening) {
      final controller = TextEditingController(text: '1234');
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Open self-declaration'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Students will be able to confirm their presence with this PIN.',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(
                  labelText: 'Session PIN',
                  counterText: '',
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Open'),
            ),
          ],
        ),
      );
      pin = controller.text.trim().isEmpty ? '1234' : controller.text.trim();
      controller.dispose();
      if (confirmed != true) return;
    }

    await timetable.toggleAutoDeclaration(
      seance.id,
      opening,
      pin: pin,
      user: user,
    );

    audit.log(
      actor: user,
      action: opening ? 'DECLARATION_OPENED' : 'DECLARATION_CLOSED',
      description: opening
          ? 'Opened self-declaration for ${seance.matiereLabel ?? 'a session'} with a 4-digit PIN.'
          : 'Closed self-declaration for ${seance.matiereLabel ?? 'a session'}.',
      category: 'declarations',
      targetTable: 'seances',
      targetId: seance.id,
    );

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          opening
              ? 'Self-declaration opened with PIN $pin.'
              : 'Self-declaration closed.',
        ),
      ),
    );
  }
}
