# METACOGNI UI/UX Overhaul Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Bring visual consistency across all pages of the METACOGNI learning game app, improve quiz UX with answer feedback, fix broken subject routing, and reduce code duplication — all while preserving every existing animation.

**Architecture:** Extract shared sci-fi UI primitives (background, particles, glassmorphism panels) into reusable widgets in a `lib/widgets/` directory. Apply a global `ThemeData` so unstyled pages inherit the dark/cyan aesthetic. Add Google Fonts (Orbitron) for the sci-fi feel. Style the 4 bare pages and fix the quiz flow.

**Tech Stack:** Flutter 3.41.6, Dart 3.11.4, google_fonts package, existing shared_preferences + Firebase dependencies.

---

## File Structure

### New Files
| File | Responsibility |
|------|---------------|
| `lib/widgets/sci_fi_background.dart` | Reusable gradient background + floating particles widget |
| `lib/widgets/sci_fi_page_route.dart` | Custom fade page transition |
| `lib/theme.dart` | Global ThemeData + color constants |

### Modified Files
| File | Changes |
|------|---------|
| `pubspec.yaml` | Add `google_fonts` dependency |
| `lib/main.dart` | Apply global theme, import theme.dart |
| `lib/profile_page.dart` | Full sci-fi restyle |
| `lib/progress_page.dart` | Full sci-fi restyle |
| `lib/lessons_page.dart` | Full sci-fi restyle with lesson cards |
| `lib/quiz_page.dart` | Answer feedback (green/red), progress indicator, styled completion dialog |
| `lib/subject_detail_page.dart` | Fix white container + blue buttons to match theme |
| `lib/subjects_page.dart` | Fix subject names to match quiz cases |
| `lib/menu_page.dart` | Use shared background widget, add page transitions |
| `lib/enter_page.dart` | Use shared background widget |
| `lib/splash_screen.dart` | Use shared background widget |
| `lib/login_page.dart` | Use shared background widget, add SafeArea |
| `lib/register_page.dart` | Use shared background widget, add SafeArea |
| `lib/role_select_page.dart` | Use shared background widget, add SafeArea |
| `lib/settings_page.dart` | Use shared background widget |

---

## Task 1: Add google_fonts dependency

**Files:**
- Modify: `pubspec.yaml:10-18`

- [ ] **Step 1: Add google_fonts to pubspec.yaml**

In `pubspec.yaml`, add `google_fonts` under dependencies:

```yaml
dependencies:
  flutter:
    sdk: flutter
  firebase_core: ^4.7.0
  firebase_auth: ^6.4.0
  cloud_firestore: ^6.3.0
  flutter_native_splash: ^2.4.0
  shared_preferences: ^2.2.2
  google_fonts: ^6.1.0

  cupertino_icons: ^1.0.8
```

- [ ] **Step 2: Run flutter pub get**

Run: `flutter pub get`
Expected: "Got dependencies!" with no errors.

- [ ] **Step 3: Commit**

```
git add pubspec.yaml pubspec.lock
git commit -m "deps: add google_fonts for sci-fi typography"
```

---

## Task 2: Create global theme (lib/theme.dart)

**Files:**
- Create: `lib/theme.dart`
- Modify: `lib/main.dart`

- [ ] **Step 1: Create lib/theme.dart**

```dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppColors {
  static const background1 = Color(0xFF050816);
  static const background2 = Color(0xFF0D1B2A);
  static const background3 = Color(0xFF1B263B);
  static const gradientDark1 = Color(0xFF000428);
  static const gradientDark2 = Color(0xFF004e92);
  static const surface = Color(0xFF0D0D2B);
  static const cyan = Colors.cyanAccent;
  static const cardBg = Color(0x66000000); // black 40%
}

ThemeData metacogniTheme() {
  final base = ThemeData.dark();

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.background1,
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.black,
      centerTitle: true,
      elevation: 0,
      titleTextStyle: GoogleFonts.orbitron(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: AppColors.cyan,
        letterSpacing: 2,
      ),
      iconTheme: const IconThemeData(color: AppColors.cyan),
    ),
    textTheme: GoogleFonts.rajdhaniTextTheme(base.textTheme).apply(
      bodyColor: Colors.white,
      displayColor: AppColors.cyan,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.cardBg,
        foregroundColor: AppColors.cyan,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: const BorderSide(color: AppColors.cyan),
        ),
        padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 20),
        textStyle: GoogleFonts.rajdhani(
          fontWeight: FontWeight.bold,
          letterSpacing: 2,
        ),
      ),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.cyan,
      linearTrackColor: Colors.white12,
      linearMinHeight: 6,
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: AppColors.cyan,
      thumbColor: AppColors.cyan,
      inactiveTrackColor: Colors.white12,
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) return AppColors.cyan;
        return Colors.grey;
      }),
      trackColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.selected)) {
          return AppColors.cyan.withOpacity(0.4);
        }
        return Colors.white12;
      }),
    ),
    colorScheme: const ColorScheme.dark(
      primary: AppColors.cyan,
      secondary: AppColors.cyan,
      surface: AppColors.surface,
    ),
  );
}
```

