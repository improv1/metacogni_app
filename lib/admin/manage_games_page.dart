import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/subject_model.dart';
import '../models/game_models.dart';
import '../services/auth_service.dart';
import '../services/subject_service.dart';
import '../services/game_service.dart';
import '../theme.dart';
import '../widgets/sci_fi_background.dart';
import '../widgets/confirm_snackbar.dart';

class ManageGamesPage extends StatefulWidget {
  const ManageGamesPage({super.key});

  @override
  State<ManageGamesPage> createState() => _ManageGamesPageState();
}

class _ManageGamesPageState extends State<ManageGamesPage> {
  List<SubjectModel> _subjects = [];
  String? _selectedSubjectId;
  String _selectedGameType = GameType.memoryMatch;
  GameConfig _config = const GameConfig();
  List<GameItem> _items = [];
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    SubjectService.getSubjects().listen((subjects) {
      if (!mounted) return;
      setState(() => _subjects = subjects);
      if (subjects.isNotEmpty && _selectedSubjectId == null) {
        _selectSubject(subjects.first.id);
      }
    });
  }

  Future<void> _selectSubject(String id) async {
    setState(() {
      _selectedSubjectId = id;
      _loading = true;
    });
    await _reload();
  }

  Future<void> _selectGameType(String type) async {
    setState(() {
      _selectedGameType = type;
      _loading = true;
    });
    await _reload();
  }

  Future<void> _reload() async {
    if (_selectedSubjectId == null) return;
    final configs = await GameService.getSubjectConfigs(_selectedSubjectId!);
    final items = await GameService.getItems(
      _selectedSubjectId!,
      _selectedGameType,
    );
    if (!mounted) return;
    setState(() {
      _config = configs[_selectedGameType] ?? const GameConfig();
      _items = items;
      _loading = false;
    });
  }

  Future<void> _saveConfig(GameConfig next) async {
    setState(() => _config = next);
    await GameService.updateConfig(
      _selectedSubjectId!,
      _selectedGameType,
      next,
    );
  }

  void _showItemDialog({GameItem? existing}) {
    final isMemory = _selectedGameType == GameType.memoryMatch;
    final primaryCtrl = TextEditingController(text: existing?.primary ?? '');
    final secondaryCtrl = TextEditingController(
      text: existing?.secondary ?? '',
    );
    final primaryLabel = isMemory ? 'Term' : 'Word (answer)';
    final secondaryLabel = isMemory ? 'Definition' : 'Hint';
    final primaryHint = isMemory ? 'e.g. Photosynthesis' : 'e.g. MITOSIS';
    final secondaryHint = isMemory
        ? 'e.g. Process plants use to make food from sunlight'
        : 'e.g. Cell division producing two identical cells';
    final primaryHelp = isMemory
        ? 'Short (1–3 words). Shown on one card.'
        : 'Single word, 4–10 letters. Spaces removed, auto-uppercased.';
    final secondaryHelp = isMemory
        ? 'Concise (under ~80 chars). Shown on matching card.'
        : 'Clue shown to the player. Don\'t include the answer.';

    bool isSaving = false;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          scrollable: true,
          title: Text(existing != null ? 'Edit Item' : 'Add Item'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: primaryCtrl,
                decoration: InputDecoration(
                  labelText: primaryLabel,
                  hintText: primaryHint,
                  helperText: primaryHelp,
                  helperMaxLines: 2,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: secondaryCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: secondaryLabel,
                  hintText: secondaryHint,
                  helperText: secondaryHelp,
                  helperMaxLines: 2,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: isSaving ? null : () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: isSaving
                  ? null
                  : () async {
                      final primary = primaryCtrl.text.trim();
                      final secondary = secondaryCtrl.text.trim();
                      if (primary.isEmpty || secondary.isEmpty) return;
                      setDialogState(() => isSaving = true);

                      final item = GameItem(
                        id: existing?.id ?? '',
                        subjectId: _selectedSubjectId!,
                        gameType: _selectedGameType,
                        primary: primary,
                        secondary: secondary,
                        createdBy: AuthService.currentUid,
                      );
                      await guardedSave(
                        ctx,
                        () async {
                          if (existing != null) {
                            await GameService.updateItem(existing.id, item);
                          } else {
                            await GameService.createItem(item);
                          }
                        },
                        entity: 'Item',
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      _reload();
                    },
              child: Text(
                isSaving
                    ? 'Saving…'
                    : (existing != null ? 'Update' : 'Create'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTutorial() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.help_outline, color: AppColors.primary, size: 20),
            const SizedBox(width: 8),
            Text(
              'How to configure games',
              style: GoogleFonts.poppins(
                color: AppColors.textPrimary,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: const [
              _TutorialStep(
                number: '1',
                title: 'Pick a subject',
                body: 'Use the dropdown at the top to choose which subject '
                    'you\'re setting up games for.',
              ),
              _TutorialStep(
                number: '2',
                title: 'Pick a game type',
                body: 'Tap a game tab. Each game stores its own items and '
                    'settings per subject.',
              ),
              _TutorialStep(
                number: '3',
                title: 'Turn it on',
                body: 'Flip the "Enabled" switch so students see the game on '
                    'the subject page.',
              ),
              _TutorialStep(
                number: '4',
                title: 'Set Rounds & Time',
                body: 'Rounds = how many items per play. Time = total '
                    'seconds before the round ends.',
              ),
              _TutorialStep(
                number: '5',
                title: 'Add content (tap +)',
                body: '',
              ),
              SizedBox(height: 4),
              _TutorialCallout(
                heading: 'MEMORY MATCH',
                lines: [
                  'Term → short name (e.g. "Photosynthesis")',
                  'Definition → brief meaning (keep under ~80 chars)',
                  'Add at least as many pairs as your Rounds setting',
                ],
              ),
              SizedBox(height: 8),
              _TutorialCallout(
                heading: 'WORD SCRAMBLE',
                lines: [
                  'Word → the answer (single word, 4–10 letters works best)',
                  'Hint → clue for the player, without giving it away',
                  'Spaces are removed and letters are auto-uppercased',
                ],
              ),
              SizedBox(height: 12),
              _TutorialStep(
                number: '6',
                title: 'Test it',
                body: 'Open the subject page as a student — the enabled '
                    'games appear as buttons. Each play pulls a random '
                    'subset of your items.',
              ),
              SizedBox(height: 8),
              Text(
                'TIP: Avoid one-character entries like "1" or "14" — they '
                'make games trivial and cards hard to read.',
                style: TextStyle(
                  color: AppColors.warning,
                  fontSize: 12,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Manage Games'),
        actions: [
          IconButton(
            icon: const Icon(Icons.help_outline),
            tooltip: 'How to configure games',
            onPressed: _showTutorial,
          ),
        ],
      ),
      floatingActionButton:
          (_selectedSubjectId != null &&
              GameType.itemBased.contains(_selectedGameType))
          ? FloatingActionButton(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              onPressed: () => _showItemDialog(),
              child: const Icon(Icons.add),
            )
          : null,
      body: SciFiBackground(
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadii.md),
                border: Border.all(color: AppColors.border),
              ),
              child: DropdownButton<String>(
                value: _selectedSubjectId,
                isExpanded: true,
                underline: const SizedBox(),
                hint: const Text(
                  'Select Subject',
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                items: _subjects
                    .map(
                      (s) => DropdownMenuItem(
                        value: s.id,
                        child: Text(s.name),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) _selectSubject(val);
                },
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Row(
                children: [
                  for (final type in GameType.all)
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _selectGameType(type),
                        child: Container(
                          margin: const EdgeInsets.symmetric(horizontal: 4),
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            color: _selectedGameType == type
                                ? AppColors.primary.withValues(alpha: 0.15)
                                : AppColors.surface,
                            border: Border.all(
                              color: _selectedGameType == type
                                  ? AppColors.primary
                                  : AppColors.border,
                            ),
                            borderRadius: BorderRadius.circular(AppRadii.sm),
                          ),
                          child: Center(
                            child: Text(
                              GameType.label(type),
                              style: TextStyle(
                                color: _selectedGameType == type
                                    ? AppColors.primary
                                    : AppColors.textSecondary,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                                fontSize: 11,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.07),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                  borderRadius: BorderRadius.circular(AppRadii.md),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.lightbulb_outline,
                      color: AppColors.primary,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _hintForType(_selectedGameType),
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 8),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Text(
                    'Enabled',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Switch(
                    value: _config.enabled,
                    onChanged: (val) =>
                        _saveConfig(_config.copyWith(enabled: val)),
                  ),
                ],
              ),
            ),
            _sliderRow(
              'Rounds',
              _config.rounds.toDouble(),
              min: 3,
              max: 12,
              divisions: 9,
              onChanged: (val) => setState(
                () => _config = _config.copyWith(rounds: val.toInt()),
              ),
              onChangeEnd: (val) =>
                  _saveConfig(_config.copyWith(rounds: val.toInt())),
            ),
            _sliderRow(
              'Time (s)',
              _config.timeLimit.toDouble(),
              min: 15,
              max: 180,
              divisions: 11,
              onChanged: (val) => setState(
                () => _config = _config.copyWith(timeLimit: val.toInt()),
              ),
              onChangeEnd: (val) =>
                  _saveConfig(_config.copyWith(timeLimit: val.toInt())),
            ),

            const Divider(color: AppColors.divider),

            Expanded(
              child: !GameType.itemBased.contains(_selectedGameType)
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _selectedGameType == GameType.geometryRun
                                  ? Icons.directions_run
                                  : Icons.psychology,
                              color: AppColors.textMuted,
                              size: 56,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _selectedGameType == GameType.geometryRun
                                  ? 'Geometry Run is a reflex-only minigame.\n'
                                        'No content needed — just flip the '
                                        '"Enabled" switch above.'
                                  : 'Self-Check Sort uses your existing '
                                        'question bank. Add questions in '
                                        '"Manage Questions" — no separate '
                                        'content needed here.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _items.isEmpty
                  ? const Center(
                      child: Text(
                        'No items yet. Tap + to add.',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _items.length,
                      itemBuilder: (context, index) {
                        final item = _items[index];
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
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.primary,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      item.secondary,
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
                                onPressed: () =>
                                    _showItemDialog(existing: item),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_rounded,
                                  color: AppColors.danger,
                                  size: 20,
                                ),
                                onPressed: () async {
                                  await GameService.deleteItem(item.id);
                                  _reload();
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  String _hintForType(String type) {
    switch (type) {
      case GameType.memoryMatch:
        return 'Add pairs of Term + Definition. Players flip cards to '
            'match them. Tap the ? icon above for full guide.';
      case GameType.wordScramble:
        return 'Add a Word (answer) + Hint. Players unscramble the '
            'letters using the hint. Tap the ? icon above for full guide.';
      case GameType.geometryRun:
        return 'Reflex jumping minigame — no content needed. Just flip '
            '"Enabled" to make it appear under the Games tab.';
      case GameType.selfCheckSort:
        return 'Metacognitive game. Reuses questions from your question '
            'bank. Players answer, then rate confidence — calibration '
            'matters more than correctness.';
      default:
        return '';
    }
  }

  Widget _sliderRow(
    String label,
    double value, {
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
    required ValueChanged<double> onChangeEnd,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            child: Text(
              label,
              style: const TextStyle(color: AppColors.textPrimary),
            ),
          ),
          Expanded(
            child: Slider(
              min: min,
              max: max,
              divisions: divisions,
              value: value.clamp(min, max),
              label: '${value.toInt()}',
              onChanged: onChanged,
              onChangeEnd: onChangeEnd,
            ),
          ),
          SizedBox(
            width: 40,
            child: Text(
              '${value.toInt()}',
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TutorialStep extends StatelessWidget {
  final String number;
  final String title;
  final String body;
  const _TutorialStep({
    required this.number,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.primary.withValues(alpha: 0.18),
            ),
            child: Text(
              number,
              style: const TextStyle(
                color: AppColors.primary,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                if (body.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    body,
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                      height: 1.3,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TutorialCallout extends StatelessWidget {
  final String heading;
  final List<String> lines;
  const _TutorialCallout({required this.heading, required this.lines});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 32),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.07),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
        borderRadius: BorderRadius.circular(AppRadii.sm),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            heading,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '• ',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      line,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
