import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'admin/manage_subjects_page.dart';
import 'admin/manage_questions_page.dart';
import 'admin/manage_lessons_page.dart';
import 'admin/manage_missions_page.dart';
import 'admin/manage_games_page.dart';
import 'admin/manage_users_page.dart';
import 'admin/quiz_analytics_page.dart';
import 'admin/system_settings_page.dart';
import 'services/auth_service.dart';
import 'services/seed_service.dart';
import 'auth_gate.dart';
import 'settings_page.dart';
import 'about_page.dart';
import 'theme.dart';
import 'widgets/sci_fi_background.dart';
import 'widgets/sci_fi_page_route.dart';

class AdminPage extends StatefulWidget {
  final String role;

  const AdminPage({super.key, this.role = 'admin'});

  @override
  State<AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<AdminPage> {
  bool _seeding = false;
  bool _seedingDemo = false;
  bool _resetting = false;
  bool _promoting = false;

  bool get isSuperAdmin => widget.role == 'super_admin';

  Future<void> _resetDatabase() async {
    final confirmCtrl = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text(
          'Reset Database',
          style: TextStyle(color: AppColors.danger),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This will permanently delete:\n\n'
              '• All subjects, lessons, quiz questions\n'
              '• All games, missions, leaderboards\n'
              '• All system settings\n'
              '• Every user account doc except YOURS\n'
              '• Your XP, streak, badges, and quiz history\n\n'
              'Firebase Auth accounts (login emails) are NOT deleted — '
              'remove those from the Firebase Console if needed.\n\n'
              'Type RESET below to confirm.',
              style: TextStyle(color: AppColors.textSecondary, height: 1.4),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: confirmCtrl,
              autofocus: true,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                labelText: 'Type RESET',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () {
              if (confirmCtrl.text.trim().toUpperCase() == 'RESET') {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('RESET'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    if (!mounted) return;

    setState(() => _resetting = true);
    try {
      await SeedService.resetDatabase(preserveUid: AuthService.currentUid);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.success,
          content: const Text(
            'Database reset complete. Only your admin account remains.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text('Reset failed: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _resetting = false);
    }
  }

  Future<void> _promoteEmail() async {
    final emailCtrl = TextEditingController();
    String role = 'admin';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Promote user'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'The user must already have registered an account in the '
                'app. Enter their email below.',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: emailCtrl,
                autofocus: true,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              const SizedBox(height: 14),
              const Text(
                'New role',
                style: TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                children: [
                  for (final r in ['admin', 'super_admin'])
                    ChoiceChip(
                      label: Text(r.toUpperCase()),
                      selected: role == r,
                      onSelected: (_) => setDialogState(() => role = r),
                    ),
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Promote'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true) return;
    if (!mounted) return;

    setState(() => _promoting = true);
    try {
      final ok = await SeedService.promoteByEmail(emailCtrl.text, role: role);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: ok ? AppColors.success : AppColors.warning,
          content: Text(
            ok
                ? '${emailCtrl.text.trim()} is now ${role.toUpperCase()}'
                : 'No user found for that email — they need to register first',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.danger,
          content: Text('Failed: $e'),
        ),
      );
    } finally {
      if (mounted) setState(() => _promoting = false);
    }
  }

  Widget _dangerCard({
    required String label,
    required IconData icon,
    required Color color,
    required bool busy,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: busy ? null : onTap,
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(color: color.withValues(alpha: 0.6), width: 1.4),
          color: AppColors.surface,
          boxShadow: AppShadows.subtle,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: color.withValues(alpha: 0.15),
              ),
              child: Icon(busy ? Icons.hourglass_top : icon, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                busy ? '$label…' : label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need to sign in again to manage the app.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Log out'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    if (!mounted) return;

    await AuthService.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const AuthGate()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Panel"),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_rounded),
            onPressed: () => Navigator.push(
              context,
              SciFiPageRoute(page: SettingsPage(role: widget.role)),
            ),
          ),
          IconButton(
            tooltip: 'About',
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: () => Navigator.push(
              context,
              SciFiPageRoute(page: const AboutPage()),
            ),
          ),
          IconButton(
            tooltip: 'Log out',
            icon: const Icon(Icons.logout_rounded, color: AppColors.danger),
            onPressed: _confirmLogout,
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SciFiBackground(
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.symmetric(vertical: 20),
            children: [
              Center(
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.surface,
                        boxShadow: AppShadows.card,
                      ),
                      child: const Icon(
                        Icons.admin_panel_settings,
                        size: 44,
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      "Control Panel",
                      style: GoogleFonts.poppins(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.role.toUpperCase(),
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        letterSpacing: 1.6,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              _ManageTile(
                title: "Manage Subjects",
                icon: Icons.category_rounded,
                page: const ManageSubjectsPage(),
              ),
              _ManageTile(
                title: "Manage Questions",
                icon: Icons.quiz_rounded,
                page: const ManageQuestionsPage(),
              ),
              _ManageTile(
                title: "Manage Lessons",
                icon: Icons.menu_book_rounded,
                page: const ManageLessonsPage(),
              ),
              _ManageTile(
                title: "Manage Missions",
                icon: Icons.flag_rounded,
                page: const ManageMissionsPage(),
              ),
              _ManageTile(
                title: "Manage Games",
                icon: Icons.sports_esports_rounded,
                page: const ManageGamesPage(),
              ),
              _ManageTile(
                title: "Quiz Analytics",
                icon: Icons.bar_chart_rounded,
                page: const QuizAnalyticsPage(),
              ),

              if (isSuperAdmin) ...[
                const SizedBox(height: 20),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    "Super admin",
                    style: GoogleFonts.poppins(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _ManageTile(
                  title: "Manage Users",
                  icon: Icons.people_rounded,
                  page: const ManageUsersPage(),
                ),
                _ManageTile(
                  title: "System Settings",
                  icon: Icons.settings_rounded,
                  page: const SystemSettingsPage(),
                ),
                const SizedBox(height: 12),
                _dangerCard(
                  label: 'Seed initial data',
                  icon: Icons.storage,
                  color: AppColors.warning,
                  busy: _seeding,
                  onTap: () async {
                    setState(() => _seeding = true);
                    try {
                      await SeedService.seedInitialData();
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Data seeded successfully!'),
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Seed error: $e')),
                        );
                      }
                    }
                    if (mounted) setState(() => _seeding = false);
                  },
                ),
                _dangerCard(
                  label: 'Seed lessons + games (2 per subject)',
                  icon: Icons.auto_stories_rounded,
                  color: AppColors.success,
                  busy: _seedingDemo,
                  onTap: () async {
                    setState(() => _seedingDemo = true);
                    try {
                      final touched = await SeedService.seedDemoContent(
                        createdBy: AuthService.currentUid,
                      );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppColors.success,
                            content: Text(
                              'Seeded demo content for $touched subject(s).',
                            ),
                          ),
                        );
                      }
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            backgroundColor: AppColors.danger,
                            content: Text('Demo seed error: $e'),
                          ),
                        );
                      }
                    }
                    if (mounted) setState(() => _seedingDemo = false);
                  },
                ),
                _dangerCard(
                  label: 'Promote email to admin',
                  icon: Icons.upgrade_rounded,
                  color: AppColors.primary,
                  busy: _promoting,
                  onTap: _promoteEmail,
                ),
                _dangerCard(
                  label: 'Reset database',
                  icon: Icons.delete_forever_rounded,
                  color: AppColors.danger,
                  busy: _resetting,
                  onTap: _resetDatabase,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ManageTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget page;

  const _ManageTile({
    required this.title,
    required this.icon,
    required this.page,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () =>
          Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 20),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppRadii.lg),
          border: Border.all(color: AppColors.border),
          color: AppColors.surface,
          boxShadow: AppShadows.subtle,
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary.withValues(alpha: 0.15),
              ),
              child: Icon(icon, color: AppColors.primary, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }
}
