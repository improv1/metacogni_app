import 'package:flutter/material.dart';
import '../models/subject_model.dart';
import '../services/auth_service.dart';
import '../services/subject_service.dart';
import '../theme.dart';
import '../widgets/sci_fi_background.dart';
import '../widgets/confirm_snackbar.dart';

class ManageSubjectsPage extends StatelessWidget {
  const ManageSubjectsPage({super.key});

  void _showSubjectDialog(BuildContext context, {SubjectModel? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final descCtrl = TextEditingController(text: existing?.description ?? '');
    final orderCtrl = TextEditingController(
      text: existing?.order.toString() ?? '0',
    );
    String selectedIcon = existing?.icon ?? 'book';
    bool isSaving = false;

    final icons = [
      'calculate',
      'science',
      'biotech',
      'public',
      'school',
      'menu_book',
      'book',
    ];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          scrollable: true,
          title: Text(existing != null ? "Edit Subject" : "Add Subject"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: "Name"),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(labelText: "Description"),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: orderCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "Display Order"),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: selectedIcon,
                decoration: const InputDecoration(labelText: "Icon"),
                items: icons
                    .map((i) => DropdownMenuItem(value: i, child: Text(i)))
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setDialogState(() => selectedIcon = val);
                  }
                },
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
                      setDialogState(() => isSaving = true);
                      final subject = SubjectModel(
                        id: existing?.id ?? '',
                        name: nameCtrl.text.trim(),
                        icon: selectedIcon,
                        description: descCtrl.text.trim(),
                        order: int.tryParse(orderCtrl.text) ?? 0,
                        createdBy: AuthService.currentUid,
                      );

                      await guardedSave(
                        ctx,
                        () async {
                          if (existing != null) {
                            await SubjectService.updateSubject(
                              existing.id,
                              subject,
                            );
                          } else {
                            await SubjectService.createSubject(subject);
                          }
                        },
                        entity: 'Subject',
                      );

                      if (ctx.mounted) Navigator.pop(ctx);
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
      appBar: AppBar(title: const Text("Manage Subjects")),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        onPressed: () => _showSubjectDialog(context),
        child: const Icon(Icons.add),
      ),
      body: SciFiBackground(
        child: StreamBuilder<List<SubjectModel>>(
          stream: SubjectService.getSubjects(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final subjects = snapshot.data ?? [];

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: subjects.length,
              itemBuilder: (context, index) {
                final s = subjects[index];
                return Container(
                  margin: const EdgeInsets.symmetric(vertical: 5),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(AppRadii.lg),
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
                              s.name,
                              style: const TextStyle(
                                color: AppColors.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              s.description,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.edit_rounded,
                          color: AppColors.primary,
                        ),
                        onPressed: () =>
                            _showSubjectDialog(context, existing: s),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete_rounded,
                          color: AppColors.danger,
                        ),
                        onPressed: () async {
                          final confirm = await showDialog<bool>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text("Delete?"),
                              content: Text("Delete ${s.name}?"),
                              actions: [
                                TextButton(
                                  onPressed: () =>
                                      Navigator.pop(context, false),
                                  child: const Text("Cancel"),
                                ),
                                TextButton(
                                  style: TextButton.styleFrom(
                                    foregroundColor: AppColors.danger,
                                  ),
                                  onPressed: () =>
                                      Navigator.pop(context, true),
                                  child: const Text("Delete"),
                                ),
                              ],
                            ),
                          );
                          if (confirm == true) {
                            await SubjectService.deleteSubject(s.id);
                          }
                        },
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
