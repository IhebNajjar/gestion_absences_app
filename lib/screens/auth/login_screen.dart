import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/demo_data.dart';
import '../../models/user_profile.dart';
import '../../providers/audit_provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/app_theme.dart';
import '../../widgets/user_avatar.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _signInWithEmail() async {
    final auth = context.read<AuthProvider>();
    await auth.signInWithEmail(_emailController.text);
    if (!mounted) return;
    if (auth.isAuthenticated && auth.currentUser != null) {
      context.read<AuditProvider>().log(
            actor: auth.currentUser!,
            action: 'SIGN_IN',
            description: 'Signed in to EduPresence with ${auth.currentUser!.email}.',
            category: 'system',
            targetTable: 'profiles',
            targetId: auth.currentUser!.id,
          );
    }
  }

  void _demoSignIn(String role) {
    final auth = context.read<AuthProvider>();
    auth.signInAsRole(role);
    if (auth.currentUser != null) {
      context.read<AuditProvider>().log(
            actor: auth.currentUser!,
            action: 'SIGN_IN',
            description:
                'Signed in with the ${role == 'etudiant' ? 'student' : role == 'enseignant' ? 'teacher' : 'director'} demo account.',
            category: 'system',
            targetTable: 'profiles',
            targetId: auth.currentUser!.id,
          );
    }
  }

  Future<void> _browseDemoAccounts() async {
    final profile = await showDialog<UserProfile>(
      context: context,
      builder: (_) => const _DemoAccountPicker(),
    );
    if (profile == null || !mounted) return;

    final auth = context.read<AuthProvider>();
    auth.signInAsDemo(profile);
    context.read<AuditProvider>().log(
          actor: profile,
          action: 'SIGN_IN',
          description:
              'Signed in with the demo profile ${profile.fullName} (${_roleLabel(profile.role)}).',
          category: 'system',
          targetTable: 'profiles',
          targetId: profile.id,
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

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 1000;
          if (wide) {
            return Row(
              children: [
                const Expanded(flex: 11, child: _BrandPanel()),
                Expanded(
                  flex: 9,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 48,
                        vertical: 32,
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 470),
                        child: _SignInCard(
                          auth: auth,
                          emailController: _emailController,
                          passwordController: _passwordController,
                          onEmailSignIn: _signInWithEmail,
                          onDemoSignIn: _demoSignIn,
                          onBrowseAccounts: _browseDemoAccounts,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          return SingleChildScrollView(
            child: Column(
              children: [
                const _BrandPanel(compact: true),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 24, 18, 32),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: _SignInCard(
                      auth: auth,
                      emailController: _emailController,
                      passwordController: _passwordController,
                      onEmailSignIn: _signInWithEmail,
                      onDemoSignIn: _demoSignIn,
                      onBrowseAccounts: _browseDemoAccounts,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  final bool compact;

  const _BrandPanel({this.compact = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      constraints: BoxConstraints(minHeight: compact ? 330 : double.infinity),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary, Color(0xFF3657B7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -90,
            right: -70,
            child: _glow(300, Colors.white.withValues(alpha: 0.06)),
          ),
          Positioned(
            bottom: -120,
            left: -80,
            child: _glow(340, AppColors.accent.withValues(alpha: 0.10)),
          ),
          Padding(
            padding: EdgeInsets.all(compact ? 28 : 56),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment:
                  compact ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.18),
                        ),
                      ),
                      child: const Icon(
                        Icons.verified_user_outlined,
                        color: AppColors.accent,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'EduPresence',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                        Text(
                          'DSI 31 • Attendance Platform',
                          style: TextStyle(
                            color: Colors.white60,
                            fontSize: 10,
                            letterSpacing: 1.1,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                SizedBox(height: compact ? 26 : 48),
                Text(
                  'One platform for\nattendance, claims\nand oversight.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: compact ? 28 : 44,
                    height: 1.08,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -1,
                  ),
                ),
                SizedBox(height: compact ? 12 : 18),
                SizedBox(
                  width: compact ? double.infinity : 480,
                  child: Text(
                    'A centralised, transparent and fully auditable workflow that connects students, teachers and the directorate.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: compact ? 13 : 14,
                      height: 1.55,
                    ),
                  ),
                ),
                SizedBox(height: compact ? 22 : 36),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: const [
                    _FeaturePill(icon: Icons.how_to_reg, label: 'Self-declaration'),
                    _FeaturePill(icon: Icons.fact_check, label: 'Roll call validation'),
                    _FeaturePill(icon: Icons.gavel, label: 'Director arbitration'),
                    _FeaturePill(icon: Icons.security, label: 'Audit trail'),
                  ],
                ),
                if (!compact) ...[
                  const SizedBox(height: 48),
                  const Divider(color: Colors.white24),
                  const SizedBox(height: 20),
                  Row(
                    children: const [
                      _BrandStat(value: '3', label: 'Connected roles'),
                      SizedBox(width: 40),
                      _BrandStat(value: '100%', label: 'Traceable actions'),
                      SizedBox(width: 40),
                      _BrandStat(value: '48h', label: 'Claim window'),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _glow(double size, Color color) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _FeaturePill extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeaturePill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.accent),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _BrandStat extends StatelessWidget {
  final String value;
  final String label;

  const _BrandStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: const TextStyle(color: Colors.white54, fontSize: 10),
        ),
      ],
    );
  }
}

class _SignInCard extends StatelessWidget {
  final AuthProvider auth;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final Future<void> Function() onEmailSignIn;
  final void Function(String role) onDemoSignIn;
  final VoidCallback onBrowseAccounts;

  const _SignInCard({
    required this.auth,
    required this.emailController,
    required this.passwordController,
    required this.onEmailSignIn,
    required this.onDemoSignIn,
    required this.onBrowseAccounts,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Welcome back',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Sign in with your institutional account or use a demo profile.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Institutional email',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 7),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                hintText: 'name@dsi31.edu',
                prefixIcon: Icon(Icons.alternate_email, size: 18),
              ),
              onSubmitted: (_) => onEmailSignIn(),
            ),
            const SizedBox(height: 14),
            const Text(
              'Password',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 7),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                hintText: 'Demo mode — any password',
                prefixIcon: Icon(Icons.lock_outline, size: 18),
              ),
              onSubmitted: (_) => onEmailSignIn(),
            ),
            if (auth.error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.danger.withValues(alpha: 0.07),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline,
                        color: AppColors.danger, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        auth.error!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: auth.isLoading ? null : onEmailSignIn,
                icon: auth.isLoading
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.login, size: 18),
                label: Text(auth.isLoading ? 'Signing in...' : 'Sign in'),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: const [
                Expanded(child: Divider()),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    'DEMO ACCESS',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Expanded(child: Divider()),
              ],
            ),
            const SizedBox(height: 14),
            _DemoRoleTile(
              icon: Icons.school_outlined,
              title: 'Student',
              name: 'Iheb Najjar • DSI 31',
              email: 'iheb.najjar@dsi31.edu',
              color: AppColors.success,
              onTap: () => onDemoSignIn('etudiant'),
            ),
            const SizedBox(height: 9),
            _DemoRoleTile(
              icon: Icons.co_present_outlined,
              title: 'Teacher',
              name: 'Pr. Yassine Trabelsi',
              email: 'yassine.trabelsi@dsi31.edu',
              color: AppColors.info,
              onTap: () => onDemoSignIn('enseignant'),
            ),
            const SizedBox(height: 9),
            _DemoRoleTile(
              icon: Icons.account_balance_outlined,
              title: 'Director',
              name: 'Dr. Moncef Ben Salem',
              email: 'director@dsi31.edu',
              color: AppColors.primary,
              onTap: () => onDemoSignIn('directeur'),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: onBrowseAccounts,
                icon: const Icon(Icons.groups_2_outlined, size: 16),
                label: Text(
                  'Browse all demo accounts (${DemoData.profiles.length})',
                  style: const TextStyle(fontSize: 11.5),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: const [
                Icon(Icons.cloud_done_outlined,
                    size: 14, color: AppColors.textSecondary),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Supabase-ready with a complete offline demo dataset.',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DemoRoleTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String name;
  final String email;
  final Color color;
  final VoidCallback onTap;

  const _DemoRoleTile({
    required this.icon,
    required this.title,
    required this.name,
    required this.email,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(icon, size: 18, color: color),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                  Text(
                    '$name  •  $email',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios,
                size: 13, color: AppColors.textSecondary),
          ],
        ),
      ),
    );
  }
}

/// Full directory of the seeded demo profiles.
///
/// The three shortcut tiles above cover the main presentation flow; this
/// picker exposes every account so each student history and claim can be
/// inspected without leaving the app.
class _DemoAccountPicker extends StatelessWidget {
  const _DemoAccountPicker();

  @override
  Widget build(BuildContext context) {
    final groups = <_AccountGroup>[
      _AccountGroup(
        title: 'Directorate',
        profiles: DemoData.profiles.where((p) => p.isDirector).toList(),
      ),
      _AccountGroup(
        title: 'Teaching staff',
        profiles: DemoData.profiles.where((p) => p.isTeacher).toList(),
      ),
      _AccountGroup(
        title: 'Students — DSI 3.1',
        profiles: DemoData.students,
      ),
    ];

    return AlertDialog(
      insetPadding: const EdgeInsets.all(20),
      titlePadding: const EdgeInsets.fromLTRB(22, 20, 22, 8),
      contentPadding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      actionsPadding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
      title: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Demo accounts',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                SizedBox(height: 3),
                Text(
                  'Every profile is one click away. Any password works.',
                  style: TextStyle(
                    fontSize: 11,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '${DemoData.profiles.length} profiles',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 460,
        height: 430,
        child: ListView(
          children: [
            for (final group in groups) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 12, 8, 6),
                child: Text(
                  group.title.toUpperCase(),
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              for (final profile in group.profiles)
                ListTile(
                  dense: true,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  leading: UserAvatar(name: profile.fullName, radius: 17),
                  title: Text(
                    profile.fullName,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '${profile.email}  •  ${_roleLabel(profile.role)}',
                    style: const TextStyle(fontSize: 10),
                  ),
                  trailing: const Icon(
                    Icons.login,
                    size: 16,
                    color: AppColors.textSecondary,
                  ),
                  onTap: () => Navigator.of(context).pop(profile),
                ),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  static String _roleLabel(String role) {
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

class _AccountGroup {
  final String title;
  final List<UserProfile> profiles;

  const _AccountGroup({required this.title, required this.profiles});
}
