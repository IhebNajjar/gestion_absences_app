import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../data/demo_data.dart';
import '../../models/presence.dart';
import '../../models/seance.dart';
import '../../models/user_profile.dart';
import '../../providers/attendance_provider.dart';
import '../../providers/audit_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/supervision_provider.dart';
import '../../providers/timetable_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/attendance_badge.dart';
import '../../widgets/ui_kit.dart';
import '../../widgets/user_avatar.dart';

/// Attendance sheet for a single session.
///
/// Teachers can take the roll call, validate pending self-declarations and
/// correct a status before closing the session. The director opens the same
/// sheet in read-only mode for inspection.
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
  final Map<String, String> _statuses = {};
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  String _statusFilter = 'all';
  String _sortBy = 'name_az';
  bool _initialized = false;
  bool _saving = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final attendance = context.read<AttendanceProvider>();
    final supervision = context.read<SupervisionProvider>();
    await attendance.loadPresencesForSeance(widget.seance.id);
    if (supervision.students.isEmpty) {
      await supervision.loadAll();
    }
    if (!mounted) return;
    _applyExistingPresences(attendance.seancePresences);
    setState(() => _initialized = true);
  }

  void _applyExistingPresences(List<Presence> presences) {
    _statuses.clear();
    for (final student in _students) {
      Presence? match;
      for (final presence in presences) {
        if (presence.etudiantId == student.id) {
          match = presence;
          break;
        }
      }
      _statuses[student.id] = match?.status ?? 'present';
    }
  }

  List<UserProfile> get _students {
    final supervision = context.read<SupervisionProvider>();
    return supervision.students.isNotEmpty
        ? supervision.students
        : DemoData.students;
  }

  @override
  Widget build(BuildContext context) {
    final attendance = context.watch<AttendanceProvider>();
    final auth = context.watch<AuthProvider>();
    final students = _students;
    final statuses = students
        .map((student) => _statuses[student.id] ?? 'present')
        .toList();
    final counts = <String, int>{};
    for (final status in statuses) {
      counts[status] = (counts[status] ?? 0) + 1;
    }
    final pending = attendance.seancePresences
        .where((presence) => presence.isPendingValidation)
        .length;
    final canEdit = !widget.readOnly && auth.currentUser?.isTeacher == true;

    final filteredStudents = students.where((student) {
      if (_statusFilter != 'all') {
        final currentStatus = _statuses[student.id] ?? 'present';
        if (currentStatus != _statusFilter) return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final name = student.fullName.toLowerCase();
        final email = student.email.toLowerCase();
        if (!name.contains(q) && !email.contains(q)) return false;
      }
      return true;
    }).toList();

    if (_sortBy == 'name_az') {
      filteredStudents.sort((a, b) => a.fullName.compareTo(b.fullName));
    } else if (_sortBy == 'absent_first') {
      final order = {'absent': 0, 'retard': 1, 'justifie': 2, 'present': 3};
      filteredStudents.sort((a, b) {
        final sa = order[_statuses[a.id] ?? 'present'] ?? 4;
        final sb = order[_statuses[b.id] ?? 'present'] ?? 4;
        return sa.compareTo(sb);
      });
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          widget.readOnly ? 'Session attendance sheet' : 'Take roll call',
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: Text(
                widget.seance.classCode ?? 'DSI31',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Colors.white70,
                ),
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SessionHero(seance: widget.seance, readOnly: widget.readOnly),
                const SizedBox(height: 14),
                _Counters(counts: counts, total: students.length, pending: pending),
                const SizedBox(height: 14),
                if (!_initialized)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 50),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else
                  ContentCard(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SectionHeader(
                          title: 'Class register',
                          subtitle:
                              '${students.length} students • $pending self-declaration${pending == 1 ? '' : 's'} awaiting validation',
                          trailing: canEdit
                              ? TextButton.icon(
                                  onPressed: () => _markAll(students, 'present'),
                                  icon: const Icon(Icons.groups, size: 15),
                                  label: const Text('All present'),
                                )
                              : null,
                        ),
                        const SizedBox(height: 14),
                        // Search & Sort bar
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _searchController,
                                onChanged: (val) => setState(() => _searchQuery = val),
                                style: const TextStyle(fontSize: 12.5),
                                decoration: InputDecoration(
                                  hintText: 'Search student by name or email...',
                                  hintStyle: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                                  prefixIcon: const Icon(Icons.search, size: 18),
                                  suffixIcon: _searchQuery.isNotEmpty
                                      ? IconButton(
                                          icon: const Icon(Icons.clear, size: 16),
                                          onPressed: () {
                                            _searchController.clear();
                                            setState(() => _searchQuery = '');
                                          },
                                        )
                                      : null,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  filled: true,
                                  fillColor: const Color(0xFFF8FAFD),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(9),
                                    borderSide: const BorderSide(color: AppColors.border),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(9),
                                    borderSide: const BorderSide(color: AppColors.border),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF8FAFD),
                                borderRadius: BorderRadius.circular(9),
                                border: Border.all(color: AppColors.border),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _sortBy,
                                  icon: const Icon(Icons.sort, size: 16, color: AppColors.primary),
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                  onChanged: (val) {
                                    if (val != null) setState(() => _sortBy = val);
                                  },
                                  items: const [
                                    DropdownMenuItem(
                                      value: 'name_az',
                                      child: Text('Name (A - Z)'),
                                    ),
                                    DropdownMenuItem(
                                      value: 'absent_first',
                                      child: Text('Absences first'),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // Quick Status Filter Pills
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: [
                            _rollFilterChip(
                              label: 'All (${students.length})',
                              isSelected: _statusFilter == 'all',
                              onTap: () => setState(() => _statusFilter = 'all'),
                            ),
                            _rollFilterChip(
                              label: 'Present (${counts['present'] ?? 0})',
                              isSelected: _statusFilter == 'present',
                              activeColor: AppColors.success,
                              onTap: () => setState(() => _statusFilter = 'present'),
                            ),
                            _rollFilterChip(
                              label: 'Absent (${counts['absent'] ?? 0})',
                              isSelected: _statusFilter == 'absent',
                              activeColor: AppColors.danger,
                              onTap: () => setState(() => _statusFilter = 'absent'),
                            ),
                            _rollFilterChip(
                              label: 'Late (${counts['retard'] ?? 0})',
                              isSelected: _statusFilter == 'retard',
                              activeColor: AppColors.warning,
                              onTap: () => setState(() => _statusFilter = 'retard'),
                            ),
                            _rollFilterChip(
                              label: 'Excused (${counts['justifie'] ?? 0})',
                              isSelected: _statusFilter == 'justifie',
                              activeColor: AppColors.info,
                              onTap: () => setState(() => _statusFilter = 'justifie'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        if (filteredStudents.isEmpty)
                          EmptyState(
                            icon: Icons.person_search_outlined,
                            title: 'No student matches your filter',
                            message: 'Try clearing the search query or status filter.',
                            action: OutlinedButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                  _statusFilter = 'all';
                                });
                              },
                              child: const Text('Reset search'),
                            ),
                          )
                        else
                          ...filteredStudents.map((student) {
                            final status = _statuses[student.id] ?? 'present';
                            Presence? presence;
                            for (final item in attendance.seancePresences) {
                              if (item.etudiantId == student.id) {
                                presence = item;
                                break;
                              }
                            }
                            return _StudentRow(
                              student: student,
                              status: status,
                              presence: presence,
                              readOnly: !canEdit,
                              onChanged: (value) {
                                setState(() => _statuses[student.id] = value);
                              },
                            );
                          }),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: canEdit
          ? SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'P ${counts['present'] ?? 0}  •  L ${counts['retard'] ?? 0}  •  '
                        'A ${counts['absent'] ?? 0}  •  E ${counts['justifie'] ?? 0}',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                    OutlinedButton(
                      onPressed: _saving ? null : () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      onPressed: _saving ? null : () => _save(students),
                      icon: _saving
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check_circle_outline, size: 17),
                      label: Text(_saving ? 'Saving...' : 'Validate roll call'),
                    ),
                  ],
                ),
              ),
            )
          : null,
    );
  }

  void _markAll(List<UserProfile> students, String status) {
    setState(() {
      for (final student in students) {
        _statuses[student.id] = status;
      }
    });
  }

  Future<void> _save(List<UserProfile> students) async {
    final auth = context.read<AuthProvider>();
    final attendance = context.read<AttendanceProvider>();
    final timetable = context.read<TimetableProvider>();
    final audit = context.read<AuditProvider>();
    final user = auth.currentUser;
    if (user == null) return;

    setState(() => _saving = true);
    try {
      for (final student in students) {
        await attendance.markStudent(
          seanceId: widget.seance.id,
          studentId: student.id,
          studentName: student.fullName,
          status: _statuses[student.id] ?? 'present',
          validatorId: user.id,
          seance: widget.seance,
        );
      }
      if (widget.seance.autoDeclarationOuverte) {
        await timetable.toggleAutoDeclaration(
          widget.seance.id,
          false,
          user: user,
        );
      }
      await timetable.setSeanceStatus(widget.seance.id, 'terminee', user: user);

      final present = _statuses.values.where((s) => s == 'present').length;
      final late = _statuses.values.where((s) => s == 'retard').length;
      final absent = _statuses.values.where((s) => s == 'absent').length;
      final excused = _statuses.values.where((s) => s == 'justifie').length;

      audit.log(
        actor: user,
        action: 'ROLL_CALL_VALIDATED',
        description:
            'Validated the roll call for ${widget.seance.matiereLabel ?? 'a session'}. '
            '$present present, $late late, $absent absent, $excused excused.',
        category: 'attendance',
        targetTable: 'seances',
        targetId: widget.seance.id,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.success,
          content: Text('Roll call validated and the session is now closed.'),
        ),
      );
      Navigator.pop(context);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _rollFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    Color activeColor = AppColors.primary,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withValues(alpha: 0.12)
              : const Color(0xFFF3F5FA),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? activeColor : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
            color: isSelected ? activeColor : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}

