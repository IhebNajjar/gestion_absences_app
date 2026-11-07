import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_absences_app/models/seance.dart';
import 'package:gestion_absences_app/models/user_profile.dart';
import 'package:gestion_absences_app/providers/attendance_provider.dart';
import 'package:gestion_absences_app/services/supabase_service.dart';

void main() {
  group('Attendance Logic & Business Rules Tests', () {
    late AttendanceProvider provider;
    late UserProfile student;
    late Seance seanceWithPin;
    late Seance seanceClosed;

    setUp(() {
      provider = AttendanceProvider(service: SupabaseService());
      student = UserProfile(
        id: '77777777-7777-7777-7777-777777777771',
        email: 'iheb.najjar@dsi31.tn',
        fullName: 'Iheb Najjar',
        role: 'etudiant',
      );

      seanceWithPin = Seance(
        id: 's1',
        matiereId: 'm1',
        enseignantId: 'e1',
        classId: 'c1',
        dateSeance: DateTime.now(),
        heureDebut: '08:30',
        heureFin: '10:00',
        salle: 'Lab 3',
        status: 'en_cours',
        autoDeclarationOuverte: true,
        codePin: '1234',
      );

      seanceClosed = Seance(
        id: 's2',
        matiereId: 'm1',
        enseignantId: 'e1',
        classId: 'c1',
        dateSeance: DateTime.now(),
        heureDebut: '10:15',
        heureFin: '11:45',
        salle: 'Lab 3',
        status: 'planifiee',
        autoDeclarationOuverte: false,
      );
    });

    test('autoDeclarePresence should fail if declaration is closed', () async {
      final success = await provider.autoDeclarePresence(seanceClosed, student);
      expect(success, false);
    });

    test('autoDeclarePresence should reject incorrect PIN', () async {
      final success = await provider.autoDeclarePresence(
        seanceWithPin,
        student,
        pinEntered: '9999',
      );
      expect(success, false);
    });

    test('autoDeclarePresence should succeed with correct PIN', () async {
      final success = await provider.autoDeclarePresence(
        seanceWithPin,
        student,
        pinEntered: '1234',
      );
      expect(success, true);
    });

    test('Attendance rate calculation and elimination risk detection', () async {
      await provider.loadPresencesForStudent(student.id);

      // Verify that rate is bounded between 0 and 100
      expect(provider.attendanceRate >= 0 && provider.attendanceRate <= 100, true);

      // Total absences should check against threshold
      expect(provider.isAtRisk(10), false);
    });
  });
}
