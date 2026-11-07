import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/timetable_provider.dart';
import '../../widgets/seance_card.dart';

class TimetableScreen extends StatelessWidget {
  const TimetableScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final timetable = Provider.of<TimetableProvider>(context);
    final auth = Provider.of<AuthProvider>(context);
    final selectedDate = timetable.selectedDate;

    // Génère les jours de la semaine courante (Lundi à Samedi)
    final startOfWeek = selectedDate.subtract(Duration(days: selectedDate.weekday - 1));
    final weekDays = List.generate(6, (i) => startOfWeek.add(Duration(days: i)));

    return Scaffold(
      body: Column(
        children: [
          // Sélecteur de date horizontal
          Container(
            color: Colors.indigo.shade800,
            padding: const EdgeInsets.only(top: 12, bottom: 16),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        DateFormat('MMMM yyyy', 'fr_FR').format(selectedDate).toUpperCase(),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          letterSpacing: 1,
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.calendar_month, color: Colors.white),
                        onPressed: () async {
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: selectedDate,
                            firstDate: DateTime(2025),
                            lastDate: DateTime(2028),
                          );
                          if (picked != null) {
                            timetable.setDate(picked, user: auth.currentUser);
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Row(
                    children: weekDays.map((date) {
                      final isSelected = DateUtils.isSameDay(date, selectedDate);
                      final dayName = DateFormat('E', 'fr_FR').format(date);
                      final dayNumber = DateFormat('dd').format(date);

                      return GestureDetector(
                        onTap: () => timetable.setDate(date, user: auth.currentUser),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.white : Colors.indigo.shade700,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Column(
                            children: [
                              Text(
                                dayName.toUpperCase(),
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: isSelected ? Colors.indigo.shade900 : Colors.white70,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                dayNumber,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected ? Colors.indigo.shade900 : Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),

          // Liste des Séances du jour
          Expanded(
            child: timetable.isLoading
                ? const Center(child: CircularProgressIndicator())
                : timetable.seances.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.event_busy, size: 56, color: Colors.grey.shade400),
                            const SizedBox(height: 12),
                            Text(
                              "Aucun cours programmé ce jour",
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey.shade600,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: () => timetable.loadSeances(user: auth.currentUser),
                        child: ListView.builder(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: timetable.seances.length,
                          itemBuilder: (context, index) {
                            final seance = timetable.seances[index];
                            return SeanceCard(seance: seance);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
