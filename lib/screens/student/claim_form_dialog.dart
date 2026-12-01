import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/presence.dart';
import '../../models/reclamation.dart';
import '../../models/user_profile.dart';
import '../../providers/ai_assistant_provider.dart';
import '../../providers/audit_provider.dart';
import '../../providers/claim_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/evidence_viewer.dart';

class ClaimFormDialog extends StatefulWidget {
  final UserProfile student;
  final List<Presence> absences;
  final Presence? initialPresence;

  const ClaimFormDialog({
    super.key,
    required this.student,
    required this.absences,
    this.initialPresence,
  });

  @override
  State<ClaimFormDialog> createState() => _ClaimFormDialogState();
}

class _ClaimFormDialogState extends State<ClaimFormDialog> {
  final _detailsController = TextEditingController();
  final _picker = ImagePicker();
  String _reason = 'Medical certificate';
  String? _attachmentName;
  String? _presenceId;
  bool _submitting = false;

  static const _reasons = [
    'Medical certificate',
    'Transport delay',
    'Administrative summons',
    'Teacher entry error',
    'Other force majeure',
  ];

  @override
  void initState() {
    super.initState();
    _presenceId = widget.initialPresence?.id ??
        (widget.absences.isNotEmpty ? widget.absences.first.id : null);
  }

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _pickEvidence() async {
    try {
      final file = await _picker.pickImage(source: ImageSource.gallery);
      if (file != null) {
        setState(() => _attachmentName = file.name);
        return;
      }
    } catch (_) {}
    if (!mounted) return;
    _showAttachmentOptionsDialog();
  }

