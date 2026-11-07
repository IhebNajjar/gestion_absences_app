import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/claim_provider.dart';
import '../../widgets/stat_card.dart';

class DirectorDashboardScreen extends StatefulWidget {
  const DirectorDashboardScreen({super.key});

  @override
  State<DirectorDashboardScreen> createState() => _DirectorDashboardScreenState();
}

class _DirectorDashboardScreenState extends State<DirectorDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ClaimProvider>(context, listen: false).loadReclamations();
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final claimProv = Provider.of<ClaimProvider>(context);
    final pendingArbitrations = claimProv.reclamations.where((r) => r.status == 'avis_enseignant' || r.isPending).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text("Supervision Direction"),
        backgroundColor: Colors.indigo.shade900,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: "Indicateurs"),
            Tab(icon: Icon(Icons.gavel), text: "Arbitrage Litiges"),
            Tab(icon: Icon(Icons.history_edu), text: "Audit & Règles"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1 : Indicateurs & Statistiques
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: const [
                  Expanded(
                    child: StatCard(
                      title: "Taux Global",
                      value: "89.5%",
                      subtitle: "Établissement entier",
                      icon: Icons.trending_up,
                      color: Colors.green,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      title: "Litiges en Cours",
                      value: "2",
                      subtitle: "À trancher",
                      icon: Icons.gavel,
                      color: Colors.orange,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: const [
                  Expanded(
                    child: StatCard(
                      title: "Séances Tenues",
                      value: "48",
                      subtitle: "Cette semaine",
                      icon: Icons.calendar_today,
                      color: Colors.indigo,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: StatCard(
                      title: "Alertes Élimination",
                      value: "1",
                      subtitle: "Étudiants > 3 absences",
                      icon: Icons.warning,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              const Text(
                "Étudiants sous Surveillance d'Élimination",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Card(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    child: Text("A"),
                  ),
                  title: const Text("Ahmed Mansour (DSI 31)", style: TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: const Text("Matière : DEV-CROSS • 3 Absences non justifiées"),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(color: Colors.red.shade100, borderRadius: BorderRadius.circular(6)),
                    child: const Text("SEUIL DÉPASSÉ", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 11)),
                  ),
                ),
              ),
            ],
          ),

          // TAB 2 : Arbitrage en dernier ressort des litiges
          pendingArbitrations.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.done_all, size: 50, color: Colors.green.shade400),
                      const SizedBox(height: 12),
                      const Text("Aucun litige en attente d'arbitrage."),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: pendingArbitrations.length,
                  itemBuilder: (context, index) {
                    final claim = pendingArbitrations[index];

                    return Card(
                      elevation: 2,
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  "${claim.etudiantName ?? 'Étudiant'} (${claim.matiereLabel ?? 'Cours'})",
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.blue.shade50,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    claim.avisEnseignant != null ? "Avis Enseignant Reçu" : "En Attente",
                                    style: TextStyle(color: Colors.blue.shade900, fontSize: 11, fontWeight: FontWeight.bold),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text("Motif : ${claim.motif}", style: const TextStyle(fontSize: 13)),
                            if (claim.avisEnseignant != null) ...[
                              const SizedBox(height: 6),
                              Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.grey.shade100,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  "Avis formulé par l'enseignant : ${claim.avisEnseignant}",
                                  style: TextStyle(fontSize: 12, color: Colors.blueGrey.shade800, fontStyle: FontStyle.italic),
                                ),
                              ),
                            ],
                            const Divider(height: 20),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                                  icon: const Icon(Icons.cancel, size: 16),
                                  label: const Text("Rejeter la contestation"),
                                  onPressed: () {
                                    claimProv.arbitrateClaim(
                                      claimId: claim.id,
                                      isAccepted: false,
                                      decision: "Rejeté : justificatif hors délai ou non conforme au règlement.",
                                    );
                                  },
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.green,
                                    foregroundColor: Colors.white,
                                  ),
                                  icon: const Icon(Icons.check, size: 16),
                                  label: const Text("Valider et Excuser"),
                                  onPressed: () {
                                    claimProv.arbitrateClaim(
                                      claimId: claim.id,
                                      isAccepted: true,
                                      decision: "Accepté : absence convertie en justifiée.",
                                    );
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),

          // TAB 3 : Audit & Journalisation
          ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Text("Journal d'Audit et Traçabilité", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              _buildAuditTile(
                action: "VALIDATION_APPEL",
                user: "Pr. Yassine Trabelsi",
                desc: "Clôture de la séance DEV-CROSS (Lab Info 3). 3 Présents, 1 Absent.",
                time: "Il y a 10 minutes",
              ),
              _buildAuditTile(
                action: "AUTO_DECLARATION",
                user: "Iheb Najjar (Étudiant)",
                desc: "Auto-déclaration validée via PIN sur la séance DEV-CROSS.",
                time: "Il y a 25 minutes",
              ),
              _buildAuditTile(
                action: "OUVERTURE_DECLARATION",
                user: "Pr. Yassine Trabelsi",
                desc: "Ouverture du guichet d'auto-déclaration avec code PIN 1234.",
                time: "Il y a 30 minutes",
              ),
              _buildAuditTile(
                action: "ARBITRAGE_DIRECTION",
                user: "Dr. Moncef Ben Salem",
                desc: "Validation du certificat médical pour Sarah Khalil.",
                time: "Hier à 16:45",
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAuditTile({
    required String action,
    required String user,
    required String desc,
    required String time,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.indigo.shade50,
          child: const Icon(Icons.security, color: Colors.indigo, size: 20),
        ),
        title: Text(action, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.indigo)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(desc, style: const TextStyle(fontSize: 12)),
            const SizedBox(height: 2),
            Text("Par $user • $time", style: TextStyle(fontSize: 11, color: Colors.grey.shade600)),
          ],
        ),
      ),
    );
  }
}
