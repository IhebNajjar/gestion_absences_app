import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:gestion_absences_app/main.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('fr_FR', null);
  });

  testWidgets('EduPresenceApp smoke test: verifies AppBar, Navigation and Roles', (WidgetTester tester) async {
    await tester.pumpWidget(const EduPresenceApp());
    await tester.pumpAndSettle();

    // Vérifie le titre de l'application
    expect(find.text('EduPresence DSI 31'), findsOneWidget);

    // Vérifie le sélecteur de rôle en haut
    expect(find.text('Étudiant'), findsWidgets);

    // Vérifie la barre de navigation du bas
    expect(find.text('Emploi du temps'), findsOneWidget);
    expect(find.text('Réclamations'), findsOneWidget);

    // Bascule d'onglet vers Réclamations
    await tester.tap(find.text('Réclamations'));
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle Réclamation'), findsOneWidget);
    expect(find.text('Mes Demandes'), findsOneWidget);
  });
}
