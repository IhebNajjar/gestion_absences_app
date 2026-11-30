import '../models/audit_log.dart';
import '../models/matiere.dart';
import '../models/presence.dart';
import '../models/reclamation.dart';
import '../models/seance.dart';
import '../models/user_profile.dart';

/// Stable identifiers used across the demo dataset and the Supabase seeds.
class DemoIds {
  const DemoIds._();

  static const classId = '11111111-1111-1111-1111-111111111111';
  static const teacher = '88888888-8888-8888-8888-888888888888';
  static const director = '99999999-9999-9999-9999-999999999999';

  static const iheb = '77777777-7777-7777-7777-777777777771';
  static const sarah = '77777777-7777-7777-7777-777777777772';
  static const ahmed = '77777777-7777-7777-7777-777777777773';
  static const mariem = '77777777-7777-7777-7777-777777777774';
  static const nour = '77777777-7777-7777-7777-777777777775';
  static const omar = '77777777-7777-7777-7777-777777777776';
  static const leila = '77777777-7777-7777-7777-777777777777';
  static const youssef = '77777777-7777-7777-7777-777777777778';
  static const salma = '77777777-7777-7777-7777-777777777779';
  static const karim = '77777777-7777-7777-7777-777777777780';
  static const ines = '77777777-7777-7777-7777-777777777781';
  static const mehdi = '77777777-7777-7777-7777-777777777782';
  static const rania = '77777777-7777-7777-7777-777777777783';
  static const walid = '77777777-7777-7777-7777-777777777784';

  static const flutter = 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa';
  static const web = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb';
  static const cloud = 'cccccccc-cccc-cccc-cccc-cccccccccccc';
  static const english = 'dddddddd-dddd-dddd-dddd-dddddddddddd';
  static const database = 'eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee';
  static const uiux = 'ffffffff-ffff-ffff-ffff-ffffffffffff';

  // Past sessions, oldest first.
  static const pastFlutter = '20000000-0000-0000-0000-000000000001';
  static const pastEnglish = '20000000-0000-0000-0000-000000000002';
  static const pastWeb = '20000000-0000-0000-0000-000000000003';
  static const pastCloud = '20000000-0000-0000-0000-000000000004';
  static const pastDatabase = '20000000-0000-0000-0000-000000000005';
  static const pastFlutter2 = '20000000-0000-0000-0000-000000000006';
  static const pastUiux = '20000000-0000-0000-0000-000000000007';
  static const pastWeb2 = '20000000-0000-0000-0000-000000000008';
  static const pastEnglish2 = '20000000-0000-0000-0000-000000000009';
  static const pastCloud2 = '20000000-0000-0000-0000-000000000010';
  static const pastDatabase2 = '20000000-0000-0000-0000-000000000011';
  static const pastFlutter3 = '20000000-0000-0000-0000-000000000012';
  static const pastWeb3 = '20000000-0000-0000-0000-000000000013';

  // Today.
  static const todayFlutter = '20000000-0000-0000-0000-000000000014';
  static const todayWeb = '20000000-0000-0000-0000-000000000015';
  static const todayCloud = '20000000-0000-0000-0000-000000000016';

  // Upcoming sessions.
  static const tomorrowEnglish = '20000000-0000-0000-0000-000000000017';
  static const tomorrowUiux = '20000000-0000-0000-0000-000000000018';
  static const afterTomorrowFlutter = '20000000-0000-0000-0000-000000000019';
  static const afterTomorrowDatabase = '20000000-0000-0000-0000-000000000020';
  static const afterTomorrowWeb = '20000000-0000-0000-0000-000000000021';
}

/// A self-contained demo dataset used when Supabase is unavailable or empty.
///
/// The demo is intentionally rich: a full week of sessions, fourteen student
/// accounts, attendance history for every recorded session, claims at every
/// stage of the workflow and a seeded audit trail. This makes every screen
/// meaningful without any backend setup.
class DemoData {
  const DemoData._();

