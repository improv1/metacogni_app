# METACOGNI Backend Design — Firebase

## Overview

Firebase backend for the METACOGNI learning game app. Replaces all hardcoded content and local storage with Firestore, while keeping Firebase Auth. Enables admin content management, cross-device progress sync, leaderboards, and dynamic quizzes/lessons.

## User Roles

| Role | Permissions |
|------|-------------|
| **Super Admin** | Manage users (promote/demote/ban), manage all content (subjects, questions, lessons, missions), configure system settings, view analytics/leaderboards |
| **Admin** | Manage content only (subjects, questions, lessons, missions) — cannot touch user management or system settings |
| **Student** | Take quizzes, view lessons, track progress, see leaderboards |

## Scale

Under 100 students. Single class or school deployment.

---

## Firestore Data Model

### Top-Level Collections (Global Content)

```
subjects/{subjectId}
  - name: string              // "Pre-Calculus"
  - icon: string              // Maps to Flutter Icons (e.g. "calculate")
  - description: string       // Subject description
  - order: number             // Display order in UI
  - createdBy: string (uid)
  - createdAt: timestamp

questions/{questionId}
  - subjectId: string         // Reference to subject
  - question: string          // "What is 5! ?"
  - answers: array<string>    // ["60", "120", "24", "720"]
  - correctIndex: number      // 1
  - createdBy: string (uid)
  - createdAt: timestamp

lessons/{lessonId}
  - subjectId: string         // Reference to subject
  - title: string             // "Pre-Calculus Basics"
  - description: string       // Short description
  - body: string              // Full lesson text content
  - imageUrls: array<string>  // Firebase Storage URLs
  - links: array<string>      // External resource links
  - xpReward: number          // 20
  - order: number             // Display order
  - createdBy: string (uid)
  - createdAt: timestamp

missions/{missionId}
  - title: string             // "Complete Pre-Calculus Quiz"
  - type: string              // "quiz" | "lesson"
  - subjectId: string         // Reference to subject
  - date: string              // "2026-04-16" (active day)
  - xpReward: number          // 20
  - createdBy: string (uid)

settings/global
  - quizQuestionCount: number  // 10
  - xpPerCorrectAnswer: number // 10
  - xpPerMissionComplete: number // 20

leaderboards/global
  - rankings: array<{uid, displayName, xp, level}>

leaderboards/per_subject_{subjectId}
  - rankings: array<{uid, displayName, xp}>
```

### User Collections + Subcollections

```
users/{uid}
  - email: string
  - displayName: string
  - role: string              // "student" | "admin" | "super_admin"
  - xp: number
  - level: number
  - createdAt: timestamp
  - lastLogin: timestamp

users/{uid}/progress/{subjectId}
  - xp: number                // XP earned in this subject
  - quizzesTaken: number
  - bestScore: number          // Out of quizQuestionCount
  - lessonsCompleted: array<string>  // Lesson IDs

users/{uid}/quizHistory/{quizAttemptId}
  - subjectId: string
  - score: number
  - totalQuestions: number
  - answers: array<{questionId, selectedIndex, correct: bool}>
  - xpEarned: number
  - completedAt: timestamp

users/{uid}/missionProgress/{missionId}
  - completed: bool
  - completedAt: timestamp
  - xpEarned: number
```

---

## Firebase Storage Structure

```
lessons/{lessonId}/{filename}.png
lessons/{lessonId}/{filename}.jpg
```

### Storage Security Rules

```
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    match /lessons/{lessonId}/{fileName} {
      allow read: if request.auth != null;
      allow write: if request.auth != null
        && firestore.get(/databases/(default)/documents/users/$(request.auth.uid)).data.role in ["admin", "super_admin"];
    }
  }
}
```

---

