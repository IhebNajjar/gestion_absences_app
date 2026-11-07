import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide Presence;
import '../models/user_profile.dart';
import '../models/seance.dart';
import '../models/presence.dart';
import '../models/reclamation.dart';

class SupabaseService {
  final SupabaseClient? _client;

  SupabaseService({SupabaseClient? client}) : _client = client ?? _getSupabaseClientSafely();

  static SupabaseClient? _getSupabaseClientSafely() {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  // --- PROFILES & AUTH ---
  Future<UserProfile?> getProfile(String email) async {
    final client = _client;
    if (client != null) {
      try {
        final res = await client.from('profiles').select().eq('email', email).maybeSingle();
        if (res != null) {
          return UserProfile.fromMap(res);
        }
      } catch (e) {
        debugPrint('Supabase getProfile error: $e');
      }
    }
    // Fallback de démonstration (offline/test)
    return _demoProfiles.firstWhere(
      (p) => p.email.toLowerCase() == email.toLowerCase(),
      orElse: () => UserProfile(
        id: '77777777-7777-7777-7777-777777777771',
        email: email,
        fullName: email.split('@').first.replaceAll('.', ' ').toUpperCase(),
        role: email.contains('prof')
            ? 'enseignant'
            : email.contains('directeur')
                ? 'directeur'
                : 'etudiant',
        classId: '11111111-1111-1111-1111-111111111111',
      ),
    );
  }

  // --- SÉANCES & EMPLOI DU TEMPS ---
  Future<List<Seance>> getSeances({
    DateTime? date,
    String? classId,
    String? enseignantId,
  }) async {
    final client = _client;
    if (client != null) {
      try {
        var query = client.from('seances').select('''
          *,
          matieres (code, label),
          classes (code, label),
          enseignant:profiles!enseignant_id (full_name)
        ''');

        if (date != null) {
          final dateStr = date.toIso8601String().split('T').first;
          query = query.eq('date_seance', dateStr);
        }
        if (classId != null) {
          query = query.eq('class_id', classId);
        }
        if (enseignantId != null) {
          query = query.eq('enseignant_id', enseignantId);
        }

        final res = await query.order('heure_debut', ascending: true);
        if (res.isNotEmpty) {
          return res.map((item) => Seance.fromMap(item)).toList();
        }
      } catch (e) {
        debugPrint('Supabase getSeances error: $e');
      }
    }
    return _demoSeances;
  }

  Future<void> updateSeanceStatus(
    String seanceId, {
    String? status,
    bool? autoDeclaration,
    String? codePin,
  }) async {
    final client = _client;
    final updates = <String, dynamic>{};
    if (status != null) updates['status'] = status;
    if (autoDeclaration != null) updates['auto_declaration_ouverte'] = autoDeclaration;
    if (codePin != null) updates['code_pin'] = codePin;

    if (client != null && updates.isNotEmpty) {
      try {
        await client.from('seances').update(updates).eq('id', seanceId);
      } catch (e) {
        debugPrint('Supabase updateSeanceStatus error: $e');
      }
    }

    final idx = _demoSeances.indexWhere((s) => s.id == seanceId);
    if (idx != -1) {
      final s = _demoSeances[idx];
      _demoSeances[idx] = Seance(
        id: s.id,
        matiereId: s.matiereId,
        matiereCode: s.matiereCode,
        matiereLabel: s.matiereLabel,
        enseignantId: s.enseignantId,
        enseignantName: s.enseignantName,
        classId: s.classId,
        classCode: s.classCode,
        dateSeance: s.dateSeance,
        heureDebut: s.heureDebut,
        heureFin: s.heureFin,
        salle: s.salle,
        status: status ?? s.status,
        autoDeclarationOuverte: autoDeclaration ?? s.autoDeclarationOuverte,
        codePin: codePin ?? s.codePin,
      );
    }
  }

  // --- PRÉSENCES & ASSIDUITÉ ---
  Future<List<Presence>> getPresencesForSeance(String seanceId) async {
    final client = _client;
    if (client != null) {
      try {
        final res = await client
            .from('presences')
            .select('''
              *,
              etudiant:profiles!etudiant_id (full_name)
            ''')
            .eq('seance_id', seanceId);
        if (res.isNotEmpty) {
          return res.map((item) => Presence.fromMap(item)).toList();
        }
      } catch (e) {
        debugPrint('Supabase getPresencesForSeance error: $e');
      }
    }
    return _demoPresences.where((p) => p.seanceId == seanceId).toList();
  }

  Future<List<Presence>> getPresencesForStudent(String studentId) async {
    final client = _client;
    if (client != null) {
      try {
        final res = await client
            .from('presences')
            .select()
            .eq('etudiant_id', studentId)
            .order('declared_at', ascending: false);
        if (res.isNotEmpty) {
          return res.map((item) => Presence.fromMap(item)).toList();
        }
      } catch (e) {
        debugPrint('Supabase getPresencesForStudent error: $e');
      }
    }
    return _demoPresences.where((p) => p.etudiantId == studentId).toList();
  }

  Future<void> savePresence(Presence presence) async {
    final client = _client;
    if (client != null) {
      try {
        await client.from('presences').upsert(presence.toMap());
      } catch (e) {
        debugPrint('Supabase savePresence error: $e');
      }
    }
    _demoPresences.removeWhere(
      (p) => p.seanceId == presence.seanceId && p.etudiantId == presence.etudiantId,
    );
    _demoPresences.add(presence);
  }

  // --- RÉCLAMATIONS ---
  Future<List<Reclamation>> getReclamations({String? studentId}) async {
    final client = _client;
    if (client != null) {
      try {
        var query = client.from('reclamations').select('''
          *,
          etudiant:profiles!etudiant_id (full_name)
        ''');
        if (studentId != null) {
          query = query.eq('etudiant_id', studentId);
        }
        final res = await query.order('created_at', ascending: false);
        if (res.isNotEmpty) {
          return res.map((item) => Reclamation.fromMap(item)).toList();
        }
      } catch (e) {
        debugPrint('Supabase getReclamations error: $e');
      }
    }
    if (studentId != null) {
      return _demoReclamations.where((r) => r.etudiantId == studentId).toList();
    }
    return _demoReclamations;
  }

  Future<void> submitReclamation(Reclamation reclamation) async {
    final client = _client;
    if (client != null) {
      try {
        await client.from('reclamations').insert(reclamation.toMap());
      } catch (e) {
        debugPrint('Supabase submitReclamation error: $e');
      }
    }
    _demoReclamations.add(reclamation);
  }

  Future<void> updateReclamation(Reclamation reclamation) async {
    final client = _client;
    if (client != null) {
      try {
        await client.from('reclamations').update(reclamation.toMap()).eq('id', reclamation.id);
      } catch (e) {
        debugPrint('Supabase updateReclamation error: $e');
      }
    }
    final idx = _demoReclamations.indexWhere((r) => r.id == reclamation.id);
    if (idx != -1) {
      _demoReclamations[idx] = reclamation;
    }
  }

  // --- DONNÉES DE DÉMONSTRATION INTÉGRÉES ---
  static final List<UserProfile> _demoProfiles = [
    UserProfile(
      id: '77777777-7777-7777-7777-777777777771',
      email: 'iheb.najjar@dsi31.tn',
      fullName: 'Iheb Najjar',
      role: 'etudiant',
      classId: '11111111-1111-1111-1111-111111111111',
    ),
    UserProfile(
      id: '88888888-8888-8888-8888-888888888888',
      email: 'prof@dsi31.tn',
      fullName: 'Pr. Yassine Trabelsi',
      role: 'enseignant',
    ),
    UserProfile(
      id: '99999999-9999-9999-9999-999999999999',
      email: 'directeur@dsi31.tn',
      fullName: 'Dr. Moncef Ben Salem',
      role: 'directeur',
    ),
  ];

  static final List<Seance> _demoSeances = [
    Seance(
      id: 's0000001-0000-0000-0000-000000000001',
      matiereId: 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
      matiereCode: 'MOB-CROSS',
      matiereLabel: 'Développement Cross-Platform (Flutter)',
      enseignantId: '88888888-8888-8888-8888-888888888888',
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: '11111111-1111-1111-1111-111111111111',
      classCode: 'DSI31',
      dateSeance: DateTime.now(),
      heureDebut: '08:30',
      heureFin: '10:00',
      salle: 'Lab Info 3',
      status: 'en_cours',
      autoDeclarationOuverte: true,
      codePin: '1234',
    ),
    Seance(
      id: 's0000002-0000-0000-0000-000000000002',
      matiereId: 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
      matiereCode: 'MOB-CROSS',
      matiereLabel: 'Développement Cross-Platform (Flutter)',
      enseignantId: '88888888-8888-8888-8888-888888888888',
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: '11111111-1111-1111-1111-111111111111',
      classCode: 'DSI31',
      dateSeance: DateTime.now(),
      heureDebut: '10:15',
      heureFin: '11:45',
      salle: 'Lab Info 3',
      status: 'planifiee',
      autoDeclarationOuverte: false,
    ),
    Seance(
      id: 's0000003-0000-0000-0000-000000000003',
      matiereId: 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',
      matiereCode: 'DEV-WEB',
      matiereLabel: 'Développement Web & Frameworks',
      enseignantId: '88888888-8888-8888-8888-888888888888',
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: '11111111-1111-1111-1111-111111111111',
      classCode: 'DSI31',
      dateSeance: DateTime.now().add(const Duration(days: 1)),
      heureDebut: '08:30',
      heureFin: '10:00',
      salle: 'Amphi B',
      status: 'planifiee',
    ),
    Seance(
      id: 's0000004-0000-0000-0000-000000000004',
      matiereId: 'cccccccc-cccc-cccc-cccc-cccccccccccc',
      matiereCode: 'CLOUD-OPS',
      matiereLabel: 'Cloud Computing & DevOps',
      enseignantId: '88888888-8888-8888-8888-888888888888',
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: '11111111-1111-1111-1111-111111111111',
      classCode: 'DSI31',
      dateSeance: DateTime.now().add(const Duration(days: 2)),
      heureDebut: '14:00',
      heureFin: '15:30',
      salle: 'Salle 204',
      status: 'planifiee',
    ),
  ];

  static final List<Presence> _demoPresences = [
    Presence(
      id: 'p0000001-0000-0000-0000-000000000001',
      seanceId: 's0000001-0000-0000-0000-000000000001',
      etudiantId: '77777777-7777-7777-7777-777777777771',
      etudiantName: 'Iheb Najjar',
      status: 'present',
      declarationType: 'auto_declare',
      declaredAt: DateTime.now().subtract(const Duration(minutes: 15)),
      validatedAt: DateTime.now(),
    ),
    Presence(
      id: 'p0000002-0000-0000-0000-000000000002',
      seanceId: 's0000001-0000-0000-0000-000000000001',
      etudiantId: '77777777-7777-7777-7777-777777777772',
      etudiantName: 'Sarah Khalil',
      status: 'retard',
      declarationType: 'enseignant',
      declaredAt: DateTime.now().subtract(const Duration(minutes: 10)),
      validatedAt: DateTime.now(),
    ),
    Presence(
      id: 'p0000003-0000-0000-0000-000000000001',
      seanceId: 's0000001-0000-0000-0000-000000000001',
      etudiantId: '77777777-7777-7777-7777-777777777773',
      etudiantName: 'Ahmed Mansour',
      status: 'absent',
      declarationType: 'enseignant',
      declaredAt: DateTime.now().subtract(const Duration(minutes: 5)),
      validatedAt: DateTime.now(),
    ),
  ];

  static final List<Reclamation> _demoReclamations = [
    Reclamation(
      id: 'rec00001-0000-0000-0000-000000000001',
      presenceId: 'p0000003-0000-0000-0000-000000000001',
      etudiantId: '77777777-7777-7777-7777-777777777773',
      etudiantName: 'Ahmed Mansour',
      matiereLabel: 'Développement Cross-Platform (Flutter)',
      dateSeance: DateTime.now(),
      motif: 'Retard de train SNCFT, justificatif de transport fourni.',
      status: 'avis_enseignant',
      avisEnseignant: 'Avis favorable, étudiant sérieux.',
      createdAt: DateTime.now().subtract(const Duration(hours: 2)),
    ),
  ];
}
