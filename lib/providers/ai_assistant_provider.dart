import 'package:flutter/material.dart';

import '../models/presence.dart';
import '../models/reclamation.dart';
import '../models/user_profile.dart';
import '../services/ai_service.dart';

class AiAssistantProvider extends ChangeNotifier {
  final AiService _aiService;
  final List<AiChatMessage> _messages = [];
  bool _isThinking = false;

  AiAssistantProvider({AiService? aiService})
      : _aiService = aiService ?? AiService() {
    _messages.add(
      AiChatMessage(
        id: 'welcome',
        text: '👋 **Hello! I am your EduPresence AI Copilot.**\n\n'
            'Ask me anything about attendance rules, claim writing, or elimination risks!',
        isUser: false,
        timestamp: DateTime.now(),
      ),
    );
  }

  List<AiChatMessage> get messages => List.unmodifiable(_messages);
  bool get isThinking => _isThinking;

  Future<void> askAi({
    required String query,
    required UserProfile user,
    List<Presence> presences = const [],
    List<Reclamation> claims = const [],
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return;

    // Add user message
    _messages.add(
      AiChatMessage(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        text: trimmed,
        isUser: true,
        timestamp: DateTime.now(),
      ),
    );
    _isThinking = true;
    notifyListeners();

    try {
      final response = await _aiService.askAi(
        query: trimmed,
        user: user,
        presences: presences,
        claims: claims,
      );
      _messages.add(response);
    } catch (e) {
      _messages.add(
        AiChatMessage(
          id: DateTime.now().millisecondsSinceEpoch.toString(),
          text: '⚠️ Could not process AI request: $e',
          isUser: false,
          timestamp: DateTime.now(),
        ),
      );
    } finally {
      _isThinking = false;
      notifyListeners();
    }
  }

  String draftClaimExplanation({
    required String reasonCategory,
    required String subject,
    String? additionalDetails,
  }) {
    return _aiService.draftClaimExplanation(
      reasonCategory: reasonCategory,
      subject: subject,
      additionalDetails: additionalDetails,
    );
  }

  String suggestDecisionNote({
    required Reclamation claim,
    required bool approve,
    required bool isDirector,
  }) {
    return _aiService.suggestDecisionNote(
      claim: claim,
      approve: approve,
      isDirector: isDirector,
    );
  }

  void clearChat() {
    _messages.clear();
    _messages.add(
      AiChatMessage(
        id: 'welcome',
        text: '👋 **Chat cleared.** How can I assist you with EduPresence today?',
        isUser: false,
        timestamp: DateTime.now(),
      ),
    );
    notifyListeners();
  }
}