- [ ] **Step 2: Update lib/main.dart to use the theme**

Replace the full content of `lib/main.dart` with:

```dart
import 'package:flutter/material.dart';
import 'game_manager.dart';
import 'splash_screen.dart';
import 'theme.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await GameManager.load();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: metacogniTheme(),
      home: const SplashScreen(),
    );
  }
}
```

- [ ] **Step 3: Verify the app still builds**

Run: `flutter analyze`
Expected: No errors.

- [ ] **Step 4: Commit**

```
git add lib/theme.dart lib/main.dart
git commit -m "feat: add global sci-fi theme with Orbitron + Rajdhani fonts"
```

---

## Task 3: Create shared SciFiBackground widget

**Files:**
- Create: `lib/widgets/sci_fi_background.dart`

- [ ] **Step 1: Create lib/widgets/ directory and the widget file**

Create `lib/widgets/sci_fi_background.dart`:

```dart
import 'package:flutter/material.dart';

class SciFiBackground extends StatefulWidget {
  final Widget child;
  final List<Color>? gradientColors;
  final int particleCount;

  const SciFiBackground({
    super.key,
    required this.child,
    this.gradientColors,
    this.particleCount = 4,
  });

  @override
  State<SciFiBackground> createState() => _SciFiBackgroundState();
}

class _SciFiBackgroundState extends State<SciFiBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // Deterministic particle properties based on index
  static const _sizes = [6.0, 8.0, 5.0, 10.0, 7.0, 4.0];
  static const _lefts = [40.0, 150.0, 250.0, 100.0, 200.0, 300.0];
  static const _delays = [0.0, 0.2, 0.4, 0.6, 0.15, 0.5];

  Widget _particle(int index) {
    final size = _sizes[index % _sizes.length];
    final left = _lefts[index % _lefts.length];
    final delay = _delays[index % _delays.length];

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        double value = (_controller.value + delay) % 1;
        return Positioned(
          top: MediaQuery.of(context).size.height * (1 - value),
          left: left,
          child: Opacity(opacity: 0.2, child: child),
        );
      },
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const RadialGradient(
            colors: [Colors.cyanAccent, Colors.transparent],
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.cyanAccent.withValues(alpha: 0.6),
              blurRadius: 15,
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.gradientColors ??
        const [Color(0xFF000428), Color(0xFF004e92)];

    return Stack(
      children: [
        // Gradient background
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: colors,
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),
        ),

        // Particles
        for (int i = 0; i < widget.particleCount; i++) _particle(i),

        // Content
        widget.child,
      ],
    );
  }
}
```

- [ ] **Step 2: Verify it compiles**

Run: `flutter analyze`
Expected: No errors.

- [ ] **Step 3: Commit**

```
git add lib/widgets/sci_fi_background.dart
git commit -m "feat: extract reusable SciFiBackground widget with particles"
```

---

## Task 4: Create custom page transition

**Files:**
- Create: `lib/widgets/sci_fi_page_route.dart`

- [ ] **Step 1: Create the page route file**

Create `lib/widgets/sci_fi_page_route.dart`:

```dart
import 'package:flutter/material.dart';

class SciFiPageRoute<T> extends PageRouteBuilder<T> {
  final Widget page;

  SciFiPageRoute({required this.page})
      : super(
          pageBuilder: (context, animation, secondaryAnimation) => page,
          transitionDuration: const Duration(milliseconds: 400),
          reverseTransitionDuration: const Duration(milliseconds: 300),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            return FadeTransition(
              opacity: CurvedAnimation(
                parent: animation,
                curve: Curves.easeInOut,
              ),
              child: child,
            );
          },
        );
}
```

