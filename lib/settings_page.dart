import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'services/offline_mode_service.dart';
import 'services/sound_service.dart';
import 'theme.dart';
import 'widgets/sci_fi_background.dart';
import 'widgets/app_card.dart';

class SettingsPage extends StatefulWidget {
  final String role;

  const SettingsPage({super.key, this.role = 'student'});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool isSfxOn = SoundService.enabled;
  double volume = 0.5;
  bool _offlineMode = OfflineModeService.isEnabled;
  bool _busy = false;
  StreamSubscription<bool>? _offlineSub;

  @override
  void initState() {
    super.initState();
    _offlineSub = OfflineModeService.stream.listen((on) {
      if (!mounted) return;
      setState(() => _offlineMode = on);
    });
  }

  @override
  void dispose() {
    _offlineSub?.cancel();
    super.dispose();
  }

  Future<void> _setOffline(bool on) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      if (on) {
        await OfflineModeService.goOffline();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.warning,
              content: Text(
                'Offline mode on. Changes will queue and sync next time you go online.',
              ),
            ),
          );
        }
      } else {
        await OfflineModeService.goOnline();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.success,
              content: Text('Back online. Queued changes are syncing.'),
            ),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _syncNow() async {
    if (_busy) return;
    setState(() => _busy = true);
    final ok = await OfflineModeService.syncNow();
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: ok ? AppColors.success : AppColors.danger,
        content: Text(
          ok
              ? 'Synced. Local changes pushed to the server.'
              : 'Sync failed — server unreachable. Try again on a better connection.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isStudent = widget.role == 'student';

    return Scaffold(
      appBar: AppBar(title: const Text("Settings")),
      body: SciFiBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: ListView(
              children: [
                Text(
                  "Preferences",
                  style: GoogleFonts.poppins(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                AppCard(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                        child: Row(
                          children: const [
                            Icon(
                              Icons.volume_up_rounded,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 12),
                            Text(
                              "Audio level",
                              style: TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Slider(
                        value: volume,
                        min: 0,
                        max: 1,
                        onChanged: (val) => setState(() => volume = val),
                      ),
                      SwitchListTile(
                        contentPadding:
                            const EdgeInsets.symmetric(horizontal: 12),
                        title: const Text(
                          "Sound effects",
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        secondary: const Icon(
                          Icons.music_note_rounded,
                          color: AppColors.primary,
                        ),
                        value: isSfxOn,
                        onChanged: (val) {
                          setState(() {
                            isSfxOn = val;
                            SoundService.enabled = val;
                          });
                        },
                      ),
                    ],
                  ),
                ),
                if (isStudent) ...[
                  const SizedBox(height: 24),
                  Text(
                    "Connectivity",
                    style: GoogleFonts.poppins(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  AppCard(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      children: [
                        SwitchListTile(
                          contentPadding:
                              const EdgeInsets.symmetric(horizontal: 12),
                          title: const Text(
                            "Offline mode",
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            _offlineMode
                                ? 'Lessons and progress use cached data. New activity queues for later.'
                                : 'Connected. Activity saves to the cloud immediately.',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 12,
                            ),
                          ),
                          secondary: Icon(
                            _offlineMode
                                ? Icons.cloud_off_rounded
                                : Icons.cloud_done_rounded,
                            color: _offlineMode
                                ? AppColors.warning
                                : AppColors.success,
                          ),
                          value: _offlineMode,
                          onChanged: _busy ? null : _setOffline,
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  onPressed: _busy ? null : _syncNow,
                                  icon: _busy
                                      ? const SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        )
                                      : const Icon(Icons.sync_rounded),
                                  label: Text(
                                    _busy ? 'Syncing…' : 'Sync now',
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
