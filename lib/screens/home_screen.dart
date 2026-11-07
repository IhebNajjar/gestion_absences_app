import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/timetable_provider.dart';
import 'timetable/timetable_screen.dart';
import 'student/student_dashboard_screen.dart';
import 'student/reclamation_screen.dart';
import 'teacher/teacher_class_screen.dart';
import 'director/director_dashboard_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.currentUser;
    final role = user?.role ?? 'etudiant';

    // Détermine l'écran central selon le rôle actif
    Widget roleSpecificScreen;
    String roleLabel;
    IconData roleIcon;
    Color roleColor;

    if (role == 'enseignant') {
      roleSpecificScreen = const TeacherClassScreen();
      roleLabel = "Enseignant";
      roleIcon = Icons.co_present;
      roleColor = Colors.orange.shade700;
    } else if (role == 'directeur') {
      roleSpecificScreen = const DirectorDashboardScreen();
      roleLabel = "Directeur";
      roleIcon = Icons.admin_panel_settings;
      roleColor = Colors.purple.shade700;
    } else {
      roleSpecificScreen = const StudentDashboardScreen();
      roleLabel = "Étudiant";
      roleIcon = Icons.school;
      roleColor = Colors.green.shade700;
    }

    final screens = [
      const TimetableScreen(),
      roleSpecificScreen,
      const ReclamationScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.indigo.shade900,
        foregroundColor: Colors.white,
        title: Row(
          children: [
            const Icon(Icons.verified_user, color: Colors.amberAccent, size: 22),
            const SizedBox(width: 8),
            const Text(
              "EduPresence DSI 31",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ],
        ),
        actions: [
          // Sélecteur rapide de rôle (Démonstration & Soutenance)
          PopupMenuButton<String>(
            tooltip: "Changer de rôle pour la démo",
            onSelected: (selectedRole) {
              auth.signInAsRole(selectedRole);
              Provider.of<TimetableProvider>(context, listen: false).loadSeances(user: auth.currentUser);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  duration: const Duration(seconds: 1),
                  content: Text("Bascule vers le profil : ${selectedRole.toUpperCase()}"),
                ),
              );
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'etudiant',
                child: Row(
                  children: [
                    Icon(Icons.school, color: Colors.green),
                    SizedBox(width: 8),
                    Text("Étudiant (Iheb Najjar)"),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'enseignant',
                child: Row(
                  children: [
                    Icon(Icons.co_present, color: Colors.orange),
                    SizedBox(width: 8),
                    Text("Enseignant (Pr. Yassine)"),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'directeur',
                child: Row(
                  children: [
                    Icon(Icons.admin_panel_settings, color: Colors.purple),
                    SizedBox(width: 8),
                    Text("Directeur (Dr. Moncef)"),
                  ],
                ),
              ),
            ],
            child: Container(
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: roleColor.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white30),
              ),
              child: Row(
                children: [
                  Icon(roleIcon, size: 16, color: Colors.white),
                  const SizedBox(width: 6),
                  Text(
                    roleLabel,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const Icon(Icons.arrow_drop_down, size: 18, color: Colors.white70),
                ],
              ),
            ),
          ),
        ],
      ),
      body: screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        selectedItemColor: Colors.indigo.shade800,
        unselectedItemColor: Colors.grey.shade600,
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.calendar_today),
            label: "Emploi du temps",
          ),
          BottomNavigationBarItem(
            icon: Icon(roleIcon),
            label: "Mon Espace ($roleLabel)",
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.assignment_turned_in),
            label: "Réclamations",
          ),
        ],
      ),
    );
  }
}
