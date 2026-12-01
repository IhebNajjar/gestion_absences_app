import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/user_profile.dart';
import '../providers/attendance_provider.dart';
import '../providers/audit_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/claim_provider.dart';
import '../providers/supervision_provider.dart';
import '../providers/timetable_provider.dart';
import '../screens/director/director_dashboard_screen.dart';
import '../screens/student/claims_screen.dart';
import '../screens/student/student_dashboard_screen.dart';
import '../screens/teacher/teacher_dashboard_screen.dart';
import '../screens/timetable/timetable_screen.dart';
import '../theme/app_theme.dart';
import '../widgets/ai_assistant_sheet.dart';
import '../widgets/user_avatar.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  void _loadData() {
    final auth = context.read<AuthProvider>();
    final user = auth.currentUser;
    if (user == null) return;
    final timetable = context.read<TimetableProvider>();
    final attendance = context.read<AttendanceProvider>();
    final claims = context.read<ClaimProvider>();
    final audit = context.read<AuditProvider>();
    final supervision = context.read<SupervisionProvider>();

    timetable.loadSeances(user: user);
    claims.loadReclamations(studentId: user.isStudent ? user.id : null);

    if (user.isStudent) {
      attendance.loadPresencesForStudent(user.id);
    } else if (user.isTeacher) {
      attendance.loadPresencesForTeacher(user.id);
    } else if (user.isDirector) {
      supervision.loadAll();
      audit.loadAuditLogs();
    }
  }

  void _onRoleChanged(String role) {
    final auth = context.read<AuthProvider>();
    if (role == 'logout') {
      context.read<AuditProvider>().log(
            actor: auth.currentUser!,
            action: 'SIGN_OUT',
            description: 'Signed out of EduPresence.',
            category: 'system',
            targetTable: 'profiles',
            targetId: auth.currentUser!.id,
          );
      auth.signOut();
      return;
    }

    auth.signInAsRole(role);
    final user = auth.currentUser;
    if (user == null) return;
    context.read<AuditProvider>().log(
          actor: user,
          action: 'ROLE_SWITCH',
          description:
              'Switched the demonstration profile to ${_roleLabel(user.role)} (${user.fullName}).',
          category: 'system',
          targetTable: 'profiles',
          targetId: user.id,
        );
    setState(() => _index = 0);
    _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final claims = context.watch<ClaimProvider>();
    final user = auth.currentUser;
    if (user == null) return const SizedBox.shrink();

    final pendingCount = user.isStudent
        ? claims.reclamations.where((c) => c.isAwaitingDirector).length
        : claims.reclamations.where((c) => c.isPending).length;

    final pages = _buildPages(user);
    final compact = MediaQuery.sizeOf(context).width < 1020;
    final pageTitle = _navItems(user)[_index.clamp(0, 2)].label;

    final content = Column(
      children: [
        _TopBar(
          title: pageTitle,
          user: user,
          pendingCount: pendingCount,
          compact: compact,
          onRoleChanged: _onRoleChanged,
          onOpenClaims: () => setState(() => _index = 2),
        ),
        Expanded(
          child: IndexedStack(
            key: ValueKey(user.id),
            index: _index,
            children: pages,
          ),
        ),
        if (compact)
          _BottomNav(
            items: _navItems(user),
            index: _index,
            pendingCount: pendingCount,
            onSelected: (value) => setState(() => _index = value),
          ),
      ],
    );

    if (compact) {
      return Scaffold(
        body: SafeArea(child: content),
        floatingActionButton: const Padding(
          padding: EdgeInsets.only(bottom: 60),
          child: AiAssistantFab(),
        ),
      );
    }

    return Scaffold(
      floatingActionButton: const AiAssistantFab(),
      body: Row(
        children: [
          _Sidebar(
            user: user,
            items: _navItems(user),
            index: _index,
            pendingCount: pendingCount,
            onSelected: (value) => setState(() => _index = value),
            onRoleChanged: _onRoleChanged,
          ),
          Expanded(child: content),
        ],
      ),
    );
  }

  List<Widget> _buildPages(UserProfile user) {
    if (user.isTeacher) {
      return [
        const TimetableScreen(),
        TeacherDashboardScreen(
          onOpenClaims: () => setState(() => _index = 2),
          onOpenTimetable: () => setState(() => _index = 0),
        ),
        const ClaimsScreen(),
      ];
    }
    if (user.isDirector) {
      return const [
        TimetableScreen(),
        DirectorDashboardScreen(),
        ClaimsScreen(),
      ];
    }
    return [
      const TimetableScreen(),
      StudentDashboardScreen(
        onOpenClaims: () => setState(() => _index = 2),
        onOpenTimetable: () => setState(() => _index = 0),
      ),
      const ClaimsScreen(),
    ];
  }

  List<_NavItem> _navItems(UserProfile user) {
    if (user.isTeacher) {
      return const [
        _NavItem(icon: Icons.calendar_month_outlined, label: 'Timetable'),
        _NavItem(icon: Icons.co_present_outlined, label: 'Teaching Hub'),
        _NavItem(icon: Icons.assignment_turned_in_outlined, label: 'Claims Desk'),
      ];
    }
    if (user.isDirector) {
      return const [
        _NavItem(icon: Icons.calendar_month_outlined, label: 'Timetable'),
        _NavItem(icon: Icons.insights_outlined, label: 'Supervision'),
        _NavItem(icon: Icons.gavel_outlined, label: 'Claims'),
      ];
    }
    return const [
      _NavItem(icon: Icons.calendar_month_outlined, label: 'Timetable'),
      _NavItem(icon: Icons.school_outlined, label: 'My Space'),
      _NavItem(icon: Icons.assignment_turned_in_outlined, label: 'Claims'),
    ];
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'enseignant':
        return 'Teacher';
      case 'directeur':
        return 'Director';
      default:
        return 'Student';
    }
  }
}

