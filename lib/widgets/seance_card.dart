import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/seance.dart';
import '../providers/auth_provider.dart';
import '../providers/attendance_provider.dart';
import '../providers/timetable_provider.dart';
import '../screens/teacher/roll_call_screen.dart';

class SeanceCard extends StatelessWidget {
  final Seance seance;

  const SeanceCard({super.key, required this.seance});

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.currentUser;
    final isTeacher = user?.isTeacher ?? false;
    final isStudent = user?.isStudent ?? false;

    Color statusColor;
    String statusText;
    switch (seance.status) {
      case 'en_cours':
        statusColor = Colors.green;
        statusText = 'En cours';
        break;
      case 'terminee':
        statusColor = Colors.grey;
        statusText = 'Terminée';
        break;
      default:
        statusColor = Colors.blue;
        statusText = 'Planifiée';
    }

    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Ligne du haut : Heures & Statut
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.access_time_filled, size: 18, color: Colors.blueGrey),
                    const SizedBox(width: 6),
                    Text(
                      '${seance.heureDebut} - ${seance.heureFin}',
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        statusText,
                        style: TextStyle(
                          color: statusColor,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            // Matière & Salle
            Text(
              seance.matiereLabel ?? 'Cours',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.indigo.shade50,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Text(
                    seance.matiereCode ?? '',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.indigo.shade800),
                  ),
                ),
                const SizedBox(width: 12),
                Icon(Icons.room, size: 15, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(
                  seance.salle,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
                const SizedBox(width: 12),
                Icon(Icons.group, size: 15, color: Colors.grey.shade600),
                const SizedBox(width: 4),
                Text(
                  seance.classCode ?? 'DSI31',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade700),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Enseignant : ${seance.enseignantName ?? "Pr. Yassine Trabelsi"}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600, fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 12),

            // Actions selon le rôle
            if (isStudent) ...[
              if (seance.autoDeclarationOuverte)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green.shade700,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.check_circle_outline),
                    label: const Text("M'auto-déclarer présent"),
                    onPressed: () => _handleAutoDeclaration(context, seance),
                  ),
                )
              else
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 16, color: Colors.grey.shade600),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          seance.status == 'terminee'
                              ? "Séance terminée. L'appel a été validé."
                              : "Auto-déclaration fermée par l'enseignant.",
                          style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                        ),
                      ),
                    ],
                  ),
                ),
            ],

            if (isTeacher) ...[
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: seance.autoDeclarationOuverte ? Colors.orange.shade800 : Colors.indigo,
                        side: BorderSide(
                          color: seance.autoDeclarationOuverte ? Colors.orange : Colors.indigo,
                        ),
                      ),
                      icon: Icon(
                        seance.autoDeclarationOuverte ? Icons.lock : Icons.qr_code,
                        size: 16,
                      ),
                      label: Text(
                        seance.autoDeclarationOuverte ? "Fermer déclaration" : "Ouvrir déclaration",
                        style: const TextStyle(fontSize: 12),
                      ),
                      onPressed: () {
                        final timetable = Provider.of<TimetableProvider>(context, listen: false);
                        timetable.toggleAutoDeclaration(
                          seance.id,
                          !seance.autoDeclarationOuverte,
                          pin: seance.autoDeclarationOuverte ? null : '1234',
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              !seance.autoDeclarationOuverte
                                  ? "Auto-déclaration ouverte avec code PIN : 1234"
                                  : "Auto-déclaration fermée pour cette séance.",
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigo,
                        foregroundColor: Colors.white,
                      ),
                      icon: const Icon(Icons.fact_check, size: 16),
                      label: const Text("Faire l'appel", style: TextStyle(fontSize: 12)),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => RollCallScreen(seance: seance),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ],

            if (!isStudent && !isTeacher) ...[
              // Directeur
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.remove_red_eye, size: 16),
                  label: const Text("Inspecter la fiche de présence"),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => RollCallScreen(seance: seance, readOnly: true),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _handleAutoDeclaration(BuildContext context, Seance seance) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final attProv = Provider.of<AttendanceProvider>(context, listen: false);
    final user = auth.currentUser;
    if (user == null) return;

    if (seance.codePin != null && seance.codePin!.isNotEmpty) {
      final pinController = TextEditingController();
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text("Code PIN de la Séance"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text("Entrez le code PIN à 4 chiffres projeté par l'enseignant :"),
              const SizedBox(height: 12),
              TextField(
                controller: pinController,
                keyboardType: TextInputType.number,
                maxLength: 4,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, letterSpacing: 8, fontWeight: FontWeight.bold),
                decoration: const InputDecoration(
                  hintText: '0000',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("Annuler"),
            ),
            ElevatedButton(
              onPressed: () async {
                final success = await attProv.autoDeclarePresence(
                  seance,
                  user,
                  pinEntered: pinController.text.trim(),
                );
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      backgroundColor: success ? Colors.green : Colors.red,
                      content: Text(
                        success
                            ? "✅ Votre présence a été enregistrée avec succès !"
                            : "❌ Code PIN incorrect. Veuillez réessayer.",
                      ),
                    ),
                  );
                }
              },
              child: const Text("Valider"),
            ),
          ],
        ),
      );
    } else {
      attProv.autoDeclarePresence(seance, user);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Colors.green,
          content: Text("✅ Votre présence a été enregistrée avec succès !"),
        ),
      );
    }
  }
}
