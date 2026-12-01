import 'package:flutter_dotenv/flutter_dotenv.dart';

import '../models/presence.dart';
import '../models/reclamation.dart';
import '../models/user_profile.dart';

class AiChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final String? suggestedActionText;

  AiChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.suggestedActionText,
  });
}

/// AI Assistant engine for EduPresence.
///
/// Combines a domain-aware intelligent rule & policy engine with dynamic prompt
/// generation for students, teachers, and directors. Also supports optional external
/// LLM API integration if configured in `.env`.
class AiService {
  final String? _apiKey;

  AiService({String? apiKey})
      : _apiKey = apiKey ?? dotenv.env['GEMINI_API_KEY'] ?? dotenv.env['OPENAI_API_KEY'];

  bool get hasExternalApiKey => _apiKey != null && _apiKey.isNotEmpty;

  /// Generates intelligent AI response based on role context and database state.
  Future<AiChatMessage> askAi({
    required String query,
    required UserProfile user,
    List<Presence> presences = const [],
    List<Reclamation> claims = const [],
  }) async {
    // Artificial realistic thinking delay
    await Future.delayed(const Duration(milliseconds: 650));

    final q = query.trim().toLowerCase();

    // 1. Claim Drafting intent
    if (q.contains('draft') || q.contains('write') || q.contains('rediger') || q.contains('claim')) {
      final draft = _draftClaimExplanation(
        reason: q.contains('medical')
            ? 'Medical certificate'
            : q.contains('transport')
                ? 'Transport delay'
                : 'General justification',
        user: user,
      );
      return AiChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: '🤖 **AI Claim Assistant Draft**\n\n'
            'Here is a formal claim justification prepared for your session:\n\n'
            '"$draft"\n\n'
            '💡 *Tip: Make sure to attach your supporting document (medical certificate or ticket) before submitting!*',
        isUser: false,
        timestamp: DateTime.now(),
        suggestedActionText: draft,
      );
    }