class _NavItem {
  final IconData icon;
  final String label;

  const _NavItem({required this.icon, required this.label});
}

class _Sidebar extends StatelessWidget {
  final UserProfile user;
  final List<_NavItem> items;
  final int index;
  final int pendingCount;
  final ValueChanged<int> onSelected;
  final ValueChanged<String> onRoleChanged;

  const _Sidebar({
    required this.user,
    required this.items,
    required this.index,
    required this.pendingCount,
    required this.onSelected,
    required this.onRoleChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 260,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(right: BorderSide(color: AppColors.border)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(
                    Icons.verified_user_outlined,
                    color: AppColors.accent,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'EduPresence',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                      ),
                    ),
                    Text(
                      'DSI 31 INSTITUTE',
                      style: TextStyle(
                        fontSize: 8.5,
                        letterSpacing: 1.2,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 22),
            child: Text(
              'WORKSPACE',
              style: TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.3,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(height: 8),
          ...List.generate(items.length, (i) {
            final item = items[i];
            final selected = i == index;
            final showBadge = i == 2 && pendingCount > 0;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => onSelected(i),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primary.withValues(alpha: 0.08)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: selected
                          ? AppColors.primary.withValues(alpha: 0.12)
                          : Colors.transparent,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        item.icon,
                        size: 18,
                        color: selected
                            ? AppColors.primary
                            : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          item.label,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight:
                                selected ? FontWeight.w700 : FontWeight.w500,
                            color: selected
                                ? AppColors.primary
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (showBadge)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.warning.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$pendingCount',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: AppColors.warning,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            );
          }),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9FD),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      UserAvatar(name: user.fullName, radius: 17),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.fullName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              _roleLabel(user.role),
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        textStyle: const TextStyle(fontSize: 11),
                      ),
                      icon: const Icon(Icons.swap_horiz, size: 14),
                      label: const Text('Switch demo role'),
                      onPressed: () => _showRoleMenu(context),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(14, 0, 14, 16),
            child: Text(
              'Demo build • Supabase-ready',
              style: TextStyle(fontSize: 9, color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  void _showRoleMenu(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Switch demo role',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              const Text(
                'Presentation shortcuts for the evaluation.',
                style: TextStyle(fontSize: 11, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              _roleTile(ctx, 'Student', 'Iheb Najjar • DSI 31', 'etudiant'),
              _roleTile(ctx, 'Teacher', 'Pr. Yassine Trabelsi', 'enseignant'),
              _roleTile(ctx, 'Director', 'Dr. Moncef Ben Salem', 'directeur'),
              const SizedBox(height: 6),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.logout, color: AppColors.danger),
                title: const Text('Sign out'),
                onTap: () {
                  Navigator.pop(ctx);
                  onRoleChanged('logout');
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roleTile(BuildContext context, String title, String subtitle, String role) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        role == 'etudiant'
            ? Icons.school_outlined
            : role == 'enseignant'
                ? Icons.co_present_outlined
                : Icons.account_balance_outlined,
        color: AppColors.primary,
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle),
      onTap: () {
        Navigator.pop(context);
        onRoleChanged(role);
      },
    );
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'enseignant':
        return 'Teacher';
      case 'directeur':
        return 'Director';
      default:
        return 'Student';
    }
  }
}

class _TopBar extends StatelessWidget {
  final String title;
  final UserProfile user;
  final int pendingCount;
  final bool compact;
  final ValueChanged<String> onRoleChanged;
  final VoidCallback onOpenClaims;

  const _TopBar({
    required this.title,
    required this.user,
    required this.pendingCount,
    required this.compact,
    required this.onRoleChanged,
    required this.onOpenClaims,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      padding: EdgeInsets.symmetric(horizontal: compact ? 14 : 28),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          if (compact) ...[
            Container(
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(
                Icons.verified_user_outlined,
                color: AppColors.accent,
                size: 17,
              ),
            ),
            const SizedBox(width: 8),
            const Flexible(
              child: Text(
                'EduPresence',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
          ],
          if (!compact) ...[
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(width: 12),
            Container(
              width: 1,
              height: 20,
              color: AppColors.border,
            ),
            const SizedBox(width: 12),
            Text(
              DateFormat('EEEE, MMMM d, yyyy').format(DateTime.now()),
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.textSecondary,
              ),
            ),
          ],
          const Spacer(),
          if (compact)
            IconButton(
              tooltip: 'AI Copilot',
              onPressed: () => showAiAssistantSheet(context),
              icon: const Icon(
                Icons.auto_awesome,
                color: AppColors.primary,
                size: 20,
              ),
            )
          else
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => showAiAssistantSheet(context),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.auto_awesome, size: 14, color: AppColors.primary),
                    SizedBox(width: 4),
                    Text(
                      'AI Copilot',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Pending claims',
            onPressed: onOpenClaims,
            icon: Badge.count(
              count: pendingCount,
              isLabelVisible: pendingCount > 0,
              backgroundColor: AppColors.warning,
              child: const Icon(
                Icons.notifications_none_rounded,
                color: AppColors.textSecondary,
                size: 21,
              ),
            ),
          ),
          const SizedBox(width: 4),
          _RoleMenuButton(
            user: user,
            onRoleChanged: onRoleChanged,
            compact: compact,
          ),
        ],
      ),
    );
  }
}

