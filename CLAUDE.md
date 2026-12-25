# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Codingo is a gamified AI programming tutor: a Flutter app (Android only, Dart package name `pfe_test`) with a Firebase backend in `functions/` that calls Gemini. The README is in French; code, comments and UI text are in English.

## Commands

```bash
# App. .env holds the AdMob ids (see .env.example); without it, test ads are used.
flutter run --dart-define-from-file=.env
flutter build appbundle --dart-define-from-file=.env

flutter analyze
flutter test
flutter test test/features/profile/rank_test.dart            # one file
flutter test test/features/idle_test.dart --name "comes to rest"   # one test

# Backend (Node 24, ES modules)
npm --prefix functions install
npm --prefix functions test       # tests without emulators; the suites below need them
firebase emulators:exec --only firestore,storage --project demo-rules "npm --prefix functions run test:rules"
firebase emulators:exec --only auth,firestore,storage --project demo-account "npm --prefix functions run test:account"
firebase emulators:exec --only firestore --project demo-party "npm --prefix functions run test:party"
firebase emulators:exec --only firestore --project demo-classes "npm --prefix functions run test:classes"
firebase emulators:exec --only firestore,storage --project demo-courses "npm --prefix functions run test:courses"
firebase emulators:exec --only firestore --project demo-answers "npm --prefix functions run test:answers"
node functions/scripts/centre.js   # approves training centres; prints its usage

firebase functions:secrets:set GEMINI_API_KEY
firebase deploy
```

`flutter analyze` already reports about 60 `info` deprecations (mostly `package:flutter/material.dart` → `material_ui`), so look for anything beyond those.

End-to-end tests (`integration_test/firebase_flow_test.dart`) run on an Android emulator against the Firebase emulators; the commands are at the top of the file. `functions/test/fake_gemini.js` stands in for Gemini on port 9090; `npm run emulators` in Codingo-Web starts it and points the functions at it. Debug builds use the emulators when given `--dart-define=FIREBASE_EMULATOR_HOST=10.0.2.2`. They then use the project `demo-codingo`, which shares its data with `npm run emulators`, `seed` and `dev:local` of Codingo-Web: the easiest way to try both clients together. Without the define, a debug build is on **production**.

Building needs `android/app/google-services.json` (git-ignored). Release signing reads `android/key.properties`.

## App architecture

`lib/features/<feature>/{domain,data,presentation}` with shared code in `lib/core`. Calls go screen → provider → use case → repository interface (domain) → repository implementation → data source (data) → `FirestoreDatabase` / `CloudFunctionsClient`.

- Domain and presentation never import Firebase or the data layer. Backend errors become the sealed `Failure` types (`core/error`) through `guardFirebase`.
- Everything is registered by hand with get_it in `lib/injection_container.dart`: a new data source, repository, use case or provider must be added there. `ProgressProvider` and `PartyProvider` take each use case as a constructor argument, so `test/helpers/ui_harness.dart` and `providerFor` in `test/features/party/party_provider_test.dart` need the same change.
- State is `ChangeNotifier` + `provider`. `AuthProvider` drives the session. `ProgressProvider` listens to it, loads everything through `LoadUserSession` on sign-in and clears on sign-out. It holds one mutable `UserProgress` that use cases update in place as they write to the backend.
- `LoadUserSession` also decides onboarding: no profile or no goals means `isFirstLogin`. When no learning path exists it requests one in the background.
- There is no router; screens use `Navigator` directly, starting from the splash screen. A join link (`codingo://join/CODE`) or a tapped notification is kept in memory by `ClassesProvider` until `DashboardScreen` shows, so it survives signing in and the onboarding.

### Classes

- `ClassesProvider` watches the student's classes, sessions and missions live. The server grades class missions; `MissionScoring` is not used, and there are no ads.
- When the rules refuse one listener (a student leaves or is removed), the others on the connection can go silent, at least on the emulators. `leave` therefore stops listening first, and any error starts all listeners again.
- An answer is stored on the phone (`SendClassAnswer`) before it is sent, and removed only when the server has graded or finally refused it. It is resent with the same `attemptId`, so it counts once. There is at most one waiting answer per mission, and it survives a restart and signing out.
- `ClassMissionScreen` shows an outcome whenever it arrives, also after an automatic resend.
- `MissionChallenge`, `showMissionResult` and `TutorChat` are shared with the player's own missions.

### Data access and caching

