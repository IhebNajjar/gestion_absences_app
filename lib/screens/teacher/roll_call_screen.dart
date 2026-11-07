import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/seance.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/timetable_provider.dart';
import '../../widgets/attendance_badge.dart';

class RollCallScreen extends StatefulWidget {
  final Seance seance;
  final bool readOnly;

  const RollCallScreen({
    super.key,
    required this.seance,
    this.readOnly = false,
  });

  @override
  State<RollCallScreen> createState() => _RollCallScreenState();
}

class _RollCallScreenState extends State<RollCallScreen> {
  // Liste des étudiants de la classe DSI 31
  final List<Map<String, String>> _students = [
    {'id': '77777777-7777-7777-7777-777777777771', 'name': 'Iheb Najjar'},
    {'id': '77777777-7777-7777-7777-777777777772', 'name': 'Sarah Khalil'},
    {'id': '77777777-7777-7777-7777-777777777773', 'name': 'Ahmed Mansour'},
    {'id': '77777777-7777-7777-7777-777777777774', 'name': 'Mariem Ayadi'},
  ];

  final Map<String, String> _statuses = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final attProv = Provider.of<AttendanceProvider>(context, listen: false);
      attProv.loadPresencesForSeance(widget.seance.id).then((_) {
        // Initialiser la carte des statuts
        for (var s in _students) {
          final p = attProv.seancePresences.where((x) => x.etudiantId == s['id']).firstOrNull;
          _statuses[s['id']!] = p?.status ?? 'present';
        }
        setState(() {});
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final timetable = Provider.of<TimetableProvider>(context);
    final auth = Provider.of<AuthProvider>(context);
    final attProv = Provider.of<AttendanceProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.readOnly ? "Inspection Séance" : "Fiche d'Appel"),
        backgroundColor: Colors.indigo.shade800,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // En-tête de la séance
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.indigo.shade50,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        widget.seance.matiereLabel ?? 'Cours',
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.indigo,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        widget.seance.classCode ?? 'DSI31',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.room, size: 16, color: Colors.indigo.shade700),
                    const SizedBox(width: 4),
                    Text(widget.seance.salle),
                    const SizedBox(width: 16),
                    Icon(Icons.access_time, size: 16, color: Colors.indigo.shade700),
                    const SizedBox(width: 4),
                    Text('${widget.seance.heureDebut} - ${widget.seance.heureFin}'),
                  ],
                ),
                if (!widget.readOnly) ...[
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          Icon(Icons.qr_code_scanner, size: 20, color: Colors.indigo.shade700),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text("Auto-déclaration étudiants", style: TextStyle(fontWeight: FontWeight.bold)),
                              Text(
                                widget.seance.autoDeclarationOuverte
                                    ? "Ouverte (Code PIN : ${widget.seance.codePin ?? '1234'})"
                                    : "Fermée",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: widget.seance.autoDeclarationOuverte ? Colors.green.shade800 : Colors.grey.shade600,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Switch(
                        value: widget.seance.autoDeclarationOuverte,
                        activeThumbColor: Colors.green,
                        onChanged: (val) {
                          timetable.toggleAutoDeclaration(
                            widget.seance.id,
                            val,
                            pin: val ? '1234' : null,
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // Liste des étudiants
          Expanded(
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: _students.length,
              separatorBuilder: (context, index) => const Divider(height: 1),
              itemBuilder: (context, index) {
                final student = _students[index];
                final studentId = student['id']!;
                final studentName = student['name']!;
                final currentStatus = _statuses[studentId] ?? 'present';

                final presence = attProv.seancePresences.where((x) => x.etudiantId == studentId).firstOrNull;
                final isAutoDeclared = presence?.declarationType == 'auto_declare';

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: Colors.indigo.shade100,
                        foregroundColor: Colors.indigo.shade900,
                        child: Text(studentName.substring(0, 1)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(studentName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                            if (isAutoDeclared)
                              Row(
                                children: [
                                  Icon(Icons.check_circle, size: 12, color: Colors.green.shade700),
                                  const SizedBox(width: 4),
                                  Text(
                                    "Auto-déclaré",
                                    style: TextStyle(fontSize: 11, color: Colors.green.shade800, fontWeight: FontWeight.w500),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ),
                      if (widget.readOnly)
                        AttendanceBadge(status: currentStatus)
                      else
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildStatusButton('present', 'P', Colors.green, currentStatus, studentId),
                            const SizedBox(width: 4),
                            _buildStatusButton('retard', 'R', Colors.orange, currentStatus, studentId),
                            const SizedBox(width: 4),
                            _buildStatusButton('absent', 'A', Colors.red, currentStatus, studentId),
                            const SizedBox(width: 4),
                            _buildStatusButton('justifie', 'J', Colors.blue, currentStatus, studentId),
                          ],
                        ),
                    ],
                  ),
                );
              },
            ),
          ),

          if (!widget.readOnly)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, -2)),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.indigo.shade800,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  icon: const Icon(Icons.check_circle),
                  label: const Text("Valider et Clôturer la Fiche", style: TextStyle(fontWeight: FontWeight.bold)),
                  onPressed: () async {
                    final validatorId = auth.currentUser?.id ?? '88888888-8888-8888-8888-888888888888';
                    for (var student in _students) {
                      final sId = student['id']!;
                      final status = _statuses[sId] ?? 'present';
                      await attProv.markStudent(
                        seanceId: widget.seance.id,
                        studentId: sId,
                        studentName: student['name']!,
                        status: status,
                        validatorId: validatorId,
                      );
                    }
                    await timetable.setSeanceStatus(widget.seance.id, 'terminee');
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          backgroundColor: Colors.green,
                          content: Text("✅ Fiche d'appel validée et enregistrée !"),
                        ),
                      );
                      Navigator.pop(context);
                    }
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStatusButton(String status, String label, Color color, String currentStatus, String studentId) {
    final isSelected = currentStatus == status;
    return GestureDetector(
      onTap: () {
        setState(() {
          _statuses[studentId] = status;
        });
      },
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? color : color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: color, width: isSelected ? 2 : 1),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : color,
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}