## Firestore Security Rules

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    function isAuth() {
      return request.auth != null;
    }
    function userRole() {
      return get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role;
    }
    function isAdmin() {
      return userRole() in ["admin", "super_admin"];
    }
    function isSuperAdmin() {
      return userRole() == "super_admin";
    }
    function isOwner(uid) {
      return request.auth.uid == uid;
    }

    match /subjects/{subjectId} {
      allow read: if isAuth();
      allow create, update, delete: if isAdmin();
    }

    match /questions/{questionId} {
      allow read: if isAuth();
      allow create, update, delete: if isAdmin();
    }

    match /lessons/{lessonId} {
      allow read: if isAuth();
      allow create, update, delete: if isAdmin();
    }

    match /missions/{missionId} {
      allow read: if isAuth();
      allow create, update, delete: if isAdmin();
    }

    match /settings/{doc} {
      allow read: if isAuth();
      allow write: if isSuperAdmin();
    }

    match /leaderboards/{doc} {
      allow read: if isAuth();
      allow write: if isAuth();
    }

    match /users/{uid} {
      allow read: if isAuth();
      allow create: if isOwner(uid);
      allow update: if isOwner(uid) || isSuperAdmin();

      match /{subcollection}/{docId} {
        allow read, write: if isOwner(uid);
      }
    }
  }
}
```

---

## App-to-Backend Integration Map

```
Page                → Firestore Read              → Firestore Write
─────────────────────────────────────────────────────────────────────
SplashScreen        → settings/global             → users/{uid}.lastLogin
LoginPage           → (Firebase Auth)             → (Firebase Auth)
RegisterPage        → (Firebase Auth)             → users/{uid} (create)
MenuPage            → users/{uid}                 → (none)
SubjectsPage        → subjects/, missions/        → (none)
SubjectDetailPage   → subjects/{id}               → (none)
QuizPage            → questions/?subjectId=X      → users/{uid}/quizHistory/
                      settings/global               users/{uid}/progress/
                                                    users/{uid} (xp update)
                                                    leaderboards/
LessonsPage         → lessons/?subjectId=X        → users/{uid}/progress/
                                                    users/{uid} (xp update)
ProfilePage         → users/{uid}                 → (none)
                      users/{uid}/progress/
ProgressPage        → users/{uid}                 → (none)
                      users/{uid}/missionProgress/
LeaderboardPage     → leaderboards/global         → (none)
                      leaderboards/per_subject_X

ADMIN PAGES:
ManageUsersPage     → users/                      → users/{uid}.role
ManageSubjectsPage  → subjects/                   → subjects/{id}
ManageQuestionsPage → questions/                  → questions/{id}
ManageLessonsPage   → lessons/                    → lessons/{id}
ManageMissionsPage  → missions/                   → missions/{id}
SystemSettingsPage  → settings/global             → settings/global
```

### New Pages Required

1. **LeaderboardPage** — Global + per-subject rankings
2. **ManageUsersPage** — Super admin user management
3. **ManageSubjectsPage** — Admin CRUD for subjects
4. **ManageQuestionsPage** — Admin CRUD for quiz questions
5. **ManageLessonsPage** — Admin CRUD for lessons (with image upload)
6. **ManageMissionsPage** — Admin CRUD for daily missions
7. **SystemSettingsPage** — Super admin global settings

---

## Leaderboard Update Strategy

On every XP change (real-time, no Cloud Functions):

1. Update `users/{uid}.xp`
2. Update `users/{uid}/progress/{subjectId}.xp`
3. Read `leaderboards/global` → update user's entry → write back (Firestore transaction)
4. Read `leaderboards/per_subject_{id}` → update entry → write back (Firestore transaction)

Viable at under 100 users. If scale grows beyond 1,000, migrate to scheduled Cloud Function rebuild.

---

## Offline Caching Strategy

Firestore SDK built-in offline persistence (enabled by default on mobile):

- **Cached automatically**: Subjects, questions, lessons, user progress (any read document)
- **Write queue**: Progress writes queue locally, sync when back online
- **Works offline**: Browse lessons, take quizzes from cached questions
- **Stale offline**: Leaderboards show last cached data
- **Online only**: Admin content creation (image uploads need network)
- **UI indicator**: Show "Offline Mode" banner when connectivity is lost

---

## Decision Log

| # | Decision | Alternatives | Rationale |
|---|----------|-------------|-----------|
| 1 | Firebase-only backend | Laravel + Docker | Already integrated, simpler for small scale |
| 2 | Three user tiers | Single admin, two-tier | Separates content mgmt from user mgmt |
| 3 | Global + per-subject leaderboards | Global only | Both competitive overview and subject ranking |
| 4 | Admin-configurable daily missions | Fixed, auto-generated | Admin control over daily engagement |
| 5 | Random subset quiz pulls | All questions, progressive difficulty | Fresh quizzes without difficulty complexity |
| 6 | Quiz count globally configurable | Fixed, per-subject | Simple single setting |
| 7 | Lessons: text + images + links | Add video | Good richness without storage cost |
| 8 | Hybrid Firestore structure | Flat only, nested only | Global queries easy, user data scoped |
| 9 | No approval flow | Draft/approve | Small team, trust admins |
| 10 | Built-in Firestore offline cache | Custom caching | Zero extra code, SDK handles it |
| 11 | Real-time leaderboard via transactions | Scheduled Cloud Function | Under 100 users, no conflicts, no CF needed |