class _SessionHero extends StatelessWidget {
  final Seance seance;
  final bool readOnly;

  const _SessionHero({required this.seance, required this.readOnly});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary, Color(0xFF3657B7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 7,
            runSpacing: 6,
            children: [
              _pill(
                readOnly ? 'Read-only inspection' : 'Roll call in progress',
                readOnly ? Icons.visibility_outlined : Icons.fact_check_outlined,
              ),
              _pill(seance.statusLabel, Icons.radio_button_checked),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            seance.matiereLabel ?? 'Course session',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${DateFormat('EEEE, MMMM d, yyyy').format(seance.dateSeance)} • '
            '${seance.heureDebut} – ${seance.heureFin}',
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _meta(Icons.tag, seance.matiereCode ?? '—'),
              _meta(Icons.room_outlined, seance.salle),
              _meta(Icons.groups_outlined, seance.classCode ?? 'DSI31'),
              _meta(Icons.person_outline, seance.enseignantName ?? 'Teacher'),
              if (seance.autoDeclarationOuverte)
                _meta(
                  Icons.qr_code_2,
                  'PIN ${seance.codePin ?? '—'} active',
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _pill(String label, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.accent),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _meta(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: Colors.white60),
        const SizedBox(width: 5),
        Text(
          text,
          style: const TextStyle(color: Colors.white70, fontSize: 10.5),
        ),
      ],
    );
  }
}