class _RoleMenuButton extends StatelessWidget {
  final UserProfile user;
  final ValueChanged<String> onRoleChanged;
  final bool compact;

  const _RoleMenuButton({
    required this.user,
    required this.onRoleChanged,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Account',
      onSelected: onRoleChanged,
      itemBuilder: (context) => const [
        PopupMenuItem(value: 'etudiant', child: Text('Student demo profile')),
        PopupMenuItem(value: 'enseignant', child: Text('Teacher demo profile')),
        PopupMenuItem(value: 'directeur', child: Text('Director demo profile')),
        PopupMenuDivider(),
        PopupMenuItem(value: 'logout', child: Text('Sign out')),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: const Color(0xFFF7F9FD),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            UserAvatar(name: user.fullName, radius: 14),
            if (!compact) ...[
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user.fullName,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    _roleLabel(user.role),
                    style: const TextStyle(
                      fontSize: 9.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(width: 3),
            const Icon(
              Icons.keyboard_arrow_down,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'enseignant':
        return 'Teacher';
      case 'directeur':
        return 'Director';
      default:
        return 'Student';
    }
  }
}

class _BottomNav extends StatelessWidget {
  final List<_NavItem> items;
  final int index;
  final int pendingCount;
  final ValueChanged<int> onSelected;

  const _BottomNav({
    required this.items,
    required this.index,
    required this.pendingCount,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: BottomNavigationBar(
          currentIndex: index,
          onTap: onSelected,
          type: BottomNavigationBarType.fixed,
          selectedItemColor: AppColors.primary,
          unselectedItemColor: AppColors.textSecondary,
          selectedFontSize: 10,
          unselectedFontSize: 10,
          items: List.generate(items.length, (i) {
            return BottomNavigationBarItem(
              icon: i == 2
                  ? Badge.count(
                      count: pendingCount,
                      isLabelVisible: pendingCount > 0,
                      backgroundColor: AppColors.warning,
                      child: Icon(items[i].icon),
                    )
                  : Icon(items[i].icon),
              label: items[i].label,
            );
          }),
        ),
      ),
    );
  }
}
