import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'login_page.dart';
import 'theme.dart';
import 'widgets/sci_fi_background.dart';
import 'widgets/app_button.dart';

class RoleSelectPage extends StatelessWidget {
  const RoleSelectPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const BackButton(color: AppColors.primary),
      ),
      body: SciFiBackground(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      shape: BoxShape.circle,
                      boxShadow: AppShadows.card,
                    ),
                    child: Image.asset('assets/logo_black.png', width: 88),
                  ),
                  const SizedBox(height: 26),
                  Text(
                    "METACOGNI",
                    style: GoogleFonts.poppins(
                      color: AppColors.primaryDark,
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 4,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "Pick how you'll log in",
                    style: GoogleFonts.poppins(
                      color: AppColors.textSecondary,
                      letterSpacing: 1.2,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 40),
                  AppButton(
                    label: "I'M A STUDENT",
                    icon: Icons.school_rounded,
                    fullWidth: true,
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LoginPage(role: 'student'),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  AppButton(
                    label: "ADMIN LOGIN",
                    icon: Icons.admin_panel_settings_rounded,
                    style: AppButtonStyle.secondary,
                    fullWidth: true,
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const LoginPage(role: 'admin'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
