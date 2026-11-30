import 'package:flutter_test/flutter_test.dart';
import 'package:gestion_absences_app/models/seance.dart';
import 'package:gestion_absences_app/models/user_profile.dart';
import 'package:gestion_absences_app/providers/attendance_provider.dart';
import 'package:gestion_absences_app/services/supabase_service.dart';

void main() {
  group('Attendance logic and business rules', () {
    late AttendanceProvider provider;
    late SupabaseService service;
    late UserProfile student;
    late Seance seanceWithPin;
    late Seance seanceClosed;

    setUp(() {
      SupabaseService.resetDemoData();
      service = SupabaseService();
      provider = AttendanceProvider(service: service);
      student = UserProfile(
        id: '77777777-7777-7777-7777-777777777771',
        email: 'iheb.najjar@dsi31.edu',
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
        salle: 'CS Lab 3',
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
        salle: 'CS Lab 3',
        status: 'planifiee',
        autoDeclarationOuverte: false,
      );
    });

    test('self-declaration fails when the PIN window is closed', () async {
      final success = await provider.autoDeclarePresence(seanceClosed, student);
      expect(success, false);
    });

    test('self-declaration rejects an incorrect PIN', () async {
      final success = await provider.autoDeclarePresence(
        seanceWithPin,
        student,
        pinEntered: '9999',
      );
      expect(success, false);
    });

    test('self-declaration succeeds with the correct PIN', () async {
      final success = await provider.autoDeclarePresence(
        seanceWithPin,
        student,
        pinEntered: '1234',
      );
      expect(success, true);

      await provider.loadPresencesForSeance(seanceWithPin.id);
      final presence = provider.seancePresences.firstWhere(
        (p) => p.etudiantId == student.id,
      );
      expect(presence.isSelfDeclared, true);
      expect(presence.isPresent, true);
      expect(presence.isPendingValidation, true);
    });

    test('teacher validation confirms a pending self-declaration', () async {
      await provider.autoDeclarePresence(
        seanceWithPin,
        student,
        pinEntered: '1234',
      );
      await provider.loadPresencesForSeance(seanceWithPin.id);
      final pending = provider.seancePresences.firstWhere(
        (p) => p.etudiantId == student.id,
      );

      await provider.validatePresence(
        presenceId: pending.id,
        status: 'present',
        validatorId: 'e1',
        seanceId: seanceWithPin.id,
        studentId: student.id,
      );

      final validated = provider.seancePresences.firstWhere(
        (p) => p.id == pending.id,
      );
      expect(validated.isPendingValidation, false);
      expect(validated.validatedBy, 'e1');
      expect(validated.status, 'present');
    });

    test('teacher roll call reuses the existing declaration record', () async {
      await provider.autoDeclarePresence(
        seanceWithPin,
        student,
        pinEntered: '1234',
      );
      await provider.loadPresencesForSeance(seanceWithPin.id);
      final before = provider.seancePresences.firstWhere(
        (p) => p.etudiantId == student.id,
      );

      await provider.markStudent(
        seanceId: seanceWithPin.id,
        studentId: student.id,
        studentName: student.fullName,
        status: 'retard',
        validatorId: 'e1',
        seance: seanceWithPin,
      );

      final after = provider.seancePresences.firstWhere(
        (p) => p.id == before.id,
      );
      expect(after.status, 'retard');
      expect(after.isSelfDeclared, true, reason: 'history is preserved');
      expect(after.isPendingValidation, false);
    });

    test('attendance rate stays bounded and risk uses unjustified absences',
        () async {
      await provider.loadPresencesForStudent(student.id);

      expect(provider.attendanceRate, inInclusiveRange(0, 100));
      expect(provider.isAtRisk(10), false);
      expect(
        provider.attendanceRate,
        closeTo(
          provider.totalSessions == 0
              ? 100
              : provider.totalAttended / provider.totalSessions * 100,
          0.001,
        ),
      );
    });
  });
}
