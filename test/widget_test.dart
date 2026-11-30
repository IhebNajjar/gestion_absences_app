import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:gestion_absences_app/main.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('en_US', null);
  });

  testWidgets('Login screen exposes English role-based demo access',
      (WidgetTester tester) async {
    await tester.pumpWidget(const EduPresenceApp());
    await tester.pumpAndSettle();

    // Brand and English call to action.
    expect(find.text('EduPresence'), findsWidgets);
    expect(find.text('Sign in'), findsWidgets);

    // One-click demo profiles for the three roles.
    expect(find.text('Student'), findsOneWidget);
    expect(find.text('Teacher'), findsOneWidget);
    expect(find.text('Director'), findsOneWidget);
  });

  testWidgets('Selecting a demo role opens the workspace shell',
      (WidgetTester tester) async {
    await tester.pumpWidget(const EduPresenceApp());
    await tester.pumpAndSettle();

    final studentTile = find.text('Student');
    await tester.ensureVisible(studentTile);
    await tester.pumpAndSettle();
    await tester.tap(studentTile);
    await tester.pumpAndSettle();

    // The authenticated shell replaces the login screen.
    expect(find.text('Timetable'), findsWidgets);
    expect(find.text('DEMO ACCESS'), findsNothing);
  });
}