class _Counters extends StatelessWidget {
  final Map<String, int> counts;
  final int total;
  final int pending;

  const _Counters({
    required this.counts,
    required this.total,
    required this.pending,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        InfoPill(
          label: '$total students',
          color: AppColors.primary,
          icon: Icons.groups_outlined,
        ),
        InfoPill(
          label: '${counts['present'] ?? 0} present',
          color: AppColors.success,
          icon: Icons.check_circle_outline,
        ),
        InfoPill(
          label: '${counts['retard'] ?? 0} late',
          color: AppColors.warning,
          icon: Icons.schedule,
        ),
        InfoPill(
          label: '${counts['absent'] ?? 0} absent',
          color: AppColors.danger,
          icon: Icons.cancel_outlined,
        ),
        InfoPill(
          label: '${counts['justifie'] ?? 0} excused',
          color: AppColors.info,
          icon: Icons.verified_outlined,
        ),
        if (pending > 0)
          InfoPill(
            label: '$pending to validate',
            color: AppColors.warning,
            icon: Icons.hourglass_top,
          ),
      ],
    );
  }
}

class _StudentRow extends StatelessWidget {
  final UserProfile student;
  final String status;
  final Presence? presence;
  final bool readOnly;
  final ValueChanged<String> onChanged;

  const _StudentRow({
    required this.student,
    required this.status,
    required this.presence,
    required this.readOnly,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFD),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 620;
          final identity = Row(
            children: [
              UserAvatar(name: student.fullName, radius: 17),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Wrap(
                      spacing: 6,
                      runSpacing: 3,
                      children: [
                        Text(
                          student.email,
                          style: const TextStyle(
                            fontSize: 9.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (presence?.isSelfDeclared ?? false)
                          InfoPill(
                            label: presence!.isPendingValidation
                                ? 'Self-declared • pending'
                                : 'Self-declared',
                            color: AppColors.info,
                            icon: Icons.person_outline,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );

          final selector = readOnly
              ? AttendanceBadge(status: status)
              : _StatusSelector(status: status, onChanged: onChanged);

          if (compact) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                identity,
                const SizedBox(height: 9),
                selector,
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: identity),
              const SizedBox(width: 12),
              selector,
            ],
          );
        },
      ),
    );
  }
}

class _StatusSelector extends StatelessWidget {
  final String status;
  final ValueChanged<String> onChanged;

  const _StatusSelector({required this.status, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        _button('present', 'Present', Icons.check, AppColors.success),
        _button('retard', 'Late', Icons.schedule, AppColors.warning),
        _button('absent', 'Absent', Icons.close, AppColors.danger),
        _button('justifie', 'Excused', Icons.verified_outlined, AppColors.info),
      ],
    );
  }

  Widget _button(String value, String label, IconData icon, Color color) {
    final selected = status == value;
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => onChanged(value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 130),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? color : color.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? color : color.withValues(alpha: 0.2),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 13, color: selected ? Colors.white : color),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? Colors.white : color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
