# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project

VoiceBox is a Flutter app (Dart SDK ^3.10.4): an anonymous complaint and suggestion platform for an institution. There is no custom backend in this repo. Everything goes straight to Supabase (`supabase_flutter`) from the widgets. The Supabase URL and publishable anon key are hard-coded in `lib/main.dart`. The database schema, RLS policies and any triggers (for example, the one that turns `auth.signUp` metadata into a `profiles` row) live in Supabase, not in this repo.

## Commands

```
flutter pub get
flutter run                      # pick a device; `-d chrome` for web, `-d windows` for desktop
flutter analyze                  # lints: package:flutter_lints/flutter.yaml
flutter test                     # all tests
flutter test test/widget_test.dart --plain-name "App smoke test"   # single test
flutter build apk                # release is signed with debug keys (android/app/build.gradle.kts)
```

The only test is a smoke test in `test/widget_test.dart`. It pumps `VoiceBoxApp` without calling `Supabase.initialize`, so any test that reaches `AuthGate` or a screen that calls Supabase needs Supabase initialized or mocked first.

## Architecture

The code is flat: every screen is a `StatefulWidget` in its own file in `lib/`. Each screen calls `Supabase.instance.client` directly and keeps its data in local `setState` state. There is no state-management library, no repository or service layer, no model classes (rows are `Map<String, dynamic>`), and no named routes (navigation uses `Navigator.push` and `MaterialPageRoute`).

**Startup flow:** `main()` initializes Supabase, creates a per-install `device_token` (UUID in SharedPreferences) if there isn't one, loads `AppSettings`, then runs `VoiceBoxApp`. The app opens on `SplashScreen`, which leads to `AuthGate` (defined in `main.dart`). `AuthGate` listens to `onAuthStateChange`, reads `profiles.role`, and routes:
- `main_admin` → `AdminHomeScreen` (sees all submissions, can assign them to sub-admins, has `AdminAnalyticsScreen`)
- `sub_admin` → `SubAdminHomeScreen` (sees only submissions whose `category` equals their `profiles.assigned_category`)
- `user` (the default) → `UserHomeScreen`

**Roles at registration:** `register_screen.dart` puts `role` and `assigned_category` in the signup metadata. If someone registers as an admin with category `DSW`, they become `main_admin`. Any other admin category makes them a `sub_admin` for that category. `login_screen.dart` has an admin toggle and signs out anyone whose role doesn't match it. It also signs out a sub-admin who has no assigned category.

**Anonymity model:** each submission stores the `device_token`. `MySubmissionsScreen` filters by `user_id` when someone is logged in and by `device_token` otherwise. Notifications (`notifications` table) are addressed by `device_token`, not by user, so a user only sees notifications on the device they submitted from.

**Supabase tables used:** `profiles`, `submissions`, `submission_messages` (an admin↔user thread with `sender_role`), `notifications`, `audit_logs`.

**Submission lifecycle:** `status` goes `pending` → `in_progress` → `solved`. When a submission is solved, the user can set `reopen_requested = true`, and an admin approves it, which moves it back to `in_progress`. When a user creates a submission, it is auto-assigned (`assigned_to`) to the first sub-admin whose category matches. `UserHomeScreen` also has a blocked-words filter and a 14-day duplicate-title check. "Overdue" means `created_at + 3 days` and not solved.

**Duplicated logic:** these helpers are copied into several screens rather than shared: `_dueDate`, `_statusColor`, `_statusLabel`, the search, filter and urgency sorting, and CSV export. The copies are in the admin, sub-admin, my-submissions and analytics screens. If you change one of these rules, change every copy.

**Category lists:** the list of submission categories is hard-coded in two places that must stay in sync: `user_home_screen.dart` (`categories`) and `register_screen.dart` (`_adminCategories`, which also has `DSW`).

## UI conventions

- The theme is built in `lib/app_theme.dart` (`AppTheme.light()` / `AppTheme.dark()`). Light, dark or system mode is stored in SharedPreferences by `AppSettings` (a static `ValueNotifier`), and `AppSettings.toggleThemeMode()` switches it.
- Reusable widgets are in `lib/app_widgets.dart` (`AppSurface`, `AppGradientPanel`, `AppSectionTitle`, `AppStatusChip`, `AppStatCard`, `AppSearchField`, `AppEmptyState`, `AppInfoBanner`, `AppMetricBar`, …). Use these, and take colors from `Theme.of(context).colorScheme`, instead of hard-coding colors.