- [ ] **Step 2: Commit**

```
git add lib/widgets/sci_fi_page_route.dart
git commit -m "feat: add SciFiPageRoute with fade transition"
```

---

## Task 5: Fix subject name mismatch (critical bug)

**Files:**
- Modify: `lib/subjects_page.dart:183-186`
- Modify: `lib/quiz_page.dart:17-68`

The subjects page uses names like "Pre-Calculus", "General Chemistry 1", etc. but `quiz_page.dart` switches on "MATH", "SCIENCE", "ENGLISH", "HISTORY". The quiz will always show "No questions available."

- [ ] **Step 1: Update quiz_page.dart to match the actual subject names**

In `lib/quiz_page.dart`, replace the `getQuestions()` method (lines 17-68) with:

```dart
  List<Map<String, dynamic>> getQuestions() {
    switch (widget.subject) {
      case "Pre-Calculus":
        return [
          {
            "q": "What is the value of 5! (5 factorial)?",
            "a": ["60", "120", "24", "720"],
            "correct": 1,
          },
          {
            "q": "Simplify: (x^2 - 9) / (x - 3)",
            "a": ["x + 3", "x - 3", "x^2 - 3", "x + 9"],
            "correct": 0,
          },
        ];

      case "General Chemistry 1":
        return [
          {
            "q": "What is the chemical formula of water?",
            "a": ["CO2", "H2O", "O2", "NaCl"],
            "correct": 1,
          },
          {
            "q": "What is the atomic number of Carbon?",
            "a": ["8", "6", "12", "14"],
            "correct": 1,
          },
        ];

      case "General Biology 1":
        return [
          {
            "q": "What is the powerhouse of the cell?",
            "a": ["Nucleus", "Mitochondria", "Ribosome", "Golgi Body"],
            "correct": 1,
          },
          {
            "q": "DNA stands for?",
            "a": [
              "Deoxyribonucleic Acid",
              "Dinitrogen Acid",
              "Deoxyribose Nucleic Atom",
              "Dynamic Nuclear Acid"
            ],
            "correct": 0,
          },
        ];

      case "Earth Science":
        return [
          {
            "q": "What layer of Earth do we live on?",
            "a": ["Mantle", "Core", "Crust", "Asthenosphere"],
            "correct": 2,
          },
          {
            "q": "What causes tides?",
            "a": ["Wind", "Moon's gravity", "Earth's rotation", "Sunlight"],
            "correct": 1,
          },
        ];

      default:
        return [];
    }
  }
```

- [ ] **Step 2: Update the mission completion call to match**

In `lib/quiz_page.dart`, the `answer()` method calls `GameManager.completeMission(widget.subject)` (line 81). The missions in `game_manager.dart` use keys like "Complete Math Quiz". Update `game_manager.dart` missions map (lines 9-14) to match:

```dart
  static Map<String, bool> missions = {
    "Pre-Calculus": false,
    "General Chemistry 1": false,
    "General Biology 1": false,
    "Earth Science": false,
  };
```

- [ ] **Step 3: Verify it compiles**

Run: `flutter analyze`
Expected: No errors.

- [ ] **Step 4: Commit**

```
git add lib/quiz_page.dart lib/game_manager.dart
git commit -m "fix: align subject names between subjects page, quiz, and missions"
```

---

## Task 6: Restyle quiz_page.dart with answer feedback

**Files:**
- Modify: `lib/quiz_page.dart`

- [ ] **Step 1: Rewrite quiz_page.dart with answer feedback and styled completion dialog**

