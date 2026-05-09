import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'settings_page.dart';
import 'leaderboard_page.dart';
import 'admin_page.dart';
import 'about_page.dart';
import 'auth_gate.dart';
import 'services/auth_service.dart';
import 'theme.dart';
import 'widgets/sci_fi_background.dart';
import 'widgets/sci_fi_page_route.dart';

class MorePage extends StatelessWidget {
  final String role;

  const MorePage({super.key, required this.role});

  Widget _menuItem(
    BuildContext context,
    String title,
    IconData icon,
    Widget page, {
    Color color = AppColors.primary,
  }) {
    return GestureDetector(
      onTap: () => Navigator.push(context, SciFiPageRoute(page: page)),
      child: _row(title: title, icon: icon, color: color, trailingChevron: true),
    );
  }

  Widget _logoutItem(BuildContext context) {
    return GestureDetector(
      onTap: () => _confirmLogout(context),
      child: _row(
        title: "Log out",
        icon: Icons.logout_rounded,
        color: AppColors.danger,
        trailingChevron: false,
      ),
    );
  }

  Widget _row({
    required String title,
    required IconData icon,
    required Color color,
    required bool trailingChevron,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 5),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.lg),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.subtle,
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withValues(alpha: 0.18),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: trailingChevron ? AppColors.textPrimary : color,
                fontWeight: FontWeight.w600,
                fontSize: 15,
              ),
            ),
          ),
          if (trailingChevron)
            const Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
            ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Log out?'),
        content: const Text('You\'ll need to sign in again to keep learning.'),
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
    if (!context.mounted) return;

    await AuthService.signOut();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const AuthGate()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SciFiBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "More",
                  style: GoogleFonts.poppins(
                    color: AppColors.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  "Settings, info, and admin tools",
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 20),
                _menuItem(
                  context,
                  "Leaderboard",
                  Icons.leaderboard_rounded,
                  const LeaderboardPage(),
                ),
                _menuItem(
                  context,
                  "Settings",
                  Icons.settings_rounded,
                  SettingsPage(role: role),
                ),
                _menuItem(
                  context,
                  "About",
                  Icons.info_outline_rounded,
                  const AboutPage(),
                ),
                if (role == 'admin' || role == 'super_admin')
                  _menuItem(
                    context,
                    "Admin Panel",
                    Icons.admin_panel_settings_rounded,
                    AdminPage(role: role),
                    color: AppColors.danger,
                  ),
                const SizedBox(height: 8),
                _logoutItem(context),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