  static DateTime _day(int offset) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day).add(Duration(days: offset));
  }

  static DateTime _ago({int days = 0, int hours = 0, int minutes = 0}) {
    return DateTime.now()
        .subtract(Duration(days: days, hours: hours, minutes: minutes));
  }

  static final List<UserProfile> profiles = [
    UserProfile(
      id: DemoIds.director,
      email: 'director@dsi31.edu',
      fullName: 'Dr. Moncef Ben Salem',
      role: 'directeur',
    ),
    UserProfile(
      id: DemoIds.teacher,
      email: 'yassine.trabelsi@dsi31.edu',
      fullName: 'Pr. Yassine Trabelsi',
      role: 'enseignant',
    ),
    UserProfile(
      id: DemoIds.iheb,
      email: 'iheb.najjar@dsi31.edu',
      fullName: 'Iheb Najjar',
      role: 'etudiant',
      classId: DemoIds.classId,
    ),
    UserProfile(
      id: DemoIds.sarah,
      email: 'sarah.khalil@dsi31.edu',
      fullName: 'Sarah Khalil',
      role: 'etudiant',
      classId: DemoIds.classId,
    ),
    UserProfile(
      id: DemoIds.ahmed,
      email: 'ahmed.mansour@dsi31.edu',
      fullName: 'Ahmed Mansour',
      role: 'etudiant',
      classId: DemoIds.classId,
    ),
    UserProfile(
      id: DemoIds.mariem,
      email: 'mariem.ayadi@dsi31.edu',
      fullName: 'Mariem Ayadi',
      role: 'etudiant',
      classId: DemoIds.classId,
    ),
    UserProfile(
      id: DemoIds.nour,
      email: 'nour.benamor@dsi31.edu',
      fullName: 'Nour Ben Amor',
      role: 'etudiant',
      classId: DemoIds.classId,
    ),
    UserProfile(
      id: DemoIds.omar,
      email: 'omar.gharbi@dsi31.edu',
      fullName: 'Omar Gharbi',
      role: 'etudiant',
      classId: DemoIds.classId,
    ),
    UserProfile(
      id: DemoIds.leila,
      email: 'leila.haddad@dsi31.edu',
      fullName: 'Leila Haddad',
      role: 'etudiant',
      classId: DemoIds.classId,
    ),
    UserProfile(
      id: DemoIds.youssef,
      email: 'youssef.benali@dsi31.edu',
      fullName: 'Youssef Ben Ali',
      role: 'etudiant',
      classId: DemoIds.classId,
    ),
    UserProfile(
      id: DemoIds.salma,
      email: 'salma.bouzid@dsi31.edu',
      fullName: 'Salma Bouzid',
      role: 'etudiant',
      classId: DemoIds.classId,
    ),
    UserProfile(
      id: DemoIds.karim,
      email: 'karim.jaziri@dsi31.edu',
      fullName: 'Karim Jaziri',
      role: 'etudiant',
      classId: DemoIds.classId,
    ),
    UserProfile(
      id: DemoIds.ines,
      email: 'ines.ferchichi@dsi31.edu',
      fullName: 'Ines Ferchichi',
      role: 'etudiant',
      classId: DemoIds.classId,
    ),
    UserProfile(
      id: DemoIds.mehdi,
      email: 'mehdi.chaabane@dsi31.edu',
      fullName: 'Mehdi Chaabane',
      role: 'etudiant',
      classId: DemoIds.classId,
    ),
    UserProfile(
      id: DemoIds.rania,
      email: 'rania.khelifi@dsi31.edu',
      fullName: 'Rania Khelifi',
      role: 'etudiant',
      classId: DemoIds.classId,
    ),
    UserProfile(
      id: DemoIds.walid,
      email: 'walid.sassi@dsi31.edu',
      fullName: 'Walid Sassi',
      role: 'etudiant',
      classId: DemoIds.classId,
    ),
  ];

  static UserProfile get student =>
      profiles.firstWhere((p) => p.id == DemoIds.iheb);
  static UserProfile get teacher =>
      profiles.firstWhere((p) => p.id == DemoIds.teacher);
  static UserProfile get director =>
      profiles.firstWhere((p) => p.id == DemoIds.director);

  static List<UserProfile> get students =>
      profiles.where((p) => p.isStudent).toList();

  static final List<Matiere> matieres = [
    Matiere(
      id: DemoIds.flutter,
      code: 'MOB-CROSS',
      label: 'Cross-Platform Development (Flutter)',
      coefficient: 3,
      maxAbsencesAllowed: 3,
    ),
    Matiere(
      id: DemoIds.web,
      code: 'DEV-WEB',
      label: 'Web Development & Frameworks',
      coefficient: 3,
      maxAbsencesAllowed: 3,
    ),
    Matiere(
      id: DemoIds.cloud,
      code: 'CLOUD-OPS',
      label: 'Cloud Computing & DevOps',
      coefficient: 2,
      maxAbsencesAllowed: 2,
    ),
    Matiere(
      id: DemoIds.english,
      code: 'ANG-PRO',
      label: 'Professional English',
      coefficient: 1,
      maxAbsencesAllowed: 2,
    ),
    Matiere(
      id: DemoIds.database,
      code: 'DB-SQL',
      label: 'Database Systems & SQL',
      coefficient: 2,
      maxAbsencesAllowed: 3,
    ),
    Matiere(
      id: DemoIds.uiux,
      code: 'UI-UX',
      label: 'UI/UX Design',
      coefficient: 2,
      maxAbsencesAllowed: 2,
    ),
  ];

  static final List<Seance> seances = [
    Seance(
      id: DemoIds.pastFlutter,
      matiereId: DemoIds.flutter,
      matiereCode: 'MOB-CROSS',
      matiereLabel: 'Cross-Platform Development (Flutter)',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(-7),
      heureDebut: '08:30',
      heureFin: '10:00',
      salle: 'CS Lab 3',
      status: 'terminee',
    ),
    Seance(
      id: DemoIds.pastEnglish,
      matiereId: DemoIds.english,
      matiereCode: 'ANG-PRO',
      matiereLabel: 'Professional English',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(-7),
      heureDebut: '10:15',
      heureFin: '11:45',
      salle: 'Room 112',
      status: 'terminee',
    ),
    Seance(
      id: DemoIds.pastWeb,
      matiereId: DemoIds.web,
      matiereCode: 'DEV-WEB',
      matiereLabel: 'Web Development & Frameworks',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(-6),
      heureDebut: '08:30',
      heureFin: '10:00',
      salle: 'Web Studio',
      status: 'terminee',
    ),
    Seance(
      id: DemoIds.pastCloud,
      matiereId: DemoIds.cloud,
      matiereCode: 'CLOUD-OPS',
      matiereLabel: 'Cloud Computing & DevOps',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(-5),
      heureDebut: '10:15',
      heureFin: '11:45',
      salle: 'Room 204',
      status: 'terminee',
    ),
    Seance(
      id: DemoIds.pastDatabase,
      matiereId: DemoIds.database,
      matiereCode: 'DB-SQL',
      matiereLabel: 'Database Systems & SQL',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(-5),
      heureDebut: '14:00',
      heureFin: '15:30',
      salle: 'Data Lab',
      status: 'terminee',
    ),
    Seance(
      id: DemoIds.pastFlutter2,
      matiereId: DemoIds.flutter,
      matiereCode: 'MOB-CROSS',
      matiereLabel: 'Cross-Platform Development (Flutter)',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(-4),
      heureDebut: '08:30',
      heureFin: '10:00',
      salle: 'CS Lab 3',
      status: 'terminee',
    ),
    Seance(
      id: DemoIds.pastUiux,
      matiereId: DemoIds.uiux,
      matiereCode: 'UI-UX',
      matiereLabel: 'UI/UX Design',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(-4),
      heureDebut: '14:00',
      heureFin: '15:30',
      salle: 'Design Studio',
      status: 'terminee',
    ),
    Seance(
      id: DemoIds.pastWeb2,
      matiereId: DemoIds.web,
      matiereCode: 'DEV-WEB',
      matiereLabel: 'Web Development & Frameworks',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(-3),
      heureDebut: '08:30',
      heureFin: '10:00',
      salle: 'Web Studio',
      status: 'terminee',
    ),
    Seance(
      id: DemoIds.pastEnglish2,
      matiereId: DemoIds.english,
      matiereCode: 'ANG-PRO',
      matiereLabel: 'Professional English',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(-3),
      heureDebut: '10:15',
      heureFin: '11:45',
      salle: 'Room 112',
      status: 'terminee',
    ),
    Seance(
      id: DemoIds.pastCloud2,
      matiereId: DemoIds.cloud,
      matiereCode: 'CLOUD-OPS',
      matiereLabel: 'Cloud Computing & DevOps',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(-2),
      heureDebut: '08:30',
      heureFin: '10:00',
      salle: 'Room 204',
      status: 'terminee',
    ),
    Seance(
      id: DemoIds.pastDatabase2,
      matiereId: DemoIds.database,
      matiereCode: 'DB-SQL',
      matiereLabel: 'Database Systems & SQL',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(-2),
      heureDebut: '14:00',
      heureFin: '15:30',
      salle: 'Data Lab',
      status: 'terminee',
    ),
    Seance(
      id: DemoIds.pastFlutter3,
      matiereId: DemoIds.flutter,
      matiereCode: 'MOB-CROSS',
      matiereLabel: 'Cross-Platform Development (Flutter)',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(-1),
      heureDebut: '08:30',
      heureFin: '10:00',
      salle: 'CS Lab 3',
      status: 'terminee',
    ),
    Seance(
      id: DemoIds.pastWeb3,
      matiereId: DemoIds.web,
      matiereCode: 'DEV-WEB',
      matiereLabel: 'Web Development & Frameworks',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(-1),
      heureDebut: '14:00',
      heureFin: '15:30',
      salle: 'Web Studio',
      status: 'terminee',
    ),
    Seance(
      id: DemoIds.todayFlutter,
      matiereId: DemoIds.flutter,
      matiereCode: 'MOB-CROSS',
      matiereLabel: 'Cross-Platform Development (Flutter)',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(0),
      heureDebut: '08:30',
      heureFin: '10:00',
      salle: 'CS Lab 3',
      status: 'en_cours',
      autoDeclarationOuverte: true,
      codePin: '1234',
    ),
    Seance(
      id: DemoIds.todayWeb,
      matiereId: DemoIds.web,
      matiereCode: 'DEV-WEB',
      matiereLabel: 'Web Development & Frameworks',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(0),
      heureDebut: '10:15',
      heureFin: '11:45',
      salle: 'Web Studio',
      status: 'en_cours',
      autoDeclarationOuverte: true,
      codePin: '5678',
    ),
    Seance(
      id: DemoIds.todayCloud,
      matiereId: DemoIds.cloud,
      matiereCode: 'CLOUD-OPS',
      matiereLabel: 'Cloud Computing & DevOps',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(0),
      heureDebut: '14:00',
      heureFin: '15:30',
      salle: 'Room 204',
      status: 'planifiee',
    ),
    Seance(
      id: DemoIds.tomorrowEnglish,
      matiereId: DemoIds.english,
      matiereCode: 'ANG-PRO',
      matiereLabel: 'Professional English',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(1),
      heureDebut: '08:30',
      heureFin: '10:00',
      salle: 'Room 112',
      status: 'planifiee',
    ),
    Seance(
      id: DemoIds.tomorrowUiux,
      matiereId: DemoIds.uiux,
      matiereCode: 'UI-UX',
      matiereLabel: 'UI/UX Design',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(1),
      heureDebut: '10:15',
      heureFin: '11:45',
      salle: 'Design Studio',
      status: 'planifiee',
    ),
    Seance(
      id: DemoIds.afterTomorrowFlutter,
      matiereId: DemoIds.flutter,
      matiereCode: 'MOB-CROSS',
      matiereLabel: 'Cross-Platform Development (Flutter)',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(2),
      heureDebut: '08:30',
      heureFin: '10:00',
      salle: 'CS Lab 3',
      status: 'planifiee',
    ),
    Seance(
      id: DemoIds.afterTomorrowDatabase,
      matiereId: DemoIds.database,
      matiereCode: 'DB-SQL',
      matiereLabel: 'Database Systems & SQL',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(2),
      heureDebut: '10:15',
      heureFin: '11:45',
      salle: 'Data Lab',
      status: 'planifiee',
    ),
    Seance(
      id: DemoIds.afterTomorrowWeb,
      matiereId: DemoIds.web,
      matiereCode: 'DEV-WEB',
      matiereLabel: 'Web Development & Frameworks',
      enseignantId: DemoIds.teacher,
      enseignantName: 'Pr. Yassine Trabelsi',
      classId: DemoIds.classId,
      classCode: 'DSI31',
      dateSeance: _day(3),
      heureDebut: '14:00',
      heureFin: '15:30',
      salle: 'Web Studio',
      status: 'planifiee',
    ),
  ];

  /// Students who have already self-declared for an open session today.
  static final Map<String, Set<String>> _pendingToday = {
    DemoIds.todayFlutter: {
      DemoIds.iheb,
      DemoIds.sarah,
      DemoIds.mariem,
      DemoIds.nour,
      DemoIds.omar,
      DemoIds.leila,
    },
    DemoIds.todayWeb: {
      DemoIds.youssef,
      DemoIds.salma,
      DemoIds.karim,
      DemoIds.ines,
    },
  };

  /// Past records that started as a student self-declaration and were then
  /// validated by the teacher (history is preserved by the workflow).
  static final Set<String> _validatedSelfDeclarations = {
    '${DemoIds.pastWeb3}|${DemoIds.sarah}',
    '${DemoIds.pastFlutter3}|${DemoIds.rania}',
    '${DemoIds.pastDatabase2}|${DemoIds.salma}',
    '${DemoIds.pastUiux}|${DemoIds.nour}',
  };

  /// Seeded non-present statuses, keyed by student and then by session.
  ///
  /// Everything that is not listed here defaults to `present`.
  static final Map<String, Map<String, String>> _statusOverrides = {
    DemoIds.iheb: {
      DemoIds.pastCloud2: 'absent',
      DemoIds.pastEnglish: 'retard',
      DemoIds.pastWeb3: 'absent',
      DemoIds.pastDatabase: 'absent',
      DemoIds.pastUiux: 'justifie',
      DemoIds.pastFlutter: 'absent',
    },
    DemoIds.sarah: {
      DemoIds.pastUiux: 'retard',
    },
    DemoIds.ahmed: {
      DemoIds.pastFlutter: 'absent',
      DemoIds.pastEnglish: 'absent',
      DemoIds.pastWeb2: 'absent',
      DemoIds.pastDatabase2: 'absent',
      DemoIds.pastCloud2: 'justifie',
      DemoIds.todayFlutter: 'absent',
    },
    DemoIds.mariem: {
      DemoIds.pastCloud2: 'justifie',
      DemoIds.pastUiux: 'retard',
    },
    DemoIds.omar: {
      DemoIds.pastWeb2: 'absent',
      DemoIds.pastDatabase2: 'absent',
      DemoIds.pastFlutter3: 'retard',
    },
    DemoIds.leila: {
      DemoIds.pastFlutter3: 'absent',
      DemoIds.pastCloud: 'retard',
    },
    DemoIds.youssef: {
      DemoIds.pastFlutter: 'absent',
      DemoIds.pastFlutter2: 'absent',
      DemoIds.pastFlutter3: 'absent',
    },
    DemoIds.salma: {
      DemoIds.pastCloud2: 'absent',
      DemoIds.pastEnglish: 'justifie',
    },
    DemoIds.karim: {
      DemoIds.pastWeb2: 'absent',
      DemoIds.pastDatabase2: 'absent',
      DemoIds.pastUiux: 'absent',
    },
    DemoIds.ines: {
      DemoIds.pastDatabase2: 'justifie',
      DemoIds.pastWeb: 'retard',
    },
    DemoIds.mehdi: {
      DemoIds.pastEnglish2: 'absent',
    },
    DemoIds.walid: {
      DemoIds.pastUiux: 'absent',
      DemoIds.pastWeb3: 'retard',
    },
  };

  /// Deterministic presence identifier used by both the demo data and claims.
  static String presenceIdFor(String seanceId, String studentId) {
    final seanceIndex = seances.indexWhere((s) => s.id == seanceId);
    final studentIndex = students.indexWhere((s) => s.id == studentId);
    final serial = (seanceIndex + 1) * 100 + (studentIndex + 1);
    return '30000000-0000-0000-0000-${serial.toString().padLeft(12, '0')}';
  }

  static bool _isRecorded(Seance seance) =>
      seance.status == 'terminee' || seance.status == 'en_cours';

  static final List<Presence> presences = _buildPresences();

  static List<Presence> _buildPresences() {
    final list = <Presence>[];
    for (final seance in seances.where(_isRecorded)) {
      final pendingStudents = _pendingToday[seance.id] ?? const <String>{};
      for (final student in students) {
        final status = _statusOverrides[student.id]?[seance.id] ?? 'present';
        final key = '${seance.id}|${student.id}';
        final isToday = seance.id == DemoIds.todayFlutter ||
            seance.id == DemoIds.todayWeb;
        final isPending = pendingStudents.contains(student.id);
        final isSelfDeclared = isPending ||
            _validatedSelfDeclarations.contains(key) ||
            status == 'justifie';
        final declarationType = isPending
            ? 'auto_declare'
            : status == 'justifie'
                ? 'admin'
                : isSelfDeclared
                    ? 'auto_declare'
                    : 'enseignant';

        final declaredAt = isToday && isPending
            ? _ago(minutes: 12 + list.length % 18)
            : DateTime(
                seance.dateSeance.year,
                seance.dateSeance.month,
                seance.dateSeance.day,
                int.parse(seance.heureDebut.split(':').first),
                int.parse(seance.heureDebut.split(':').last),
              );

        final validated = !isPending;
        final validatedAt = validated
            ? (isToday
                ? _ago(minutes: 6)
                : declaredAt.add(const Duration(minutes: 35)))
            : null;
        final validatedBy = validated
            ? (status == 'justifie' ? DemoIds.director : DemoIds.teacher)
            : null;

        list.add(
          Presence(
            id: presenceIdFor(seance.id, student.id),
            seanceId: seance.id,
            etudiantId: student.id,
            etudiantName: student.fullName,
            status: status,
            declarationType: declarationType,
            declaredAt: declaredAt,
            validatedAt: validatedAt,
            validatedBy: validatedBy,
            matiereCode: seance.matiereCode,
            matiereLabel: seance.matiereLabel,
            classCode: seance.classCode,
            salle: seance.salle,
            enseignantName: seance.enseignantName,
            seanceDate: seance.dateSeance,
            heureDebut: seance.heureDebut,
            heureFin: seance.heureFin,
          ),
        );
      }
    }
    return list;
  }

  static final List<Reclamation> reclamations = [
    Reclamation(
      id: '40000000-0000-0000-0000-000000000001',
      presenceId: presenceIdFor(DemoIds.pastCloud2, DemoIds.iheb),
      etudiantId: DemoIds.iheb,
      etudiantName: 'Iheb Najjar',
      matiereLabel: 'Cloud Computing & DevOps',
      dateSeance: seances[9].dateSeance,
      motif:
          '[Medical certificate] Hospital appointment for a chronic migraine. '
          'The medical certificate is attached to this claim.',
      pieceJointeUrl:
          'https://storage.supabase.co/evidence/medical-certificate.pdf',
      status: 'en_attente',
      createdAt: _ago(hours: 3),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000002',
      presenceId: presenceIdFor(DemoIds.pastFlutter, DemoIds.ahmed),
      etudiantId: DemoIds.ahmed,
      etudiantName: 'Ahmed Mansour',
      matiereLabel: 'Cross-Platform Development (Flutter)',
      dateSeance: seances[0].dateSeance,
      motif:
          '[Transport delay] The regional train was cancelled and the replacement '
          'bus arrived after the roll call. Transport receipt attached.',
      pieceJointeUrl:
          'https://storage.supabase.co/evidence/transport-receipt.pdf',
      status: 'avis_enseignant',
      avisEnseignant:
          'Favourable — the transport certificate is consistent with the delay. '
          'Recommend converting the absence to excused.',
      createdAt: _ago(days: 6, hours: 4),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000003',
      presenceId: presenceIdFor(DemoIds.pastEnglish, DemoIds.ahmed),
      etudiantId: DemoIds.ahmed,
      etudiantName: 'Ahmed Mansour',
      matiereLabel: 'Professional English',
      dateSeance: seances[1].dateSeance,
      motif: '[Other force majeure] Personal matter.',
      status: 'rejetee',
      avisEnseignant:
          'Unfavourable — no supporting document was attached to the claim.',
      decisionDirecteur:
          'Rejected: the claim was submitted after the 48-hour window and no '
          'evidence was provided.',
      createdAt: _ago(days: 6),
      resolvedAt: _ago(days: 5),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000004',
      presenceId: presenceIdFor(DemoIds.pastCloud2, DemoIds.ahmed),
      etudiantId: DemoIds.ahmed,
      etudiantName: 'Ahmed Mansour',
      matiereLabel: 'Cloud Computing & DevOps',
      dateSeance: seances[9].dateSeance,
      motif:
          '[Medical certificate] Dental surgery. A signed certificate from the '
          'clinic was uploaded.',
      pieceJointeUrl: 'https://storage.supabase.co/evidence/dental-surgery.pdf',
      status: 'validee',
      avisEnseignant: 'Favourable — certificate verified by the teacher.',
      decisionDirecteur:
          'Approved: absence converted to excused in accordance with the '
          'institution attendance policy.',
      createdAt: _ago(days: 2, hours: 6),
      resolvedAt: _ago(days: 1, hours: 5),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000005',
      presenceId: presenceIdFor(DemoIds.pastFlutter3, DemoIds.leila),
      etudiantId: DemoIds.leila,
      etudiantName: 'Leila Haddad',
      matiereLabel: 'Cross-Platform Development (Flutter)',
      dateSeance: seances[11].dateSeance,
      motif:
          '[Medical certificate] Severe flu with a doctor\'s note covering the '
          'session. Certificate uploaded.',
      pieceJointeUrl: 'https://storage.supabase.co/evidence/flu-certificate.pdf',
      status: 'en_attente',
      createdAt: _ago(days: 1, hours: 2),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000006',
      presenceId: presenceIdFor(DemoIds.pastFlutter2, DemoIds.youssef),
      etudiantId: DemoIds.youssef,
      etudiantName: 'Youssef Ben Ali',
      matiereLabel: 'Cross-Platform Development (Flutter)',
      dateSeance: seances[5].dateSeance,
      motif:
          '[Family emergency] My grandmother was hospitalised and I had to drive '
          'my parents to the clinic. Admission slip attached.',
      pieceJointeUrl: 'https://storage.supabase.co/evidence/admission-slip.pdf',
      status: 'avis_enseignant',
      avisEnseignant:
          'Favourable — the admission slip matches the date of the session. '
          'Recommend excusing the absence.',
      createdAt: _ago(days: 3, hours: 4),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000007',
      presenceId: presenceIdFor(DemoIds.pastFlutter3, DemoIds.youssef),
      etudiantId: DemoIds.youssef,
      etudiantName: 'Youssef Ben Ali',
      matiereLabel: 'Cross-Platform Development (Flutter)',
      dateSeance: seances[11].dateSeance,
      motif:
          '[Transport delay] The metro line was interrupted for two hours. '
          'Network notice attached.',
      pieceJointeUrl: 'https://storage.supabase.co/evidence/metro-notice.pdf',
      status: 'en_attente',
      createdAt: _ago(hours: 20),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000008',
      presenceId: presenceIdFor(DemoIds.pastDatabase2, DemoIds.ines),
      etudiantId: DemoIds.ines,
      etudiantName: 'Ines Ferchichi',
      matiereLabel: 'Database Systems & SQL',
      dateSeance: seances[10].dateSeance,
      motif:
          '[Medical certificate] Orthodontic procedure performed at the university '
          'clinic. Certificate attached.',
      pieceJointeUrl: 'https://storage.supabase.co/evidence/clinic-note.pdf',
      status: 'validee',
      avisEnseignant: 'Favourable — clinic note verified.',
      decisionDirecteur:
          'Approved: absence converted to excused. The claim was filed within '
          'the 48-hour window.',
      createdAt: _ago(days: 2, hours: 4),
      resolvedAt: _ago(days: 1, hours: 3),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000009',
      presenceId: presenceIdFor(DemoIds.pastEnglish2, DemoIds.mehdi),
      etudiantId: DemoIds.mehdi,
      etudiantName: 'Mehdi Chaabane',
      matiereLabel: 'Professional English',
      dateSeance: seances[8].dateSeance,
      motif: '[Other force majeure] Overslept.',
      status: 'rejetee',
      avisEnseignant: 'Unfavourable — the reason is not a force majeure event.',
      decisionDirecteur:
          'Rejected: personal organisation issues are not covered by the '
          'institutional excuse policy.',
      createdAt: _ago(days: 2, hours: 7),
      resolvedAt: _ago(days: 1, hours: 8),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000010',
      presenceId: presenceIdFor(DemoIds.pastWeb2, DemoIds.omar),
      etudiantId: DemoIds.omar,
      etudiantName: 'Omar Gharbi',
      matiereLabel: 'Web Development & Frameworks',
      dateSeance: seances[7].dateSeance,
      motif:
          '[Medical certificate] Migraine attack; the pharmacist\'s certificate '
          'is attached.',
      pieceJointeUrl: 'https://storage.supabase.co/evidence/pharmacy-note.pdf',
      status: 'en_attente',
      createdAt: _ago(days: 2, hours: 3),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000011',
      presenceId: presenceIdFor(DemoIds.pastCloud2, DemoIds.salma),
      etudiantId: DemoIds.salma,
      etudiantName: 'Salma Bouzid',
      matiereLabel: 'Cloud Computing & DevOps',
      dateSeance: seances[9].dateSeance,
      motif:
          '[Medical certificate] Emergency dental appointment. Certificate and '
          'invoice attached.',
      pieceJointeUrl: 'https://storage.supabase.co/evidence/dental-invoice.pdf',
      status: 'en_attente',
      createdAt: _ago(days: 1, hours: 6),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000012',
      presenceId: presenceIdFor(DemoIds.pastUiux, DemoIds.karim),
      etudiantId: DemoIds.karim,
      etudiantName: 'Karim Jaziri',
      matiereLabel: 'UI/UX Design',
      dateSeance: seances[6].dateSeance,
      motif:
          '[Other force majeure] Design competition travel. The event programme '
          'and train ticket are attached.',
      pieceJointeUrl: 'https://storage.supabase.co/evidence/design-event.pdf',
      status: 'avis_enseignant',
      avisEnseignant:
          'Favourable — the event programme confirms the student represented the '
          'institute. Recommend excusing the absence.',
      createdAt: _ago(days: 3, hours: 5),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000013',
      presenceId: presenceIdFor(DemoIds.pastWeb3, DemoIds.iheb),
      etudiantId: DemoIds.iheb,
      etudiantName: 'Iheb Najjar',
      matiereLabel: 'Web Development & Frameworks',
      dateSeance: seances[12].dateSeance,
      motif:
          '[Transport delay] Regional train breakdown (SNCFT line 1) caused a '
          '45-minute delay. Official delay bulletin attached.',
      pieceJointeUrl:
          'https://storage.supabase.co/evidence/sncft-delay-bulletin.pdf',
      status: 'avis_enseignant',
      avisEnseignant:
          'Favourable — student provided verified SNCFT rail disruption notice. '
          'Recommended for excuse.',
      createdAt: _ago(days: 1, hours: 2),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000014',
      presenceId: presenceIdFor(DemoIds.pastDatabase, DemoIds.iheb),
      etudiantId: DemoIds.iheb,
      etudiantName: 'Iheb Najjar',
      matiereLabel: 'Database Systems & SQL',
      dateSeance: seances[4].dateSeance,
      motif:
          '[Administrative summons] Mandatory municipal biometric passport '
          'appointment. Official summons letter attached.',
      pieceJointeUrl:
          'https://storage.supabase.co/evidence/passport-summons.pdf',
      status: 'en_attente',
      createdAt: _ago(hours: 14),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000015',
      presenceId: presenceIdFor(DemoIds.pastUiux, DemoIds.iheb),
      etudiantId: DemoIds.iheb,
      etudiantName: 'Iheb Najjar',
      matiereLabel: 'UI/UX Design',
      dateSeance: seances[6].dateSeance,
      motif:
          '[Medical certificate] Emergency dental intervention. Certified '
          'medical clinic slip provided.',
      pieceJointeUrl:
          'https://storage.supabase.co/evidence/dental-clinic-slip.pdf',
      status: 'validee',
      avisEnseignant:
          'Favourable — medical practitioner signature and stamp confirmed.',
      decisionDirecteur:
          'Approved: valid medical justification. Absence converted to excused.',
      createdAt: _ago(days: 4),
      resolvedAt: _ago(days: 3),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000016',
      presenceId: presenceIdFor(DemoIds.pastFlutter, DemoIds.iheb),
      etudiantId: DemoIds.iheb,
      etudiantName: 'Iheb Najjar',
      matiereLabel: 'Cross-Platform Development (Flutter)',
      dateSeance: seances[0].dateSeance,
      motif:
          '[Teacher entry error] I arrived at 08:35 due to heavy rain but was '
          'marked absent instead of late.',
      status: 'rejetee',
      avisEnseignant:
          'Unfavourable — student arrived after roll call was closed and did not '
          'notify teacher at end of lab.',
      decisionDirecteur:
          'Rejected: late arrival was not signaled at the end of class in '
          'accordance with attendance rule 4.2.',
      createdAt: _ago(days: 6),
      resolvedAt: _ago(days: 5),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000017',
      presenceId: presenceIdFor(DemoIds.pastUiux, DemoIds.sarah),
      etudiantId: DemoIds.sarah,
      etudiantName: 'Sarah Khalil',
      matiereLabel: 'UI/UX Design',
      dateSeance: seances[6].dateSeance,
      motif:
          '[Medical certificate] Acute asthma crisis during morning commute. '
          'Prescription slip attached.',
      pieceJointeUrl:
          'https://storage.supabase.co/evidence/asthma-prescription.pdf',
      status: 'en_attente',
      createdAt: _ago(hours: 8),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000018',
      presenceId: presenceIdFor(DemoIds.pastCloud2, DemoIds.mariem),
      etudiantId: DemoIds.mariem,
      etudiantName: 'Mariem Ayadi',
      matiereLabel: 'Cloud Computing & DevOps',
      dateSeance: seances[9].dateSeance,
      motif:
          '[Other force majeure] Power outage during online preparation. '
          'STEG outage notification attached.',
      pieceJointeUrl:
          'https://storage.supabase.co/evidence/steg-outage-note.pdf',
      status: 'avis_enseignant',
      avisEnseignant:
          'Unfavourable — localized power outage in private residence is not '
          'recognized as institutional force majeure.',
      createdAt: _ago(days: 1, hours: 8),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000019',
      presenceId: presenceIdFor(DemoIds.pastDatabase2, DemoIds.omar),
      etudiantId: DemoIds.omar,
      etudiantName: 'Omar Gharbi',
      matiereLabel: 'Database Systems & SQL',
      dateSeance: seances[10].dateSeance,
      motif:
          '[Administrative summons] University athletics tournament delegation. '
          'Official ministry mission order attached.',
      pieceJointeUrl:
          'https://storage.supabase.co/evidence/sports-delegation.pdf',
      status: 'validee',
      avisEnseignant:
          'Favourable — tournament participation officially validated by Sports department.',
      decisionDirecteur:
          'Approved: official university sports mission order on file.',
      createdAt: _ago(days: 2),
      resolvedAt: _ago(days: 1),
    ),
    Reclamation(
      id: '40000000-0000-0000-0000-000000000020',
      presenceId: presenceIdFor(DemoIds.pastCloud, DemoIds.leila),
      etudiantId: DemoIds.leila,
      etudiantName: 'Leila Haddad',
      matiereLabel: 'Cloud Computing & DevOps',
      dateSeance: seances[3].dateSeance,
      motif:
          '[Transport delay] Highway bus accident causing blocked expressway. '
          'Traffic authority alert attached.',
      pieceJointeUrl:
          'https://storage.supabase.co/evidence/traffic-notice.pdf',
      status: 'avis_enseignant',
      avisEnseignant:
          'Favourable — major traffic collision reported in public press.',
      createdAt: _ago(days: 2, hours: 5),
    ),
  ];

  static final List<AuditLog> auditLogs = [
    AuditLog(
      id: '50000000-0000-0000-0000-000000000001',
      action: 'DECLARATION_OPENED',
      actorName: 'Pr. Yassine Trabelsi',
      actorRole: 'enseignant',
      description:
          'Opened self-declaration for Cross-Platform Development (Flutter) '
          'with PIN 1234 and for Web Development & Frameworks with PIN 5678.',
      category: 'declarations',
      targetTable: 'seances',
      targetId: DemoIds.todayFlutter,
      createdAt: _ago(minutes: 40),
    ),
    AuditLog(
      id: '50000000-0000-0000-0000-000000000002',
      action: 'SELF_DECLARATION',
      actorName: 'Iheb Najjar',
      actorRole: 'etudiant',
      description:
          'Self-declared attendance for Cross-Platform Development (Flutter) '
          'using the session PIN.',
      category: 'attendance',
      targetTable: 'presences',
      targetId: presenceIdFor(DemoIds.todayFlutter, DemoIds.iheb),
      createdAt: _ago(minutes: 25),
    ),
    AuditLog(
      id: '50000000-0000-0000-0000-000000000003',
      action: 'CLAIM_SUBMITTED',
      actorName: 'Iheb Najjar',
      actorRole: 'etudiant',
      description:
          'Submitted a medical claim for the Cloud Computing & DevOps absence.',
      category: 'claims',
      targetTable: 'reclamations',
      targetId: '40000000-0000-0000-0000-000000000001',
      createdAt: _ago(hours: 3),
    ),
    AuditLog(
      id: '50000000-0000-0000-0000-000000000004',
      action: 'TEACHER_OPINION',
      actorName: 'Pr. Yassine Trabelsi',
      actorRole: 'enseignant',
      description:
          'Recommended approval of Ahmed Mansour\'s transport-delay claim for '
          'Cross-Platform Development.',
      category: 'claims',
      targetTable: 'reclamations',
      targetId: '40000000-0000-0000-0000-000000000002',
      createdAt: _ago(days: 6, hours: 2),
    ),
    AuditLog(
      id: '50000000-0000-0000-0000-000000000005',
      action: 'DIRECTOR_DECISION',
      actorName: 'Dr. Moncef Ben Salem',
      actorRole: 'directeur',
      description:
          'Approved Ahmed Mansour\'s dental-surgery claim. The absence was '
          'converted to excused.',
      category: 'claims',
      targetTable: 'reclamations',
      targetId: '40000000-0000-0000-0000-000000000004',
      createdAt: _ago(days: 1, hours: 5),
    ),
    AuditLog(
      id: '50000000-0000-0000-0000-000000000006',
      action: 'ROLL_CALL_VALIDATED',
      actorName: 'Pr. Yassine Trabelsi',
      actorRole: 'enseignant',
      description:
          'Validated the roll call for Web Development & Frameworks. '
          '12 present, 2 late.',
      category: 'attendance',
      targetTable: 'seances',
      targetId: DemoIds.pastWeb3,
      createdAt: _ago(days: 1, hours: 7),
    ),
    AuditLog(
      id: '50000000-0000-0000-0000-000000000007',
      action: 'DIRECTOR_DECISION',
      actorName: 'Dr. Moncef Ben Salem',
      actorRole: 'directeur',
      description:
          'Rejected Ahmed Mansour\'s claim for Professional English: no evidence '
          'and the 48-hour window had expired.',
      category: 'claims',
      targetTable: 'reclamations',
      targetId: '40000000-0000-0000-0000-000000000003',
      createdAt: _ago(days: 5),
    ),
    AuditLog(
      id: '50000000-0000-0000-0000-000000000008',
      action: 'ABSENCE_NOTICE',
      actorName: 'Leila Haddad',
      actorRole: 'etudiant',
      description:
          'Submitted an absence notice for the Cross-Platform Development '
          'session and attached a medical certificate.',
      category: 'declarations',
      targetTable: 'presences',
      targetId: presenceIdFor(DemoIds.pastFlutter3, DemoIds.leila),
      createdAt: _ago(days: 1, hours: 3),
    ),
    AuditLog(
      id: '50000000-0000-0000-0000-000000000009',
      action: 'TEACHER_OPINION',
      actorName: 'Pr. Yassine Trabelsi',
      actorRole: 'enseignant',
      description:
          'Reviewed Youssef Ben Ali\'s family-emergency claim and recommended '
          'approval to the directorate.',
      category: 'claims',
      targetTable: 'reclamations',
      targetId: '40000000-0000-0000-0000-000000000006',
      createdAt: _ago(days: 3, hours: 2),
    ),
    AuditLog(
      id: '50000000-0000-0000-0000-000000000010',
      action: 'DIRECTOR_DECISION',
      actorName: 'Dr. Moncef Ben Salem',
      actorRole: 'directeur',
      description:
          'Approved Ines Ferchichi\'s clinic claim for Database Systems & SQL. '
          'The absence was converted to excused.',
      category: 'claims',
      targetTable: 'reclamations',
      targetId: '40000000-0000-0000-0000-000000000008',
      createdAt: _ago(days: 1, hours: 3),
    ),
    AuditLog(
      id: '50000000-0000-0000-0000-000000000011',
      action: 'PRESENCE_VALIDATED',
      actorName: 'Pr. Yassine Trabelsi',
      actorRole: 'enseignant',
      description:
          'Validated Sarah Khalil\'s self-declaration for Web Development & '
          'Frameworks as present.',
      category: 'attendance',
      targetTable: 'presences',
      targetId: presenceIdFor(DemoIds.pastWeb3, DemoIds.sarah),
      createdAt: _ago(days: 1, hours: 6),
    ),
    AuditLog(
      id: '50000000-0000-0000-0000-000000000012',
      action: 'PRESENCE_CORRECTED',
      actorName: 'Pr. Yassine Trabelsi',
      actorRole: 'enseignant',
      description:
          'Corrected Omar Gharbi\'s self-declaration for Cross-Platform '
          'Development from present to late.',
      category: 'attendance',
      targetTable: 'presences',
      targetId: presenceIdFor(DemoIds.pastFlutter3, DemoIds.omar),
      createdAt: _ago(days: 1, hours: 6),
    ),
    AuditLog(
      id: '50000000-0000-0000-0000-000000000013',
      action: 'DECLARATION_CLOSED',
      actorName: 'Pr. Yassine Trabelsi',
      actorRole: 'enseignant',
      description:
          'Closed the self-declaration window for Cross-Platform Development '
          'after the roll call was validated.',
      category: 'declarations',
      targetTable: 'seances',
      targetId: DemoIds.pastFlutter3,
      createdAt: _ago(days: 1, hours: 5),
    ),
    AuditLog(
      id: '50000000-0000-0000-0000-000000000014',
      action: 'SESSION_STATUS',
      actorName: 'Pr. Yassine Trabelsi',
      actorRole: 'enseignant',
      description:
          'Moved Web Development & Frameworks from planned to in progress and '
          'opened the PIN window.',
      category: 'declarations',
      targetTable: 'seances',
      targetId: DemoIds.todayWeb,
      createdAt: _ago(minutes: 35),
    ),
    AuditLog(
      id: '50000000-0000-0000-0000-000000000015',
      action: 'CLAIM_SUBMITTED',
      actorName: 'Salma Bouzid',
      actorRole: 'etudiant',
      description:
          'Submitted a dental claim for the Cloud Computing & DevOps absence.',
      category: 'claims',
      targetTable: 'reclamations',
      targetId: '40000000-0000-0000-0000-000000000011',
      createdAt: _ago(days: 1, hours: 6),
    ),
    AuditLog(
      id: '50000000-0000-0000-0000-000000000016',
      action: 'SIGN_IN',
      actorName: 'Dr. Moncef Ben Salem',
      actorRole: 'directeur',
      description: 'Signed in to review the institutional attendance report.',
      category: 'system',
      targetTable: 'profiles',
      targetId: DemoIds.director,
      createdAt: _ago(hours: 2),
    ),
    AuditLog(
      id: '50000000-0000-0000-0000-000000000017',
      action: 'ROLE_SWITCH',
      actorName: 'Dr. Moncef Ben Salem',
      actorRole: 'directeur',
      description:
          'Switched the demonstration profile to Director to inspect the audit '
          'trail.',
      category: 'system',
      targetTable: 'profiles',
      targetId: DemoIds.director,
      createdAt: _ago(hours: 4),
    ),
    AuditLog(
      id: '50000000-0000-0000-0000-000000000018',
      action: 'SIGN_OUT',
      actorName: 'Pr. Yassine Trabelsi',
      actorRole: 'enseignant',
      description: 'Signed out after validating the morning roll call.',
      category: 'system',
      targetTable: 'profiles',
      targetId: DemoIds.teacher,
      createdAt: _ago(hours: 5),
    ),
  ];
}
