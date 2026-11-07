import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_absences_app/models/user_profile.dart';
import 'package:gestion_absences_app/models/seance.dart';
import 'package:gestion_absences_app/models/presence.dart';
import 'package:gestion_absences_app/models/reclamation.dart';

void main() {
  group('Models Unit Tests', () {
    test('UserProfile role getters should work correctly', () {
      final student = UserProfile(
        id: '1',
        email: 'iheb@dsi31.tn',
        fullName: 'Iheb Najjar',
        role: 'etudiant',
      );
      expect(student.isStudent, true);
      expect(student.isTeacher, false);
      expect(student.isDirector, false);

      final teacher = UserProfile(
        id: '2',
        email: 'prof@dsi31.tn',
        fullName: 'Pr. Yassine',
        role: 'enseignant',
      );
      expect(teacher.isTeacher, true);

      final director = UserProfile(
        id: '3',
        email: 'directeur@dsi31.tn',
        fullName: 'Dr. Moncef',
        role: 'directeur',
      );
      expect(director.isDirector, true);
    });

    test('Seance fromMap should deserialize correctly', () {
      final map = {
        'id': 's1',
        'matiere_id': 'm1',
        'matiere_label': 'Développement Cross-Platform',
        'matiere_code': 'MOB-CROSS',
        'enseignant_id': 'e1',
        'enseignant_name': 'Pr. Yassine',
        'class_id': 'c1',
        'class_code': 'DSI31',
        'date_seance': '2026-11-10',
        'heure_debut': '08:30:00',
        'heure_fin': '10:00:00',
        'salle': 'Lab Info 3',
        'status': 'en_cours',
        'auto_declaration_ouverte': true,
        'code_pin': '1234',
      };

      final seance = Seance.fromMap(map);
      expect(seance.id, 's1');
      expect(seance.matiereCode, 'MOB-CROSS');
      expect(seance.salle, 'Lab Info 3');
      expect(seance.isOngoing, true);
      expect(seance.autoDeclarationOuverte, true);
      expect(seance.codePin, '1234');
    });

    test('Presence status helper getters should report accurately', () {
      final p1 = Presence(
        id: 'p1',
        seanceId: 's1',
        etudiantId: 'e1',
        status: 'present',
        declaredAt: DateTime.now(),
      );
      expect(p1.isPresent, true);
      expect(p1.isAbsent, false);

      final p2 = Presence(
        id: 'p2',
        seanceId: 's1',
        etudiantId: 'e1',
        status: 'absent',
        declaredAt: DateTime.now(),
      );
      expect(p2.isAbsent, true);

      final p3 = Presence(
        id: 'p3',
        seanceId: 's1',
        etudiantId: 'e1',
        status: 'justifie',
        declaredAt: DateTime.now(),
      );
      expect(p3.isExcused, true);
    });

    test('Reclamation lifecycle statuses should evaluate correctly', () {
      final rec = Reclamation(
        id: 'r1',
        presenceId: 'p1',
        etudiantId: 'e1',
        motif: 'Maladie certificat médical',
        status: 'validee',
        createdAt: DateTime.now(),
      );
      expect(rec.isAccepted, true);
      expect(rec.isPending, false);
      expect(rec.isRejected, false);
    });
  });
}
