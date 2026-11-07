import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/claim_provider.dart';

class ReclamationScreen extends StatefulWidget {
  final String? prefilledPresenceId;

  const ReclamationScreen({super.key, this.prefilledPresenceId});

  @override
  State<ReclamationScreen> createState() => _ReclamationScreenState();
}

class _ReclamationScreenState extends State<ReclamationScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _motifController = TextEditingController();
  String _selectedReasonType = "Certificat Médical";
  bool _hasAttachment = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.currentUser != null) {
        Provider.of<ClaimProvider>(context, listen: false)
            .loadReclamations(studentId: auth.currentUser!.id);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    _motifController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final claimProv = Provider.of<ClaimProvider>(context);
    final user = auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Réclamations & Justificatifs"),
        backgroundColor: Colors.indigo.shade800,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [
            Tab(icon: Icon(Icons.add_circle_outline), text: "Nouvelle Réclamation"),
            Tab(icon: Icon(Icons.history), text: "Mes Demandes"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          // TAB 1 : Déposer une réclamation
          SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Contester une Absence ou Déposer un Justificatif",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  "Votre demande sera d'abord soumise à l'enseignant pour avis, puis au Directeur pour décision finale.",
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                ),
                const SizedBox(height: 20),

                // Type de motif
                const Text("Nature du motif :", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _selectedReasonType,
                  decoration: const InputDecoration(border: OutlineInputBorder()),
                  items: const [
                    DropdownMenuItem(value: "Certificat Médical", child: Text("Certificat Médical")),
                    DropdownMenuItem(value: "Retard de Transport", child: Text("Retard de Transport (Train / Bus)")),
                    DropdownMenuItem(value: "Convocation Administrative", child: Text("Convocation Administrative")),
                    DropdownMenuItem(value: "Erreur de Saisie de l'Enseignant", child: Text("Erreur de Saisie de l'Enseignant")),
                    DropdownMenuItem(value: "Autre Cas de Force Majeure", child: Text("Autre Cas de Force Majeure")),
                  ],
                  onChanged: (val) {
                    if (val != null) setState(() => _selectedReasonType = val);
                  },
                ),

                const SizedBox(height: 16),
                const Text("Explications détaillées :", style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextField(
                  controller: _motifController,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: "Expliquez précisément les circonstances de votre absence...",
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 16),
                // Pièce jointe / justificatif
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        _hasAttachment ? Icons.check_circle : Icons.attach_file,
                        color: _hasAttachment ? Colors.green : Colors.grey.shade700,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _hasAttachment ? "Justificatif_medical.pdf" : "Ajouter un justificatif (PDF ou Photo)",
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                            ),
                            Text(
                              _hasAttachment ? "Fichier attaché avec succès" : "Certificat, ordonnance ou billet",
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() => _hasAttachment = !_hasAttachment);
                        },
                        child: Text(_hasAttachment ? "Supprimer" : "Parcourir"),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.indigo.shade800,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    icon: const Icon(Icons.send),
                    label: const Text("Soumettre la Réclamation", style: TextStyle(fontWeight: FontWeight.bold)),
                    onPressed: () async {
                      if (_motifController.text.trim().isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text("Veuillez saisir une explication.")),
                        );
                        return;
                      }

                      await claimProv.submitClaim(
                        presenceId: widget.prefilledPresenceId ?? 'p_manual',
                        studentId: user?.id ?? '77777777-7777-7777-7777-777777777771',
                        studentName: user?.fullName ?? 'Iheb Najjar',
                        matiereLabel: "Développement Cross-Platform",
                        dateSeance: DateTime.now(),
                        motif: "[$_selectedReasonType] ${_motifController.text.trim()}",
                        pieceJointeUrl: _hasAttachment ? "https://storage.supabase.co/justificatifs/sample.pdf" : null,
                      );

                      _motifController.clear();
                      setState(() => _hasAttachment = false);
                      _tabController.animateTo(1);

                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: Colors.green,
                            content: Text("✅ Réclamation transmise pour avis !"),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
          ),

          // TAB 2 : Suivi de mes réclamations
          claimProv.isLoading
              ? const Center(child: CircularProgressIndicator())
              : claimProv.reclamations.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.inbox, size: 50, color: Colors.grey.shade400),
                          const SizedBox(height: 12),
                          Text("Aucune réclamation déposée", style: TextStyle(color: Colors.grey.shade600)),
                        ],
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: claimProv.reclamations.length,
                      itemBuilder: (context, index) {
                        final rec = claimProv.reclamations[index];

                        Color statusColor;
                        String statusLabel;
                        switch (rec.status) {
                          case 'validee':
                            statusColor = Colors.green;
                            statusLabel = 'Validée par le Directeur';
                            break;
                          case 'rejetee':
                            statusColor = Colors.red;
                            statusLabel = 'Rejetée';
                            break;
                          case 'avis_enseignant':
                            statusColor = Colors.blue;
                            statusLabel = "Avis Enseignant donné";
                            break;
                          default:
                            statusColor = Colors.orange;
                            statusLabel = 'En attente';
                        }

                        return Card(
                          elevation: 1.5,
                          margin: const EdgeInsets.only(bottom: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      DateFormat('dd MMMM yyyy à HH:mm').format(rec.createdAt),
                                      style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: statusColor.withValues(alpha: 0.1),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(color: statusColor.withValues(alpha: 0.4)),
                                      ),
                                      child: Text(
                                        statusLabel,
                                        style: TextStyle(
                                          color: statusColor,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  rec.motif,
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                                ),
                                if (rec.pieceJointeUrl != null) ...[
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      const Icon(Icons.attachment, size: 14, color: Colors.indigo),
                                      const SizedBox(width: 4),
                                      Text(
                                        "Pièce justificative jointe",
                                        style: TextStyle(fontSize: 12, color: Colors.indigo.shade800),
                                      ),
                                    ],
                                  ),
                                ],
                                if (rec.avisEnseignant != null) ...[
                                  const Divider(height: 16),
                                  Text(
                                    "Avis Enseignant : ${rec.avisEnseignant}",
                                    style: TextStyle(fontSize: 12, color: Colors.blue.shade900, fontStyle: FontStyle.italic),
                                  ),
                                ],
                                if (rec.decisionDirecteur != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    "Décision Directeur : ${rec.decisionDirecteur}",
                                    style: TextStyle(fontSize: 12, color: Colors.green.shade900, fontWeight: FontWeight.bold),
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
    );
  }
}