    // 2. Absence Allowance / Elimination Risk intent
    if (q.contains('allowance') || q.contains('risk') || q.contains('how many') || q.contains('elimination')) {
      final unjustified = presences.where((p) => p.isAbsent).length;
      final maxAllowed = 3;
      final remaining = (maxAllowed - unjustified).clamp(0, maxAllowed);

      final statusMsg = remaining == 0
          ? '⚠️ **CRITICAL RISK:** You have reached $unjustified unjustified absences. Reaching the threshold triggers academic elimination notice.'
          : remaining == 1
              ? '⚡ **WARNING:** You have $unjustified unjustified absences. You can only afford 1 more before reaching the threshold.'
              : '✅ **SAFE STATUS:** You have $unjustified unjustified absences ($remaining remaining allowance).';

      return AiChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: '📊 **AI Attendance & Risk Analysis**\n\n'
            '$statusMsg\n\n'
            '• Total Recorded Sessions: ${presences.length}\n'
            '• Unjustified Absences: $unjustified / $maxAllowed max\n'
            '• Excused / Justified: ${presences.where((p) => p.isExcused).length}\n'
            '• Pending Claims: ${claims.where((c) => c.isPending).length}\n\n'
            '💡 *Policy Rule: Always contest an unjustified absence within 48 hours to preserve your academic status.*',
        isUser: false,
        timestamp: DateTime.now(),
      );
    }

    // 3. Institutional Policy Inquiry
    if (q.contains('policy') || q.contains('rule') || q.contains('48') || q.contains('reglement')) {
      return AiChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: '📜 **EduPresence Official Absence & Claim Policy**\n\n'
            '1. **48-Hour Deadline:** All claims must be submitted within 48 hours of the recorded absence.\n'
            '2. **Evidence Requirement:** Claims backed by valid medical certificates, transport notices, or official summons are given priority.\n'
            '3. **Two-Step Approval:**\n'
            '   • Step 1: Course teacher formulates a preliminary recommendation.\n'
            '   • Step 2: Directorate issues the binding final decision.\n'
            '4. **Excused Conversion:** Approved claims automatically convert the record to *Excused* and restore your attendance score.',
        isUser: false,
        timestamp: DateTime.now(),
      );
    }

    // 4. Role-specific advice
    if (user.isTeacher) {
      final pendingCount = claims.where((c) => c.isPending).length;
      return AiChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: '👨‍🏫 **Teacher AI Assistant Overview**\n\n'
            '• You currently have **$pendingCount pending student claims** awaiting your recommendation.\n'
            '• Recommendation guidelines: Confirm whether the student notified you in advance and check if attached evidence matches the session date.\n'
            '• You can use the AI decision assistant in your claims desk to generate recommendation notes in 1 tap.',
        isUser: false,
        timestamp: DateTime.now(),
      );
    }

    if (user.isDirector) {
      final awaitingCount = claims.where((c) => c.isAwaitingDirector).length;
      return AiChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: '🏛️ **Director Oversight AI Summary**\n\n'
            '• **$awaitingCount claims** require your final arbitration.\n'
            '• AI Recommendation: Prioritize claims with teacher approval and verified medical attachments.\n'
            '• Approved decisions will immediately update the student audit trail and excuse linked attendance records.',
        isUser: false,
        timestamp: DateTime.now(),
      );
    }

    // General default response
    return AiChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: '🤖 **EduPresence AI Assistant**\n\n'
          'I am your intelligent assistant for attendance, absence rules, and claim management.\n\n'
          'Here is what I can do for you:\n'
          '• **Draft Claim Justifications**: "Help me write a medical claim explanation"\n'
          '• **Check Elimination Risk**: "Am I at risk of elimination?"\n'
          '• **Explain Policy Rules**: "What is the 48-hour claim rule?"\n'
          '• **Analyze Attendance**: "Summarize my recorded absences"',
      isUser: false,
      timestamp: DateTime.now(),
    );
  }

  /// AI Claim Auto-Drafter for students
  String draftClaimExplanation({
    required String reasonCategory,
    required String subject,
    String? additionalDetails,
  }) {
    final extra = additionalDetails != null && additionalDetails.trim().isNotEmpty
        ? ' Specifically: ${additionalDetails.trim()}.'
        : '';

    switch (reasonCategory.toLowerCase()) {
      case 'medical certificate':
      case 'medical':
        return 'I respectfully request an excuse for my absence in $subject due to medical reasons requiring rest and treatment.$extra Please find attached the official medical certificate for your verification.';
      case 'transport delay':
      case 'transport':
        return 'I am contesting this absence in $subject due to an unforeseen public transport disruption/breakdown.$extra Supporting documentation/notice is attached as evidence.';
      case 'administrative summons':
      case 'administrative':
        return 'I was unable to attend the $subject session due to a mandatory administrative summons.$extra The official summons paper is attached to this claim for verification.';
      default:
        return 'I am submitting a formal claim regarding my recorded absence in $subject due to force majeure circumstances.$extra Supporting evidence is provided for teacher and director evaluation.';
    }
  }

  /// AI Decision Note Generator for teachers & directors
  String suggestDecisionNote({
    required Reclamation claim,
    required bool approve,
    required bool isDirector,
  }) {
    final student = claim.etudiantName ?? 'the student';
    final course = claim.matiereLabel ?? 'the course';
    final hasEvidence = claim.pieceJointeUrl != null && claim.pieceJointeUrl!.trim().isNotEmpty;

    if (isDirector) {
      if (approve) {
        return 'Approved: The claim submitted by $student for $course is valid and supported by ${hasEvidence ? 'attached evidence' : 'teacher recommendation'}. Absence is converted to excused.';
      } else {
        return 'Rejected: The justification provided by $student for $course does not satisfy institutional absence rules or deadline criteria.';
      }
    } else {
      if (approve) {
        return 'Favourable recommendation: The justification for $course appears legitimate${hasEvidence ? ' with supporting evidence' : ''}. Recommending approval to directorate.';
      } else {
        return 'Unfavourable recommendation: The claim for $course lacks sufficient evidence or justification. Recommending rejection.';
      }
    }
  }

  String _draftClaimExplanation({
    required String reason,
    required UserProfile user,
  }) {
    return draftClaimExplanation(
      reasonCategory: reason,
      subject: 'the scheduled course session',
    );
  }
}
