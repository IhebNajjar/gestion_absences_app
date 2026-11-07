import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/attendance_badge.dart';
import '../../widgets/stat_card.dart';
import 'reclamation_screen.dart';

class StudentDashboardScreen extends StatefulWidget {
  const StudentDashboardScreen({super.key});

  @override
  State<StudentDashboardScreen> createState() => _StudentDashboardScreenState();
}

class _StudentDashboardScreenState extends State<StudentDashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.currentUser != null) {
        Provider.of<AttendanceProvider>(context, listen: false)
            .loadPresencesForStudent(auth.currentUser!.id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final attProv = Provider.of<AttendanceProvider>(context);
    final user = auth.currentUser;

    final isEliminationRisk = attProv.isAtRisk(3); // Seuil de 3 absences

    return Scaffold(
      body: attProv.isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: () => attProv.loadPresencesForStudent(user?.id ?? ''),
              child: ListView(
                padding: const EdgeInsets.all(16.0),
                children: [
                  // Carte Profil Étudiant
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.indigo.shade800, Colors.indigo.shade600],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: Colors.white24,
                          child: const Icon(Icons.school, size: 32, color: Colors.white),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.fullName ?? "Étudiant",
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "${user?.email} • Classe : DSI 31",
                                style: const TextStyle(color: Colors.white70, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Alerte Élimination si risque
                  if (isEliminationRisk) ...[
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        border: Border.all(color: Colors.red.shade300),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.warning_amber_rounded, size: 32, color: Colors.red.shade800),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  "Alerte Seuil d'Élimination !",
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                    color: Colors.red.shade900,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "Vous avez cumulé ${attProv.totalAbsent} absences non justifiées. Déposez une réclamation avec certificat pour régulariser votre situation.",
                                  style: TextStyle(fontSize: 12, color: Colors.red.shade800),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),

                  // Grille des Statistiques
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          title: "Taux d'Assiduité",
                          value: "${attProv.attendanceRate.toStringAsFixed(1)}%",
                          subtitle: "Objectif > 80%",
                          icon: Icons.pie_chart,
                          color: attProv.attendanceRate >= 80 ? Colors.green : Colors.orange,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          title: "Absences Non Justifiées",
                          value: "${attProv.totalAbsent}",
                          subtitle: "Seuil max : 3",
                          icon: Icons.cancel,
                          color: isEliminationRisk ? Colors.red : Colors.indigo,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          title: "Retards",
                          value: "${attProv.totalLate}",
                          subtitle: "Arrivées après l'appel",
                          icon: Icons.schedule,
                          color: Colors.amber.shade800,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: StatCard(
                          title: "Absences Justifiées",
                          value: "${attProv.totalExcused}",
                          subtitle: "Validées par la direction",
                          icon: Icons.verified,
                          color: Colors.blue,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  // Titre Historique des Présences
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        "Historique des Séances",
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      TextButton.icon(
                        icon: const Icon(Icons.note_alt, size: 16),
                        label: const Text("Mes Réclamations"),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const ReclamationScreen(),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),

                  if (attProv.studentPresences.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24.0),
                        child: Center(
                          child: Text(
                            "Aucun enregistrement de présence pour le moment.",
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        ),
                      ),
                    )
                  else
                    ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: attProv.studentPresences.length,
                      itemBuilder: (context, index) {
                        final p = attProv.studentPresences[index];
                        final isAbsent = p.isAbsent;

                        return Card(
                          elevation: 1,
                          margin: const EdgeInsets.only(bottom: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          child: ListTile(
                            leading: Icon(
                              isAbsent ? Icons.cancel : Icons.check_circle,
                              color: isAbsent ? Colors.red : Colors.green,
                              size: 30,
                            ),
                            title: Text(
                              "Séance : ${p.seanceId.substring(0, 8).toUpperCase()}",
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                            ),
                            subtitle: Text(
                              "Enregistré le ${DateFormat('dd/MM/yyyy à HH:mm').format(p.declaredAt)} (${p.declarationType == 'auto_declare' ? 'Auto-déclaré' : 'Par Enseignant'})",
                              style: const TextStyle(fontSize: 12),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AttendanceBadge(status: p.status),
                                if (isAbsent) ...[
                                  const SizedBox(width: 8),
                                  IconButton(
                                    tooltip: "Contester / Justifier l'absence",
                                    icon: const Icon(Icons.campaign, color: Colors.orange),
                                    onPressed: () {
                                      Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (context) => ReclamationScreen(
                                            prefilledPresenceId: p.id,
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                ],
              ),
            ),
    );
  }
}
