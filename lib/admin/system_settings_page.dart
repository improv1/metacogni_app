import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/app_settings_model.dart';
import '../services/settings_service.dart';
import '../theme.dart';
import '../widgets/sci_fi_background.dart';
import '../widgets/confirm_snackbar.dart';
import '../widgets/app_button.dart';

class SystemSettingsPage extends StatefulWidget {
  const SystemSettingsPage({super.key});

  @override
  State<SystemSettingsPage> createState() => _SystemSettingsPageState();
}

class _SystemSettingsPageState extends State<SystemSettingsPage> {
  final _quizCountCtrl = TextEditingController();
  final _xpPerAnswerCtrl = TextEditingController();
  final _xpPerMissionCtrl = TextEditingController();
  final _attemptsPerGameCtrl = TextEditingController();
  final _startingAttemptsCtrl = TextEditingController();
  final _maxAttemptsCtrl = TextEditingController();
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _quizCountCtrl.dispose();
    _xpPerAnswerCtrl.dispose();
    _xpPerMissionCtrl.dispose();
    _attemptsPerGameCtrl.dispose();
    _startingAttemptsCtrl.dispose();
    _maxAttemptsCtrl.dispose();
    super.dispose();
  }

  void _loadSettings() async {
    final settings = await SettingsService.getSettings();
    if (mounted) {
      setState(() {
        _quizCountCtrl.text = settings.quizQuestionCount.toString();
        _xpPerAnswerCtrl.text = settings.xpPerCorrectAnswer.toString();
        _xpPerMissionCtrl.text = settings.xpPerMissionComplete.toString();
        _attemptsPerGameCtrl.text = settings.attemptsPerGameComplete.toString();
        _startingAttemptsCtrl.text = settings.startingDailyAttempts.toString();
        _maxAttemptsCtrl.text = settings.maxAttemptsPerDay.toString();
        _isLoading = false;
      });
    }
  }

  void _save() async {
    setState(() => _isSaving = true);

    final settings = AppSettingsModel(
      quizQuestionCount: int.tryParse(_quizCountCtrl.text) ?? 10,
      xpPerCorrectAnswer: int.tryParse(_xpPerAnswerCtrl.text) ?? 10,
      xpPerMissionComplete: int.tryParse(_xpPerMissionCtrl.text) ?? 20,
      attemptsPerGameComplete: int.tryParse(_attemptsPerGameCtrl.text) ?? 1,
      startingDailyAttempts: int.tryParse(_startingAttemptsCtrl.text) ?? 0,
      maxAttemptsPerDay: int.tryParse(_maxAttemptsCtrl.text) ?? 0,
    );

    await guardedSave(
      context,
      () => SettingsService.updateSettings(settings),
      entity: 'Settings',
    );

    if (!mounted) return;
    setState(() => _isSaving = false);
  }

  Widget _sectionHeader(String label) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 4, bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadii.sm),
        border: const Border(
          left: BorderSide(color: AppColors.primary, width: 3),
        ),
      ),
      child: Text(
        label,
        style: GoogleFonts.poppins(
          color: AppColors.primaryDark,
          fontSize: 13,
          letterSpacing: 1.4,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _settingField(
    String label,
    String description,
    TextEditingController controller,
  ) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadii.md),
        border: Border.all(color: AppColors.border),
        boxShadow: AppShadows.subtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            description,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: controller,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w600,
            ),
            keyboardType: TextInputType.number,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("System Settings")),
      body: SciFiBackground(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Text(
                        "Global Configuration",
                        style: GoogleFonts.poppins(
                          color: AppColors.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 16),
                      _settingField(
                        "Quiz Question Count",
                        "Number of random questions per quiz attempt",
                        _quizCountCtrl,
                      ),
                      _settingField(
                        "XP Per Correct Answer",
                        "XP awarded for each correct quiz answer",
                        _xpPerAnswerCtrl,
                      ),
                      _settingField(
                        "XP Per Mission Complete",
                        "XP awarded when a daily mission is completed",
                        _xpPerMissionCtrl,
                      ),
                      const SizedBox(height: 16),
                      _sectionHeader('QUIZ ATTEMPTS CONFIGURATION'),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.08),
                          border: Border.all(
                            color: AppColors.warning.withValues(alpha: 0.4),
                          ),
                          borderRadius: BorderRadius.circular(AppRadii.md),
                        ),
                        child: Row(
                          children: const [
                            Icon(
                              Icons.info_outline,
                              color: AppColors.warning,
                              size: 18,
                            ),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Students earn quiz attempts by playing '
                                'games. The three settings below control how '
                                'attempts are granted, seeded, and capped.',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontSize: 12,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      _settingField(
                        "Attempts Per Game Completed",
                        "How many quiz attempts a student earns when they "
                            "finish one game",
                        _attemptsPerGameCtrl,
                      ),
                      _settingField(
                        "Starting Daily Attempts",
                        "Free attempts each student gets at the start of "
                            "the day. 0 means they must play a game first.",
                        _startingAttemptsCtrl,
                      ),
                      _settingField(
                        "Max Attempts Per Day",
                        "Cap on total attempts (earned + starting) a student "
                            "can have in one day. 0 = no cap.",
                        _maxAttemptsCtrl,
                      ),
                      const SizedBox(height: 20),
                      AppButton(
                        label: "SAVE SETTINGS",
                        icon: Icons.save_rounded,
                        fullWidth: true,
                        loading: _isSaving,
                        onPressed: _save,
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}
