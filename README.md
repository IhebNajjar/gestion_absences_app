# EduPresence DSI 31 : Plateforme Centralisée de Gestion des Absences

Application mobile et web cross-platform développée en **Flutter** et **Supabase**, conçue pour la gestion moderne, transparente et traçable de l'assiduité scolaire au sein de l'institut.

---

## 🎯 Objectif Principal
Développer une plateforme centralisée d'assiduité connectant les trois acteurs institutionnels :
1. **Les Étudiants** : Suivi de leur assiduité en temps réel, auto-déclaration sur les cours en cours (avec validation par code PIN), et dépôt de réclamations pour contester une absence avec justificatif.
2. **Les Enseignants** : Espace de contrôle pour faire l'appel en un clic, valider ou rectifier les auto-déclarations, et formuler un avis préliminaire sur les réclamations.
3. **Le Directeur** : Tableau de bord institutionnel avec statistiques globales, suivi des étudiants sous le coup d'un seuil d'élimination (≥ 3 absences), arbitrage en dernier ressort des litiges, et consultation du journal d'audit.
4. **Emploi du temps interactif** : Point de convergence central permettant d'accéder aux séances du jour ou de la semaine et d'enregistrer les présences instantanément.

---

## 🏗️ Architecture & Structure du Projet (Niveau Étudiant DSI 31)

```
lib/
├── models/                     # Modèles de données avec fromMap / toMap
│   ├── user_profile.dart       # Profils utilisateurs (Étudiant, Enseignant, Directeur)
│   ├── class_model.dart        # Classes (ex. DSI 31)
│   ├── matiere.dart            # Matières, coefficients et seuils d'absences
│   ├── seance.dart             # Séances programmées dans l'emploi du temps
│   ├── presence.dart           # Fiches de présence et statuts (Présent, Absent, Retard, Justifié)
│   └── reclamation.dart        # Contestations d'absence et arbitrages
├── services/
│   └── supabase_service.dart   # Couche d'accès aux données Supabase avec fallback de démo
├── providers/                  # Gestion d'état réactive (ChangeNotifier & Provider)
│   ├── auth_provider.dart      # Session utilisateur et sélecteur de rôle instantané
│   ├── timetable_provider.dart # Navigation dans l'emploi du temps et séances
│   ├── attendance_provider.dart# Moteur d'appel, auto-déclaration PIN et calculs de taux
│   └── claim_provider.dart     # Circuit complet des réclamations et arbitrage
├── screens/
│   ├── timetable/              # Emploi du temps interactif par jour/semaine
│   ├── student/                # Dashboard étudiant, jauges et réclamations
│   ├── teacher/                # Fiche d'appel séance & avis enseignant
│   ├── director/               # Supervision globale, seuils d'élimination & arbitrage
│   └── home_screen.dart        # Écran principal avec sélecteur de rôle et barre de navigation
├── widgets/                    # Composants visuels réutilisables
│   ├── attendance_badge.dart   # Badges colorés de statut
│   ├── seance_card.dart        # Carte de séance avec actions directes
│   └── stat_card.dart          # Cartes d'indicateurs KPIs
└── main.dart                   # Point d'entrée, initialisation locale fr_FR et thème
```

---

## 🗄️ Base de Données (Supabase PostgreSQL)

Le script SQL complet est disponible dans le fichier [`supabase_schema.sql`](supabase_schema.sql) :
* Tables relationnelles : `classes`, `matieres`, `profiles`, `seances`, `presences`, `reclamations`, `audit_logs`.
* Politiques de sécurité **Row Level Security (RLS)** activées.
* Jeu de données de test complet injecté pour la classe DSI 31.

---

## 👥 Comptes de Démonstration Intégrés

Un bouton sélecteur de rôle est disponible directement dans la barre supérieure de l'application pour basculer en un clic :
* **Étudiant** : `iheb.najjar@dsi31.tn` (*Iheb Najjar* - Classe DSI 31)
* **Enseignant** : `prof@dsi31.tn` (*Pr. Yassine Trabelsi*)
* **Directeur** : `directeur@dsi31.tn` (*Dr. Moncef Ben Salem*)

---

## 🚀 Lancement & Tests

### 1. Installation des dépendances
```bash
flutter pub get
```

### 2. Exécution des tests automatisés
```bash
flutter test
```
* **9/9 tests réussis** (Modèles, logique d'assiduité, vérification PIN, calcul de taux et test d'intégration widget).

### 3. Analyse statique
```bash
dart analyze
```
* **0 erreur, 0 avertissement** (Code 100% conforme aux règles officielles de Flutter).

### 4. Lancer l'application sur Microsoft Edge (Web)
```bash
flutter run -d edge
```
