# IPO — Input / Process / Output / Outcome

This document describes the Metacogni learning-game system in IPO form
for the capstone deliverable, with implementation cross-references so each
bullet can be traced to working code.

---

## Student IPO

### Input
- Student registration details (name, email, password)
- Login credentials
- Selected STEM subject
- Quiz answers
- Lesson progress
- Game participation
- Mission completion
- Profile updates

### Process
- Validates registration and login credentials
- Stores student data in the database
- Provides access to STEM subjects
- Records quiz results
- Tracks XP, badges, streaks, and missions
- Generates prescriptive learning recommendations based on performance

### Output
- Student dashboard display
- Subject access
- Completed lessons and quizzes
- Earned XP and badges
- Leaderboard ranking
- Progress monitoring reports
- Personalized learning recommendations

### Outcome
- Improved cognitive focus
- Better memory retention
- Stronger academic engagement
- Productive screen time usage
- Enhanced academic performance
- Reduced doomscrolling and digital distraction

### Implementation traceability — Student

| IPO entry | Where it lives in the app |
| --- | --- |
| Registration details | `lib/register_page.dart` → `AuthService.register` |
| Login credentials | `lib/login_page.dart` → `AuthService.signIn` |
| Selected STEM subject | `lib/subjects_page.dart` → `SubjectDetailPage` |
| Quiz answers | `lib/quiz_page.dart` (`answerLog`) |
| Lesson progress | `lib/lesson_detail_page.dart` → `ProgressService.markLessonComplete` |
| Game participation | `lib/games/memory_match_page.dart`, `word_scramble_page.dart`, `geometry_run_page.dart`, `self_check_sort_page.dart` |
| Mission completion | `MissionService.completeMission` (called from quiz/lesson flows) |
| Profile updates | `lib/profile_page.dart` → `UserService.updateXP` |
| Validates registration / login | `lib/services/auth_service.dart` (Firebase Auth) |
| Stores student data | Firestore: `users/{uid}` and subcollections |
| Provides access to STEM subjects | `lib/services/subject_service.dart` |
| Records quiz results | `lib/services/progress_service.dart` (`recordQuizAttempt`) + `quizHistory` subcollection |
| Tracks XP / badges / streaks / missions | `UserService`, `BadgeService`, `StreakService`, `MissionService` |
| Generates prescriptive recommendations | `lib/services/analytics_service.dart` → `recommend()` |
| Student dashboard display | `lib/home_page.dart` |
| Subject access | `lib/subject_detail_page.dart` (Games / Quiz / Quiz Sprint / Lessons tabs) |
| Completed lessons and quizzes | `progress` subcollection, surfaced in `lib/progress_page.dart` |
| Earned XP and badges | XP card + badge showcase on `home_page.dart` |
| Leaderboard ranking | `lib/leaderboard_page.dart` → `LeaderboardService` |
| Progress monitoring reports | `lib/progress_page.dart` (bar chart by subject) |
| Personalized learning recommendations | Recommendation panel on `progress_page.dart` |

---

## Admin IPO

### Input
- Admin login credentials
- Subject information
- Lesson content
- Quiz questions
- Missions
- Games
- User management details
- System settings like XP rewards, attempts earned per game, starting
  daily attempts, daily attempt cap, etc.

### Process
- Validates admin login
- Performs CRUD operations for subjects, lessons, questions, missions,
  games, and users
- Updates system settings
- Saves all modifications to the database
- Monitors student performance records

### Output
- Updated subjects
- Updated lessons and quizzes
- Managed missions and games
- Updated user records
- Adjusted system settings
- Organized admin dashboard
- Student performance reports

### Outcome
- Efficient academic monitoring
- Organized content management
- Improved system maintenance
- Accurate student performance tracking
- Better learning support for students
- Reliable platform management

### Implementation traceability — Admin

| IPO entry | Where it lives in the app |
| --- | --- |
| Admin login credentials | `lib/login_page.dart` → `AuthService.signIn`; role-gated by `more_page.dart` and `admin_page.dart` |
| Subject information | `lib/admin/manage_subjects_page.dart` |
| Lesson content | `lib/admin/manage_lessons_page.dart` (title, description, body, links, XP, order) |
| Quiz questions | `lib/admin/manage_questions_page.dart` (with optional explanation field) |
| Missions | `lib/admin/manage_missions_page.dart` (title, type, subject, date, XP) |
| Games | `lib/admin/manage_games_page.dart` (per-subject configs + items for item-based games; toggle-only for Geometry Run / Self-Check Sort) |
| User management details | `lib/admin/manage_users_page.dart` |
| System settings | `lib/admin/system_settings_page.dart` |
| Validates admin login | `AuthService` + role check |
| CRUD operations | `SubjectService`, `LessonService`, `QuestionService`, `MissionService`, `GameService`, `UserService` (all wrapped in `guardedSave` for offline support and save confirmations) |
| Updates system settings | `SettingsService.updateSettings` |
| Saves all modifications | Firestore SDK with `persistenceEnabled` (writes hit local cache instantly, sync when online) |
| Monitors student performance records | `lib/admin/quiz_analytics_page.dart` → `QuizHistoryService.allBySubject` (collection-group query) |
| Updated subjects | Real-time stream via `SubjectService.getSubjects()` |
| Updated lessons and quizzes | Real-time streams; lesson list sorts client-side to avoid composite-index dependency |
| Managed missions and games | Today's missions surface on `home_page.dart`; games gated per-subject on `subject_detail_page.dart` |
| Updated user records | `manage_users_page.dart` (role change, delete with confirmation, `disabled` flag) |
| Adjusted system settings | Read by `quiz_page.dart`, `lesson_detail_page.dart`, `attempts_service.dart` |
| Organized admin dashboard | `lib/admin_page.dart` — Manage Subjects / Questions / Lessons / Missions / Games / Quiz Analytics, plus Super-Admin block (Manage Users / System Settings / Seed) |
| Student performance reports | `quiz_analytics_page.dart` — per-subject attempts + aggregates (attempts, average score, average %, best score) |

---

## Notes

- **Attempts model**: the per-day quiz-attempts cap was replaced with an
  earn-from-games model. Students earn quiz attempts by completing games
  (Memory Match, Word Scramble, Geometry Run, Self-Check Sort).
  Configurable knobs: `attemptsPerGameComplete`, `startingDailyAttempts`,
  `maxAttemptsPerDay`. State per user/day lives in
  `users/{uid}/dailyState/{YYYY-MM-DD}`.
- **Offline behavior**: Firestore offline persistence is enabled. Writes
  succeed locally without internet, sync automatically when online, and
  the UI surfaces "Saved" / "Saved offline — will sync" / "Failed"
  feedback on every admin action.
- **Prescriptive recommendations** are generated client-side in
  `analytics_service.dart` using simple heuristics over recent quiz
  history (lowest-scoring subject, repeated-wrong questions, streak
  status, no-recent-quiz nudge).
