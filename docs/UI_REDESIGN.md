# METACOGNI UI/UX Redesign — Student-Friendly Gamification

## Context

Full UI/UX overhaul keeping the dark aesthetic but adding gamification, bottom navigation, dashboard home, per-subject colors, and celebration animations. Target: engaging, student-friendly, smooth on mid-range devices.

---

## Color System

### Base (unchanged)
- Background: `#050816`, `#0D1B2A`, `#1B263B`
- Surface: `#0D0D2B`
- Card: `rgba(0,0,0,0.4)`

### Subject Colors
- **Pre-Calculus (Math)**: `#4FC3F7` (Light Blue)
- **General Chemistry**: `#FFB74D` (Orange)
- **General Biology**: `#81C784` (Green)
- **Earth Science**: `#CE93D8` (Purple)
- **Default/Neutral**: `#00E5FF` (Cyan — existing)

### Gamification Colors
- **XP / Gold**: `#FFD54F` (Amber)
- **Success**: `#66BB6A` (Green)
- **Error**: `#EF5350` (Red)
- **Streak Fire**: `#FF7043` (Deep Orange)
- **Badge Glow**: `#FFD54F` (Amber)

---

## Navigation Structure

### Bottom Navigation Bar (5 tabs)
```
[ Home ] [ Subjects ] [ Progress ] [ Profile ] [ More ]
   🏠       📚          📊          👤         ⋯
```

- Animated icon transitions (scale + color on select)
- Persistent across all main pages
- "More" contains: Settings, Leaderboard, Admin Panel (if admin)

### Page Hierarchy
```
BottomNavShell
├── Home (Dashboard)
│   ├── Streak Counter
│   ├── XP Progress Bar + Level
│   ├── Quick Play Button
│   ├── Daily Missions Card
│   ├── Badge Showcase (last 3)
│   └── Recent Subject Card
├── Subjects
│   ├── SubjectDetailPage (drill-down)
│   └── QuizPage (drill-down)
├── Progress
│   ├── Level Card
│   ├── Stats Cards
│   ├── Mission List
│   └── Subject Stats
├── Profile
│   ├── Avatar + Level
│   ├── XP Bar
│   ├── All Badges
│   └── Streak History
└── More
    ├── Settings
    ├── Leaderboard
    └── Admin Panel (conditional)
```

---

## Animation Components

### Everyday (Subtle Polish)
1. **Page transitions**: Slide for bottom nav tabs, fade for drill-down pages
2. **Button press**: Scale to 0.95 + haptic on tap (existing, keep)
3. **Card entrance**: Staggered slide-up with fade for list items (100ms delay between)
4. **XP bar fill**: Animated value change with glow pulse
5. **Tab switch**: Crossfade between tab contents

### Milestone (Full Spectacle)
1. **XP Gain Popup**: Floating "+10 XP" text that rises and fades out (gold color)
2. **Confetti Burst**: Particle explosion on quiz completion, mission completion
3. **Level-Up Takeover**: Full-screen overlay — level number scales up with glow ring, "LEVEL UP!" text, auto-dismisses after 2.5s
4. **Badge Earned**: Slide-in card from bottom with badge icon, name, glow effect, stays 3s
5. **Quiz Combo**: Streak counter (x2, x3...) that grows and pulses on consecutive correct answers, resets on wrong
6. **Perfect Score**: Extra confetti + star burst + "PERFECT!" text

### Performance Budget
- Max 2 simultaneous animation controllers per page
- Confetti uses simple CustomPainter (no heavy packages)
- Particle effects use lightweight circles (existing approach)
- Level-up overlay is a one-shot animation (dispose after)

---

## Gamification Data

### Streak (derived from existing data)
- Check `users/{uid}.lastLogin` timestamps
- If consecutive days, increment streak display
- Store `currentStreak` and `bestStreak` on user document

### Badges (new)
- Stored in `users/{uid}/badges/{badgeId}`
- Fields: `id`, `name`, `icon`, `description`, `earnedAt`
- Badge definitions:

| Badge | Trigger |
|-------|---------|
| First Steps | Complete first quiz |
| Scholar | Complete 10 quizzes |
| Perfect Mind | Get a perfect score |
| Streak Starter | 3-day streak |
| On Fire | 7-day streak |
| Subject Master | Complete all quizzes for one subject |
| Bookworm | Complete all lessons for one subject |
| Explorer | Try all 4 subjects |

### Quiz Combo (local only)
- Counter increments on consecutive correct answers within a quiz
- Visual only — no XP multiplier
- Resets on wrong answer or new quiz

---

## New Files to Create

### Widgets
- `lib/widgets/bottom_nav_shell.dart` — main navigation shell
- `lib/widgets/xp_gain_animation.dart` — floating XP text
- `lib/widgets/confetti_overlay.dart` — confetti particle burst
- `lib/widgets/level_up_overlay.dart` — full-screen level-up
- `lib/widgets/badge_earned_popup.dart` — slide-in badge card
- `lib/widgets/quiz_combo_indicator.dart` — streak counter in quiz
- `lib/widgets/streak_counter.dart` — fire streak display
- `lib/widgets/badge_showcase.dart` — horizontal badge row
- `lib/widgets/quick_play_button.dart` — animated play button
- `lib/widgets/animated_list_item.dart` — staggered entrance card

### Pages
- `lib/home_page.dart` — dashboard
- `lib/more_page.dart` — settings/leaderboard/admin hub

### Services
- `lib/services/badge_service.dart` — badge check + award logic
- `lib/services/streak_service.dart` — streak calculation

### Models
- `lib/models/badge_model.dart` — badge definition + earned state

---

## Files to Modify

- `lib/theme.dart` — subject colors, gamification colors, updated palette
- `lib/auth_gate.dart` — route to BottomNavShell instead of MenuPage
- `lib/subjects_page.dart` — subject-colored cards, staggered animation
- `lib/subject_detail_page.dart` — subject color accent
- `lib/quiz_page.dart` — combo indicator, XP animation, confetti, perfect score
- `lib/lessons_page.dart` — animated cards, XP animation on completion
- `lib/progress_page.dart` — animated stats
- `lib/profile_page.dart` — badge display, streak, animated XP
- `lib/settings_page.dart` — simplified, accessed from More tab
- `lib/leaderboard_page.dart` — accessed from More tab

## Files to Delete
- `lib/menu_page.dart` — replaced by BottomNavShell + HomePage
- `lib/enter_page.dart` — simplified into auth flow