Replace the full content of `lib/quiz_page.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'game_manager.dart';
import 'widgets/sci_fi_background.dart';

class QuizPage extends StatefulWidget {
  final String subject;

  const QuizPage({super.key, required this.subject});

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  int currentIndex = 0;
  int score = 0;
  int? selectedAnswer;
  bool answered = false;

  List<Map<String, dynamic>> getQuestions() {
    switch (widget.subject) {
      case "Pre-Calculus":
        return [
          {
            "q": "What is the value of 5! (5 factorial)?",
            "a": ["60", "120", "24", "720"],
            "correct": 1,
          },
          {
            "q": "Simplify: (x^2 - 9) / (x - 3)",
            "a": ["x + 3", "x - 3", "x^2 - 3", "x + 9"],
            "correct": 0,
          },
        ];

      case "General Chemistry 1":
        return [
          {
            "q": "What is the chemical formula of water?",
            "a": ["CO2", "H2O", "O2", "NaCl"],
            "correct": 1,
          },
          {
            "q": "What is the atomic number of Carbon?",
            "a": ["8", "6", "12", "14"],
            "correct": 1,
          },
        ];

      case "General Biology 1":
        return [
          {
            "q": "What is the powerhouse of the cell?",
            "a": ["Nucleus", "Mitochondria", "Ribosome", "Golgi Body"],
            "correct": 1,
          },
          {
            "q": "DNA stands for?",
            "a": [
              "Deoxyribonucleic Acid",
              "Dinitrogen Acid",
              "Deoxyribose Nucleic Atom",
              "Dynamic Nuclear Acid"
            ],
            "correct": 0,
          },
        ];

      case "Earth Science":
        return [
          {
            "q": "What layer of Earth do we live on?",
            "a": ["Mantle", "Core", "Crust", "Asthenosphere"],
            "correct": 2,
          },
          {
            "q": "What causes tides?",
            "a": ["Wind", "Moon's gravity", "Earth's rotation", "Sunlight"],
            "correct": 1,
          },
        ];

      default:
        return [];
    }
  }

  void answer(int index) async {
    if (answered) return;

    var questions = getQuestions();
    final isCorrect = index == questions[currentIndex]["correct"];

    setState(() {
      selectedAnswer = index;
      answered = true;
    });

    HapticFeedback.lightImpact();

    if (isCorrect) {
      score++;
      await GameManager.addXP(10);
    }

    // Pause to show feedback
    await Future.delayed(const Duration(milliseconds: 800));

    if (!mounted) return;

    if (currentIndex < questions.length - 1) {
      setState(() {
        currentIndex++;
        selectedAnswer = null;
        answered = false;
      });
    } else {
      GameManager.completeMission(widget.subject);
      _showCompletionDialog(questions.length);
    }
  }

  void _showCompletionDialog(int total) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(25),
          decoration: BoxDecoration(
            color: const Color(0xCC000000),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.cyanAccent),
            boxShadow: [
              BoxShadow(
                color: Colors.cyanAccent.withValues(alpha: 0.4),
                blurRadius: 25,
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                "MISSION COMPLETE",
                style: GoogleFonts.orbitron(
                  color: Colors.cyanAccent,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 15),
              Text(
                "$score / $total",
                style: GoogleFonts.rajdhani(
                  color: Colors.white,
                  fontSize: 40,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                score == total ? "PERFECT SCORE!" : "KEEP TRAINING",
                style: TextStyle(
                  color: score == total ? Colors.greenAccent : Colors.white70,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 20),
              GestureDetector(
                onTap: () {
                  Navigator.pop(context); // dialog
                  Navigator.pop(context); // quiz page
                },
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.cyanAccent),
                    color: Colors.black54,
                  ),
                  child: const Text(
                    "EXIT",
                    style: TextStyle(
                      color: Colors.cyanAccent,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getButtonColor(int index, int correctIndex) {
    if (!answered) return const Color(0xBF000000); // black 75%
    if (index == correctIndex) return Colors.green.withValues(alpha: 0.6);
    if (index == selectedAnswer) return Colors.red.withValues(alpha: 0.6);
    return const Color(0xBF000000);
  }

  Color _getBorderColor(int index, int correctIndex) {
    if (!answered) return Colors.cyanAccent.withValues(alpha: 0.6);
    if (index == correctIndex) return Colors.greenAccent;
    if (index == selectedAnswer) return Colors.redAccent;
    return Colors.white24;
  }

  @override
  Widget build(BuildContext context) {
    var questions = getQuestions();

    if (questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text("${widget.subject} QUIZ")),
        body: const SciFiBackground(
          child: Center(
            child: Text(
              "No questions available",
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ),
      );
    }

    var q = questions[currentIndex];

    return Scaffold(
      appBar: AppBar(title: Text("${widget.subject} QUIZ")),
      body: SciFiBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Progress indicator
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(questions.length, (i) {
                    return Container(
                      width: 30,
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: i <= currentIndex
                            ? Colors.cyanAccent
                            : Colors.white24,
                      ),
                    );
                  }),
                ),

                const SizedBox(height: 10),

                Text(
                  "Question ${currentIndex + 1} of ${questions.length}",
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),

                const SizedBox(height: 30),

                // Question
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0x66000000),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                        color: Colors.cyanAccent.withValues(alpha: 0.5)),
                  ),
                  child: Text(
                    q["q"],
                    style: GoogleFonts.rajdhani(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),

                const SizedBox(height: 25),

                // Answer buttons
                ...List.generate(q["a"].length, (i) {
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    width: double.infinity,
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    child: GestureDetector(
                      onTap: () => answer(i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 14, horizontal: 20),
                        decoration: BoxDecoration(
                          color: _getButtonColor(i, q["correct"]),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _getBorderColor(i, q["correct"]),
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          q["a"][i],
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verify it compiles**

Run: `flutter analyze`
Expected: No errors.

- [ ] **Step 3: Commit**

```
git add lib/quiz_page.dart
git commit -m "feat: add quiz answer feedback with green/red highlights, progress bar, and styled completion dialog"
```

---

## Task 7: Restyle profile_page.dart

**Files:**
- Modify: `lib/profile_page.dart`

- [ ] **Step 1: Replace profile_page.dart with sci-fi styled version**

Replace the full content of `lib/profile_page.dart`:

```dart
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'game_manager.dart';
import 'widgets/sci_fi_background.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context) {
    final level = GameManager.level;
    final xp = GameManager.xp;
    final progress = GameManager.progress;

    return Scaffold(
      appBar: AppBar(title: const Text("PROFILE")),
      body: SciFiBackground(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(20),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                  child: Container(
                    padding: const EdgeInsets.all(25),
                    decoration: BoxDecoration(
                      color: const Color(0x66000000),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.cyanAccent.withValues(alpha: 0.7),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.cyanAccent.withValues(alpha: 0.3),
                          blurRadius: 25,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Avatar
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color:
                                    Colors.cyanAccent.withValues(alpha: 0.6),
                                blurRadius: 20,
                                spreadRadius: 2,
                              ),
                            ],
                          ),
                          child: const CircleAvatar(
                            radius: 50,
                            backgroundColor: Color(0xFF0D1B2A),
                            child: Icon(Icons.person,
                                size: 50, color: Colors.cyanAccent),
                          ),
                        ),

                        const SizedBox(height: 20),

                        Text(
                          "AGENT PROFILE",
                          style: GoogleFonts.orbitron(
                            color: Colors.cyanAccent,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 25),

                        // Level badge
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.cyanAccent),
                            color: Colors.black54,
                          ),
                          child: Text(
                            "LEVEL $level",
                            style: GoogleFonts.orbitron(
                              color: Colors.cyanAccent,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // XP bar
                        Column(
                          children: [
                            Row(
                              mainAxisAlignment:
                                  MainAxisAlignment.spaceBetween,
                              children: [
                                const Text("XP PROGRESS",
                                    style: TextStyle(color: Colors.white54)),
                                Text("$xp XP",
                                    style: const TextStyle(
                                        color: Colors.cyanAccent)),
                              ],
                            ),
                            const SizedBox(height: 8),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 8,
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 20),

                        // Missions completed
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(15),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            color: Colors.black38,
                            border:
                                Border.all(color: Colors.white12),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "MISSIONS COMPLETED",
                                style: TextStyle(
                                  color: Colors.white54,
                                  letterSpacing: 1.5,
                                  fontSize: 12,
                                ),
                              ),
                              const SizedBox(height: 8),
                              ...GameManager.getMissionList().map((m) {
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 2),
                                  child: Row(
                                    children: [
                                      Icon(
                                        m["completed"]
                                            ? Icons.check_circle
                                            : Icons.radio_button_unchecked,
                                        color: m["completed"]
                                            ? Colors.greenAccent
                                            : Colors.white24,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        m["title"],
                                        style: TextStyle(
                                          color: m["completed"]
                                              ? Colors.white
                                              : Colors.white38,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verify it compiles**

Run: `flutter analyze`
Expected: No errors.

- [ ] **Step 3: Commit**

```
git add lib/profile_page.dart
git commit -m "feat: restyle profile page with sci-fi glassmorphism and mission status"
```

---

## Task 8: Restyle progress_page.dart

**Files:**
- Modify: `lib/progress_page.dart`

- [ ] **Step 1: Replace progress_page.dart with sci-fi styled version**

Replace the full content of `lib/progress_page.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'game_manager.dart';
import 'widgets/sci_fi_background.dart';

class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    final level = GameManager.level;
    final xp = GameManager.xp;
    final progress = GameManager.progress;
    final missions = GameManager.getMissionList();
    final completed = missions.where((m) => m["completed"] == true).length;

    return Scaffold(
      appBar: AppBar(title: const Text("PROGRESS")),
      body: SciFiBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Level display
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0x66000000),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.cyanAccent),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.cyanAccent.withValues(alpha: 0.3),
                        blurRadius: 15,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        "LEVEL $level",
                        style: GoogleFonts.orbitron(
                          color: Colors.cyanAccent,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 15),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 10,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        "$xp XP  |  ${(progress * 100).toInt()}% to next level",
                        style: const TextStyle(color: Colors.white54),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Stats row
                Row(
                  children: [
                    _statCard("MISSIONS", "$completed / ${missions.length}"),
                    const SizedBox(width: 12),
                    _statCard("TOTAL XP", "$xp"),
                  ],
                ),

                const SizedBox(height: 20),

                // Mission list
                Expanded(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(15),
                    decoration: BoxDecoration(
                      color: const Color(0x66000000),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "DAILY MISSIONS",
                          style: GoogleFonts.orbitron(
                            color: Colors.cyanAccent,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ...missions.map((m) {
                          return Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(10),
                              color: m["completed"]
                                  ? Colors.greenAccent.withValues(alpha: 0.1)
                                  : Colors.white.withValues(alpha: 0.05),
                              border: Border.all(
                                color: m["completed"]
                                    ? Colors.greenAccent.withValues(alpha: 0.4)
                                    : Colors.white12,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  m["completed"]
                                      ? Icons.check_circle
                                      : Icons.radio_button_unchecked,
                                  color: m["completed"]
                                      ? Colors.greenAccent
                                      : Colors.white24,
                                  size: 20,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    m["title"],
                                    style: TextStyle(
                                      color: m["completed"]
                                          ? Colors.white
                                          : Colors.white54,
                                    ),
                                  ),
                                ),
                                if (m["completed"])
                                  const Text(
                                    "+20 XP",
                                    style:
                                        TextStyle(color: Colors.greenAccent),
                                  ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _statCard(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: const Color(0x66000000),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: Colors.cyanAccent.withValues(alpha: 0.5)),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: GoogleFonts.orbitron(
                color: Colors.cyanAccent,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(label,
                style: const TextStyle(color: Colors.white54, fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verify it compiles**

Run: `flutter analyze`
Expected: No errors.

- [ ] **Step 3: Commit**

```
git add lib/progress_page.dart
git commit -m "feat: restyle progress page with stats cards and mission list"
```

---

## Task 9: Restyle lessons_page.dart

**Files:**
- Modify: `lib/lessons_page.dart`

- [ ] **Step 1: Replace lessons_page.dart with sci-fi styled version**

Replace the full content of `lib/lessons_page.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'game_manager.dart';
import 'widgets/sci_fi_background.dart';

class LessonsPage extends StatefulWidget {
  const LessonsPage({super.key});

  @override
  State<LessonsPage> createState() => _LessonsPageState();
}

class _LessonsPageState extends State<LessonsPage> {
  final List<Map<String, dynamic>> lessons = [
    {
      "title": "Pre-Calculus Basics",
      "desc": "Factorials, functions, and simplification",
      "icon": Icons.calculate,
      "completed": false,
    },
    {
      "title": "Chemical Formulas",
      "desc": "Elements, compounds, and bonding",
      "icon": Icons.science,
      "completed": false,
    },
    {
      "title": "Cell Biology",
      "desc": "Organelles, DNA, and cell processes",
      "icon": Icons.biotech,
      "completed": false,
    },
    {
      "title": "Earth's Layers",
      "desc": "Crust, mantle, core, and tectonic activity",
      "icon": Icons.public,
      "completed": false,
    },
  ];

  void completeLesson(int index) async {
    if (lessons[index]["completed"]) return;

    HapticFeedback.lightImpact();
    await GameManager.addXP(20);

    setState(() {
      lessons[index]["completed"] = true;
    });

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("${lessons[index]["title"]} Completed! +20 XP"),
        backgroundColor: Colors.green[800],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("LESSONS")),
      body: SciFiBackground(
        child: SafeArea(
          child: ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: lessons.length,
            itemBuilder: (context, index) {
              final lesson = lessons[index];
              final done = lesson["completed"] as bool;

              return GestureDetector(
                onTap: () => completeLesson(index),
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 6),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: done
                        ? Colors.greenAccent.withValues(alpha: 0.1)
                        : const Color(0xBF000000),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: done
                          ? Colors.greenAccent.withValues(alpha: 0.5)
                          : Colors.cyanAccent.withValues(alpha: 0.5),
                    ),
                    boxShadow: done
                        ? []
                        : [
                            BoxShadow(
                              color:
                                  Colors.cyanAccent.withValues(alpha: 0.2),
                              blurRadius: 10,
                            ),
                          ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 45,
                        height: 45,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.black54,
                          border: Border.all(
                            color: done
                                ? Colors.greenAccent
                                : Colors.cyanAccent,
                          ),
                        ),
                        child: Icon(
                          done ? Icons.check : lesson["icon"],
                          color:
                              done ? Colors.greenAccent : Colors.cyanAccent,
                        ),
                      ),
                      const SizedBox(width: 15),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              lesson["title"],
                              style: GoogleFonts.rajdhani(
                                color: done
                                    ? Colors.greenAccent
                                    : Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              lesson["desc"],
                              style: TextStyle(
                                color: done
                                    ? Colors.white38
                                    : Colors.white54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!done)
                        const Text(
                          "+20 XP",
                          style: TextStyle(
                            color: Colors.cyanAccent,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verify it compiles**

Run: `flutter analyze`
Expected: No errors.

- [ ] **Step 3: Commit**

```
git add lib/lessons_page.dart
git commit -m "feat: restyle lessons page with lesson cards and completion states"
```

---

## Task 10: Restyle subject_detail_page.dart

**Files:**
- Modify: `lib/subject_detail_page.dart`

- [ ] **Step 1: Replace subject_detail_page.dart with styled version**

Replace the full content of `lib/subject_detail_page.dart`:

```dart
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'quiz_page.dart';
import 'widgets/sci_fi_background.dart';

class SubjectDetailPage extends StatelessWidget {
  final String subject;

  const SubjectDetailPage({super.key, required this.subject});

  String getDescription() {
    switch (subject) {
      case "Pre-Calculus":
        return "Master factorials, functions, and algebraic simplification to build your math foundation.";
      case "General Chemistry 1":
        return "Explore atomic structure, chemical formulas, and the building blocks of matter.";
      case "General Biology 1":
        return "Discover cell biology, DNA, and the processes that drive living organisms.";
      case "Earth Science":
        return "Study Earth's layers, tectonic forces, tides, and the dynamic planet we live on.";
      default:
        return "";
    }
  }

  IconData getIcon() {
    switch (subject) {
      case "Pre-Calculus":
        return Icons.calculate;
      case "General Chemistry 1":
        return Icons.science;
      case "General Biology 1":
        return Icons.biotech;
      case "Earth Science":
        return Icons.public;
      default:
        return Icons.book;
    }
  }

  Widget _actionButton(
      BuildContext context, String text, IconData icon, VoidCallback? onTap) {
    final enabled = onTap != null;

    return GestureDetector(
      onTap: () {
        if (enabled) {
          HapticFeedback.lightImpact();
          onTap();
        }
      },
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: enabled
                ? Colors.cyanAccent
                : Colors.white24,
          ),
          color: enabled ? const Color(0xBF000000) : const Color(0x40000000),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: Colors.cyanAccent.withValues(alpha: 0.3),
                    blurRadius: 12,
                  ),
                ]
              : [],
        ),
        child: Row(
          children: [
            Icon(icon,
                color: enabled ? Colors.cyanAccent : Colors.white24,
                size: 22),
            const SizedBox(width: 12),
            Text(
              text,
              style: TextStyle(
                color: enabled ? Colors.cyanAccent : Colors.white24,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            const Spacer(),
            if (!enabled)
              const Text(
                "SOON",
                style: TextStyle(color: Colors.white24, fontSize: 11),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(subject)),
      body: SciFiBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                // Subject header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0x66000000),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                        color: Colors.cyanAccent.withValues(alpha: 0.5)),
                  ),
                  child: Column(
                    children: [
                      Icon(getIcon(), color: Colors.cyanAccent, size: 40),
                      const SizedBox(height: 12),
                      Text(
                        subject.toUpperCase(),
                        style: GoogleFonts.orbitron(
                          color: Colors.cyanAccent,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        getDescription(),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                // Action buttons
                _actionButton(context, "QUIZ", Icons.quiz, () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => QuizPage(subject: subject)),
                  );
                }),
                _actionButton(
                    context, "QUIZ SPRINT", Icons.speed, null),
                _actionButton(
                    context, "GAMES", Icons.sports_esports, null),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
```

- [ ] **Step 2: Verify it compiles**

Run: `flutter analyze`
Expected: No errors.

- [ ] **Step 3: Commit**

```
git add lib/subject_detail_page.dart
git commit -m "feat: restyle subject detail page with themed description and action buttons"
```

---

## Task 11: Add SafeArea + page transitions to auth pages

**Files:**
- Modify: `lib/login_page.dart`
- Modify: `lib/register_page.dart`
- Modify: `lib/role_select_page.dart`
- Modify: `lib/menu_page.dart`

This task adds `SafeArea` wrappers to pages that are missing them and replaces key `MaterialPageRoute` calls with `SciFiPageRoute` for fade transitions.

- [ ] **Step 1: Add SafeArea to login_page.dart**

In `lib/login_page.dart`, wrap the `Center(...)` widget (line 111) inside a `SafeArea`. Change:

```dart
            Center(
              child: SingleChildScrollView(
```

to:

```dart
            SafeArea(
              child: Center(
                child: SingleChildScrollView(
```

And add the closing parenthesis for `SafeArea` after the closing of `Center` (after line 242, before the last `],`):

Close the `SafeArea` by adding `)` after the `Center` widget closes.

- [ ] **Step 2: Add SafeArea to register_page.dart**

In `lib/register_page.dart`, wrap the `Center(...)` widget (line 157) inside a `SafeArea`, same pattern as login.

- [ ] **Step 3: Add SafeArea to role_select_page.dart**

In `lib/role_select_page.dart`, wrap the `Center(...)` widget (line 115) inside a `SafeArea`.

- [ ] **Step 4: Add SciFiPageRoute to menu_page.dart navigation**

In `lib/menu_page.dart`, add this import at the top:

```dart
import 'widgets/sci_fi_page_route.dart';
```

Then replace each `MaterialPageRoute` in the menu buttons (lines 233-271) with `SciFiPageRoute`. For example, change:

```dart
MaterialPageRoute(builder: (_) => SubjectsPage()),
```

to:

```dart
SciFiPageRoute(page: SubjectsPage()),
```

Do this for all 5 navigation calls in the menu (SubjectsPage, LessonsPage, ProgressPage, ProfilePage, SettingsPage).

- [ ] **Step 5: Verify it compiles**

Run: `flutter analyze`
Expected: No errors.

- [ ] **Step 6: Commit**

```
git add lib/login_page.dart lib/register_page.dart lib/role_select_page.dart lib/menu_page.dart
git commit -m "feat: add SafeArea to auth pages and fade transitions to menu navigation"
```

---

## Task Summary

| # | Task | Type |
|---|------|------|
| 1 | Add google_fonts dependency | Dependency |
| 2 | Create global theme | Foundation |
| 3 | Create shared SciFiBackground widget | Foundation |
| 4 | Create custom page transition | Foundation |
| 5 | Fix subject name mismatch | Bug fix |
| 6 | Restyle quiz with answer feedback | Feature + Styling |
| 7 | Restyle profile page | Styling |
| 8 | Restyle progress page | Styling |
| 9 | Restyle lessons page | Styling |
| 10 | Restyle subject detail page | Styling |
| 11 | Add SafeArea + page transitions | Polish |

**Total tasks: 11** | Execute in order (1-4 are foundations, 5-10 are independent, 11 is final polish).
