import 'package:flutter/material.dart';
import '../models/subject_model.dart';
import '../models/mission_model.dart';
import '../services/auth_service.dart';
import '../services/subject_service.dart';
import '../services/mission_service.dart';
import '../theme.dart';
import '../widgets/sci_fi_background.dart';
import '../widgets/confirm_snackbar.dart';

class ManageMissionsPage extends StatefulWidget {
  const ManageMissionsPage({super.key});

  @override
  State<ManageMissionsPage> createState() => _ManageMissionsPageState();
}

class _ManageMissionsPageState extends State<ManageMissionsPage> {
  List<SubjectModel> _subjects = [];
  List<MissionModel> _missions = [];
  String _selectedDate = '';

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    SubjectService.getSubjects().listen((subjects) {
      if (mounted) setState(() => _subjects = subjects);
    });
    _loadMissions();
  }

  void _loadMissions() async {
    final missions = await MissionService.getTodaysMissions();
    if (mounted) setState(() => _missions = missions);
  }

  void _showMissionDialog({MissionModel? existing}) {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final xpCtrl = TextEditingController(
      text: (existing?.xpReward ?? 20).toString(),
    );
    String type = existing?.type ?? 'quiz';
    String? subjectId =
        existing?.subjectId ??
        (_subjects.isNotEmpty ? _subjects.first.id : null);
    String date = existing?.date ?? _selectedDate;
    bool isSaving = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          scrollable: true,
          title: Text(existing != null ? "Edit Mission" : "Add Mission"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: const InputDecoration(labelText: "Title"),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: type,
                decoration: const InputDecoration(labelText: "Type"),
                items: const [
                  DropdownMenuItem(value: 'quiz', child: Text('Quiz')),
                  DropdownMenuItem(value: 'lesson', child: Text('Lesson')),
                ],
                onChanged: (val) {
                  if (val != null) setDialogState(() => type = val);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: subjectId,
                decoration: const InputDecoration(labelText: "Subject"),
                items: _subjects
                    .map(
                      (s) =>
                          DropdownMenuItem(value: s.id, child: Text(s.name)),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) setDialogState(() => subjectId = val);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: xpCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "XP Reward"),
              ),
              const SizedBox(height: 12),
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: ctx,
                    initialDate: DateTime.now(),
                    firstDate: DateTime.now(),
                    lastDate: DateTime.now().add(const Duration(days: 365)),
                  );
                  if (picked != null) {
                    setDialogState(() {
                      date =
                          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                    });
                  }
                },
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    "Date: $date",
                    style: const TextStyle(color: AppColors.primary),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      if (subjectId == null) return;
                      setDialogState(() => isSaving = true);

                      final mission = MissionModel(
                        id: existing?.id ?? '',
                        title: titleCtrl.text.trim(),
                        type: type,
                        subjectId: subjectId!,
                        date: date,
                        xpReward: int.tryParse(xpCtrl.text) ?? 20,
                        createdBy: AuthService.currentUid,
                      );

                      await guardedSave(
                        ctx,
                        () async {
                          if (existing != null) {
                            await MissionService.updateMission(
                              existing.id,
                              mission,
                            );
                          } else {
                            await MissionService.createMission(mission);
                          }
                        },
                        entity: 'Mission',
                      );

                      if (ctx.mounted) Navigator.pop(ctx);
                      _loadMissions();
                    },
              child: Text(
                isSaving
                    ? "Saving…"
                    : (existing != null ? "Update" : "Create"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Manage Missions")),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _showMissionDialog(),
        child: const Icon(Icons.add),
      ),
      body: SciFiBackground(
        child: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: _missions.length,
          itemBuilder: (context, index) {
            final m = _missions[index];
            return Container(
              margin: const EdgeInsets.symmetric(vertical: 5),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(color: AppColors.border),
                boxShadow: AppShadows.subtle,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          m.title,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          "${m.type} • ${m.date} • +${m.xpReward} XP",
                          style: const TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.edit_rounded,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    onPressed: () => _showMissionDialog(existing: m),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_rounded,
                      color: AppColors.danger,
                      size: 20,
                    ),
                    onPressed: () async {
                      await MissionService.deleteMission(m.id);
                      _loadMissions();
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
