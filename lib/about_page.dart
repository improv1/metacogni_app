import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'theme.dart';
import 'widgets/sci_fi_background.dart';
import 'widgets/app_card.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  static const _bsitMembers = [
    'ALOEYSEUS MARCUS M. DIRECTO',
    'JOHN PAUL L. BALMOJA',
    'JHEIAN L. CACHUELA',
    'JUDYLYN B. SERRA',
    'JOY D. LAYAN',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("About")),
      body: SciFiBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
            child: Column(
              children: [
                _Seal(),
                const SizedBox(height: 18),
                Text(
                  "METACOGNI",
                  style: GoogleFonts.poppins(
                    color: AppColors.primaryDark,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 3,
                  ),
                ),
                const SizedBox(height: 24),
                AppCard(
                  padding: const EdgeInsets.all(20),
                  child: const Text(
                    "This system is a living proof of the dedication and "
                    "perseverance to make a change for a better future in "
                    "academics by utilizing technology, with the efforts of:",
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      height: 1.5,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  "PSU Asingan BSIT",
                  style: GoogleFonts.poppins(
                    color: AppColors.primaryDark,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                ..._bsitMembers.map(
                  (name) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      name,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        color: AppColors.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 36),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    _CreditBlock(name: 'JB Doria', role: 'CAPSTONE 1'),
                    _CreditBlock(
                      name: 'Wilmar Jennie Motea',
                      role: 'CAPSTONE ADVISER',
                    ),
                  ],
                ),
                const SizedBox(height: 28),
                const Text(
                  "Pangasinan State University — Asingan",
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Seal extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.surface,
        boxShadow: AppShadows.card,
      ),
      padding: const EdgeInsets.all(8),
      child: ClipOval(
        child: Image.asset(
          'assets/psu-logo.png',
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => const Center(
            child: Icon(Icons.school, color: AppColors.primary, size: 48),
          ),
        ),
      ),
    );
  }
}

class _CreditBlock extends StatelessWidget {
  final String name;
  final String role;
  const _CreditBlock({required this.name, required this.role});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          name,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            color: AppColors.textPrimary,
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          role,
          textAlign: TextAlign.center,
          style: GoogleFonts.poppins(
            color: AppColors.primary,
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }
}