  void _showAttachmentOptionsDialog() {
    final customController = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Select Evidence Document'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Choose a standard evidence document or enter a file name / URL:',
              style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            ListTile(
              dense: true,
              leading: const Icon(Icons.medical_services_outlined, color: AppColors.danger),
              title: const Text('medical_certificate.pdf'),
              subtitle: const Text('Doctor note or hospital discharge summary'),
              onTap: () {
                setState(() => _attachmentName = 'https://storage.supabase.co/evidence/flu-certificate.pdf');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              dense: true,
              leading: const Icon(Icons.directions_subway_outlined, color: AppColors.warning),
              title: const Text('transport_notice.pdf'),
              subtitle: const Text('Public transport delay or breakdown notice'),
              onTap: () {
                setState(() => _attachmentName = 'https://storage.supabase.co/evidence/metro-notice.pdf');
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              dense: true,
              leading: const Icon(Icons.gavel_outlined, color: AppColors.info),
              title: const Text('administrative_summons.pdf'),
              subtitle: const Text('Official court or administration summons'),
              onTap: () {
                setState(() => _attachmentName = 'https://storage.supabase.co/evidence/admission-slip.pdf');
                Navigator.pop(ctx);
              },
            ),
            const SizedBox(height: 8),
            TextField(
              controller: customController,
              decoration: const InputDecoration(
                labelText: 'Or enter custom file path / URL',
                hintText: 'e.g., certificate_2025.png',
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
            onPressed: () {
              final text = customController.text.trim();
              if (text.isNotEmpty) {
                setState(() => _attachmentName = text);
              }
              Navigator.pop(ctx);
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    final details = _detailsController.text.trim();
    if (_presenceId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Select the absence you want to contest.')),
      );
      return;
    }
    if (details.length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please provide a clear explanation (at least 10 characters).'),
        ),
      );
      return;
    }

    Presence? selected;
    for (final presence in widget.absences) {
      if (presence.id == _presenceId) {
        selected = presence;
        break;
      }
    }

    setState(() => _submitting = true);
    try {
      await context.read<ClaimProvider>().submitClaim(
            presenceId: _presenceId!,
            studentId: widget.student.id,
            studentName: widget.student.fullName,
            matiereLabel: selected?.matiereLabel ?? 'Course',
            dateSeance: selected?.seanceDate ?? DateTime.now(),
            motif: '[$_reason] $details',
            pieceJointeUrl: _attachmentName,
          );
      if (!mounted) return;
      context.read<AuditProvider>().log(
            actor: widget.student,
            action: 'CLAIM_SUBMITTED',
            description:
                'Submitted a $_reason claim for ${selected?.matiereLabel ?? 'a session'}.',
            category: 'claims',
            targetTable: 'reclamations',
            targetId: _presenceId,
          );
      if (mounted) Navigator.pop(context, true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final noAbsences = widget.absences.isEmpty;

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: const Icon(
                      Icons.campaign_outlined,
                      color: AppColors.primary,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Submit an absence claim',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          'The teacher reviews first, then the director decides.',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, size: 18),
                  ),
                ],
              ),
              const Divider(height: 26),
              if (noAbsences)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.2),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline,
                          color: AppColors.warning, size: 18),
                      SizedBox(width: 9),
                      Expanded(
                        child: Text(
                          'There is no unjustified absence to contest. Use “Declare absence” from a session to notify an anticipated absence.',
                          style: TextStyle(fontSize: 11.5, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                const Text(
                  'Absence record',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _presenceId,
                  isExpanded: true,
                  items: widget.absences.map((presence) {
                    final date = presence.seanceDate ??
                        DateTime.tryParse(presence.seanceId) ??
                        DateTime.now();
                    return DropdownMenuItem(
                      value: presence.id,
                      child: Text(
                        '${presence.matiereLabel ?? 'Course'} • '
                        '${DateFormat('MMM d').format(date)} • ${presence.statusLabel}',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                    );
                  }).toList(),
                  onChanged: (value) => setState(() => _presenceId = value),
                ),
              ],
              const SizedBox(height: 16),
              const Text(
                'Reason category',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              DropdownButtonFormField<String>(
                initialValue: _reason,
                items: _reasons
                    .map(
                      (reason) => DropdownMenuItem(
                        value: reason,
                        child: Text(reason, style: const TextStyle(fontSize: 12)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _reason = value);
                },
              ),
              const SizedBox(height: 16),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  const Text(
                    'Detailed explanation',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  TextButton.icon(
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                    icon: const Icon(Icons.auto_awesome, size: 14, color: AppColors.primary),
                    label: const Text(
                      '✨ AI Auto-Draft',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: AppColors.primary),
                    ),
                    onPressed: () {
                      Presence? selected;
                      for (final presence in widget.absences) {
                        if (presence.id == _presenceId) {
                          selected = presence;
                          break;
                        }
                      }
                      final draft = context.read<AiAssistantProvider>().draftClaimExplanation(
                            reasonCategory: _reason,
                            subject: selected?.matiereLabel ?? 'Course session',
                            additionalDetails: _detailsController.text.trim(),
                          );
                      setState(() => _detailsController.text = draft);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          backgroundColor: AppColors.primary,
                          content: Text('✨ Explanation drafted by EduPresence AI Copilot!'),
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 4),
              TextField(
                controller: _detailsController,
                maxLines: 4,
                decoration: const InputDecoration(
                  hintText:
                      'Describe the circumstances and reference the supporting evidence...',
                ),
              ),
              const SizedBox(height: 16),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: noAbsences ? null : _pickEvidence,
                child: Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFD),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _attachmentName == null
                            ? Icons.attach_file
                            : Icons.check_circle,
                        size: 18,
                        color: _attachmentName == null
                            ? AppColors.textSecondary
                            : AppColors.success,
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _attachmentName ?? 'Attach supporting evidence',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              _attachmentName == null
                                  ? 'Medical certificate, transport receipt, summons...'
                                  : 'File selected and will be referenced in the claim.',
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (_attachmentName != null) ...[
                        TextButton(
                          onPressed: () {
                            showEvidenceViewerDialog(
                              context,
                              claim: Reclamation(
                                id: 'PREVIEW',
                                presenceId: _presenceId ?? '',
                                etudiantId: widget.student.id,
                                etudiantName: widget.student.fullName,
                                matiereLabel: 'Preview Session',
                                dateSeance: DateTime.now(),
                                motif: _detailsController.text.trim().isNotEmpty
                                    ? _detailsController.text.trim()
                                    : 'Supporting evidence preview',
                                pieceJointeUrl: _attachmentName,
                                createdAt: DateTime.now(),
                              ),
                            );
                          },
                          child: const Text('Preview'),
                        ),
                        TextButton(
                          onPressed: () => setState(() => _attachmentName = null),
                          child: const Text('Remove'),
                        ),
                      ] else
                        const Text(
                          'Browse',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton.icon(
                    onPressed: (_submitting || noAbsences) ? null : _submit,
                    icon: _submitting
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.send_outlined, size: 16),
                    label: Text(_submitting ? 'Submitting...' : 'Submit claim'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