- Use `FirestoreDatabase`, not Firestore directly. Firestore's own persistence is turned off on purpose: `CacheManager` is the only offline cache.
- Reads are cached only when given a `CachePolicy`; live data such as parties is read without one. Writes made through `FirestoreDatabase` patch the cached copies. When a Cloud Function changes rows, call `invalidateCache(table)`.
- Writes run in transactions so that they fail when offline instead of waiting forever.
- Filter with `RowQuery`, whose `signature` is the cache key: a new field must be added to the signature too.
- `CacheManager.fresh` forces network reads (pull-to-refresh). The cache is cleared on sign-out and account deletion.

## Backend

`functions/index.js` exports all functions; the logic is in `functions/src`. The client is trusted with its own profile, XP and mission results, but parties are server-authoritative.

- AI functions use the `aiCall` wrapper (requires sign-in, counts the daily limit) and `generateJson` with a JSON schema. Wrap user text in `data()`, which marks it as untrusted in prompts. `runOnce` is a Firestore lock against duplicate generation.
- Daily missions are made by a scheduled function at 00:00 UTC for users active in the last 7 days, and on demand for others.
- Learning paths are generated as an outline first, then missions per concept, because Gemini rejects the nested schema.
- Parties: Cloud Functions create, join, leave, start and score them, and clients watch the documents live. Correct answers stay in `party_games`, which clients cannot read. A `party_member` document has the player's uid as its id, so a player is in at most one party.
- `user_profiles` is readable by every signed-in user (the rank counts profiles with more XP), so never put private data in it.

### Training centres

Teachers work on the website (`src/teach` in Codingo-Web). Students join and play in this app (`lib/features/classes`, see below); the consent text is in `docs/class_consent.md` and `class_consent.dart`. Everything is server-authoritative: clients never write a `centre*` or `class*` row.

- Roles are `centre_members/{centreId}_{uid}` rows, checked on every call by `requireClassTeacher` and its variants in `centres.js`: the class's teacher AND a current member of an approved centre. `firestore.rules` has the same check.
- A mission exists three times: `class_missions` for teachers, `class_mission_keys` with the answer (server only), and `class_assignments/{missionId}_{uid}`, each student's copy with their progress. Nothing of the key may get into a copy. Once `started` is true, content and key never change.
- Students call `previewClass`, `joinClass` and `leaveClass`, then `startClassMission`, `answerClassMission` (missionId, attemptId made by the app and kept for a resend, answer as text or a list, activeSeconds), `takeClassHint` (missionId, number), `askClassTutor` and `giveUpClassMission`. They read their own `class_assignments`, `class_attempts` and `class_conversations` by `classId` and `uid`. Skip copies that are `withdrawn`.
- Refusals have a `details.reason`, such as `alreadySolved`, `missionWithdrawn` or `aiLimit`. When the AI fails nothing is recorded, so the app sends the same attempt again.
- A whole class acts in the same second: a function of a student must only lock rows of that student, and must not run a query inside its transaction.
- Totals (`class_stats/{sessionId}`) are always worked out again from the students' rows, never added to.
- Class missions give XP (at most 300 a day) but change neither Elo nor badges. AI calls use `countClassAi`, not `countAiCall`. All limits are in `class_limits.js` and can be set as environment variables.
- Notifications (`class_notifications.js`) go to the tokens that `registerDevice` stored: on publication, and once within 24 hours before the due date (`remindStudents`, hourly). With the emulators they are only logged.
- A new table with a `classId` belongs in `CLASS_ROWS` (`classes.js`), and in `account.js` if it has a `uid`.

Things that must change together:

- Collection and function names, and the region (`europe-west3`): `lib/core/constants/backend_constants.dart` ↔ `functions/index.js` and `functions/src`.
- Mission types and their fields: `functions/src/missions.js` ↔ `lib/features/missions` (grading is local in `MissionScoring` unless `Mission.needsAiReview`).
- A new collection or client write: `firestore.rules` (and `firestore.indexes.json` for new compound queries). If it holds user data, also `functions/src/account.js`, which deletes accounts.
- Rank names in `lib/features/profile/domain/entities/rank.dart` ↔ `src/domain/progress.ts` in the separate Codingo-Web repo.

## UI conventions

- Colors, radii and themes come from `AppTheme`; screens must work in light and dark. Shared widgets are in `core/presentation/widgets`.
- Draw progress with `Bits` (amber squares), not `LinearProgressIndicator`. `AppTheme.bitColor` is only for progress.
- No endless animations on idle screens: `test/features/idle_test.dart` fails if a dashboard tab keeps scheduling frames.
- Assets in `assets/icon/` are listed one by one in `pubspec.yaml`; a new file there must be added.

## Tests

Tests use hand-written fakes from `test/helpers` (no mocking library) and `fake_cloud_firestore`. For widget tests, call `registerLocalUseCases()` in `setUpAll`, build providers with `testProgressProvider`, and advance time with `settle(tester)`.
