import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../models/seance.dart';
import '../../providers/auth_provider.dart';
import '../../providers/claim_provider.dart';
import '../../providers/timetable_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/seance_card.dart';
import '../../widgets/ui_kit.dart';

class TimetableScreen extends StatelessWidget {
  const TimetableScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final timetable = context.watch<TimetableProvider>();
    final auth = context.watch<AuthProvider>();
    final claims = context.watch<ClaimProvider>();
    final user = auth.currentUser;
    final selectedDate = timetable.selectedDate;

    final startOfWeek = selectedDate.subtract(
      Duration(days: selectedDate.weekday - 1),
    );
    final weekDays = List.generate(6, (i) => startOfWeek.add(Duration(days: i)));

    final openDeclarations =
        timetable.seances.where((s) => s.autoDeclarationOuverte).length;
    final completed = timetable.seances.where((s) => s.isFinished).length;
    final activeClaims = user == null
        ? 0
        : claims.reclamations
            .where((c) => c.etudiantId == user.id && !c.isResolved)
            .length;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 26, 24, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1320),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PageHeader(
                eyebrow: 'Interactive timetable',
                title: 'Your week, at a glance',
                subtitle:
                    'Select a day, open a session and record attendance in a few clicks.',
                actions: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.today_outlined, size: 16),
                    label: const Text('Today'),
                    onPressed: () =>
                        timetable.setDate(DateTime.now(), user: user),
                  ),
                  IconButton.outlined(
                    tooltip: 'Previous week',
                    onPressed: () => timetable.shiftWeek(-7, user: user),
                    icon: const Icon(Icons.chevron_left, size: 20),
                  ),
                  IconButton.outlined(
                    tooltip: 'Next week',
                    onPressed: () => timetable.shiftWeek(7, user: user),
                    icon: const Icon(Icons.chevron_right, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              _WeekCard(
                selectedDate: selectedDate,
                weekDays: weekDays,
                onPickDate: (date) => timetable.setDate(date, user: user),
                onPickerRequest: () async {
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: selectedDate,
                    firstDate: DateTime(2024),
                    lastDate: DateTime(2030),
                  );
                  if (picked != null) {
                    timetable.setDate(picked, user: user);
                  }
                },
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  InfoPill(
                    label: '${timetable.seances.length} session${timetable.seances.length == 1 ? '' : 's'} selected',
                    color: AppColors.primary,
                    icon: Icons.event_note_outlined,
                  ),
                  InfoPill(
                    label: '$openDeclarations open for self-declaration',
                    color: AppColors.success,
                    icon: Icons.how_to_reg,
                  ),
                  InfoPill(
                    label: '$completed completed',
                    color: AppColors.textSecondary,
                    icon: Icons.task_alt,
                  ),
                  if (user?.isStudent ?? false)
                    InfoPill(
                      label: '$activeClaims active claim${activeClaims == 1 ? '' : 's'}',
                      color: AppColors.warning,
                      icon: Icons.campaign_outlined,
                    ),
                ],
              ),
              const SizedBox(height: 18),
              if (timetable.isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 70),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (timetable.seances.isEmpty)
                Card(
                  child: EmptyState(
                    icon: Icons.event_busy_outlined,
                    title: 'No sessions scheduled',
                    message:
                        'There are no classes for ${DateFormat('EEEE, MMMM d').format(selectedDate)}. Pick another day from the week strip.',
                    action: OutlinedButton.icon(
                      icon: const Icon(Icons.today_outlined, size: 16),
                      label: const Text('Jump to today'),
                      onPressed: () =>
                          timetable.setDate(DateTime.now(), user: user),
                    ),
                  ),
                )
              else
                _SessionGrid(seances: timetable.seances),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionGrid extends StatelessWidget {
  final List<Seance> seances;

  const _SessionGrid({required this.seances});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 1180
            ? 3
            : width >= 760
                ? 2
                : 1;
        const gap = 14.0;
        final itemWidth = (width - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: seances
              .map(
                (seance) => SizedBox(
                  width: itemWidth,
                  child: SeanceCard(seance: seance),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _WeekCard extends StatelessWidget {
  final DateTime selectedDate;
  final List<DateTime> weekDays;
  final ValueChanged<DateTime> onPickDate;
  final VoidCallback onPickerRequest;

  const _WeekCard({
    required this.selectedDate,
    required this.weekDays,
    required this.onPickDate,
    required this.onPickerRequest,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      DateFormat('MMMM yyyy').format(selectedDate),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(width: 8),
                    const InfoPill(
                      label: 'Week view',
                      color: AppColors.textSecondary,
                      icon: Icons.date_range_outlined,
                    ),
                  ],
                ),
                TextButton.icon(
                  onPressed: onPickerRequest,
                  icon: const Icon(Icons.calendar_month, size: 16),
                  label: const Text('Pick date'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            LayoutBuilder(
              builder: (context, constraints) {
                final useScroll = constraints.maxWidth < 480;
                final dayTiles = weekDays.map((date) {
                  final selected = DateUtils.isSameDay(date, selectedDate);
                  final today = DateUtils.isSameDay(date, DateTime.now());
                  final tile = InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => onPickDate(date),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.primary
                            : today
                                ? AppColors.primary.withValues(alpha: 0.06)
                                : const Color(0xFFF8FAFD),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? AppColors.primary
                              : today
                                  ? AppColors.primary.withValues(alpha: 0.2)
                                  : AppColors.border,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            DateFormat('EEE').format(date).toUpperCase(),
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: selected
                                  ? Colors.white70
                                  : AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('dd').format(date),
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: selected
                                  ? Colors.white
                                  : AppColors.textPrimary,
                            ),
                          ),
                          if (today)
                            Container(
                              margin: const EdgeInsets.only(top: 3),
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.accent
                                    : AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                    ),
                  );

                  if (useScroll) {
                    return SizedBox(
                      width: 62,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: tile,
                      ),
                    );
                  }
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: tile,
                    ),
                  );
                }).toList();

                if (useScroll) {
                  return SizedBox(
                    height: 68,
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(children: dayTiles),
                    ),
                  );
                }

                return SizedBox(
                  height: 68,
                  child: Row(children: dayTiles),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
