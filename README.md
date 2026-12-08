<div align="center">

# 🗣️ VoiceBox

### Anonymous Complaint & Suggestion Platform

*Speak up safely. Get heard. Track every issue until it's resolved.*

[![Flutter](https://img.shields.io/badge/Flutter-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart_3.10-0175C2?style=for-the-badge&logo=dart&logoColor=white)](https://dart.dev)
[![Supabase](https://img.shields.io/badge/Supabase-3ECF8E?style=for-the-badge&logo=supabase&logoColor=white)](https://supabase.com)
[![Material 3](https://img.shields.io/badge/Material_3-757575?style=for-the-badge&logo=materialdesign&logoColor=white)](https://m3.material.io)

![Platforms](https://img.shields.io/badge/platforms-Android%20%7C%20iOS%20%7C%20Web%20%7C%20Windows%20%7C%20macOS%20%7C%20Linux-informational?style=flat-square)

</div>

---

## 📖 About

**VoiceBox** is a cross-platform Flutter app that lets students and staff send **complaints, suggestions and feedback** to their institution without revealing who they are. Each submission goes straight to the administrator responsible for its category. It then moves through a clear workflow (**Pending → In Progress → Solved**), and the person who sent it can follow every step, chat with the admin team and rate the result.

> 🔒 **Anonymous by design.** Every install gets a random device token (UUID). Submissions and notifications are tied to that token, so no account or personal details are needed to raise an issue.

---

## ✨ Features

### 👤 For users
| | |
|---|---|
| 📝 **Submit issues** | Choose a type (Complaint, Suggestion or Feedback) and a category (Infrastructure, Academic, Hostel, Canteen, Management or Other), and optionally attach a link |
| 🕶️ **Anonymous tracking** | Follow your submissions with your device token alone, no login required |
| 🧭 **Auto-routing** | Each submission is assigned automatically to the sub-admin for its category |
| 🛡️ **Content safeguards** | A blocked-words filter, and a warning before you submit a title you already used in the last 14 days |
| 🔍 **My Submissions** | Search, filter by status, sort by urgency, see due dates, and export to CSV |
| 💬 **Submission chat** | Message the admin team about a specific issue |
| 🔔 **In-app notifications** | Hear about status changes, solved updates and admin replies |
| ⭐ **Satisfaction feedback** | Mark a solved issue as *satisfied*, or *not satisfied* with a comment to request a reopen |
| 🌗 **Light / dark mode** | Your theme choice is remembered between sessions |

### 🛠️ For admins
| | |
|---|---|
| 🏛️ **Main admin (DSW)** | Sees every submission across all categories and assigns them to sub-admins |
| 🗂️ **Sub-admins** | Each sees only the submissions in their own category |
| ⚙️ **Workflow controls** | Update status and priority (low, medium or high), add internal notes, and reassign issues |
| ⏰ **SLA tracking** | Submissions not solved within **3 days** are flagged as overdue |
| 🔁 **Reopen handling** | Review and approve reopen requests from users |
| 📊 **Analytics dashboard** | Totals, solved, overdue, reopened and unsatisfied counts, plus breakdowns by status, category, type and priority, with a copyable summary |
| 🧾 **Audit log** | Every admin action is recorded in `audit_logs` |
| 📤 **CSV export** | Copy the current queue as CSV |

---

## 🔄 How it works

```mermaid
flowchart LR
    U([👤 User]) -->|submits| P[🟡 Pending]
    P -->|auto-routed by category| SA{{🗂️ Sub-admin}}
    SA -->|starts work| IP[🔵 In Progress]
    IP -->|resolves| S[🟢 Solved]
    S -->|"⭐ satisfied"| Done([✅ Closed])
    S -->|"👎 not satisfied → reopen request"| R{{🏛️ Admin review}}
    R -->|approves| IP
```

### Roles

```mermaid
flowchart TD
    Splash[Splash screen] --> Gate{Auth gate}
    Gate -->|no session| Login[Login / Register]
    Gate -->|role = user| UH[🏠 User home]
    Gate -->|role = sub_admin| SAH[🗂️ Sub-admin home<br/>one category]
    Gate -->|role = main_admin| AH[🏛️ Admin home<br/>all categories + analytics]
```

| Role | How it's assigned | Access |
|---|---|---|
| `user` | Default on registration | Submit and track their own submissions |
| `sub_admin` | Register as an admin with a category (Academic, Hostel, …) | Submissions in that category only |
| `main_admin` | Register as an admin with the **DSW** category | All submissions, assignment and analytics |

---

## 🧱 Tech stack

| Layer | Technology |
|---|---|
| UI | Flutter (Material 3) with a custom light/dark theme |
| Language | Dart 3.10 |
| Backend | [Supabase](https://supabase.com): Auth and Postgres |
| Local storage | `shared_preferences` (device token, theme) |
| IDs | `uuid` |

### Database tables

| Table | Purpose |
|---|---|
| `profiles` | User role (`user` / `sub_admin` / `main_admin`) and `assigned_category` |
| `submissions` | Issues: type, category, status, priority, assignment, due date, satisfaction |
| `submission_messages` | Chat thread between the user and the admins for each submission |
| `notifications` | Per-device notifications, keyed by `device_token` |
| `audit_logs` | Record of admin and user actions |

---

## 📁 Project structure

```
lib/
├── main.dart                          # App entry, Supabase init, AuthGate (role routing)
├── splash_screen.dart                 # Landing screen
├── login_screen.dart                  # User / admin login
├── register_screen.dart               # Sign-up with optional admin category
├── user_home_screen.dart              # New submission form
├── my_submissions_screen.dart         # User's submission list
├── user_submission_detail_screen.dart # Status, chat, satisfaction feedback
├── notifications_screen.dart          # Device notifications
├── admin_home_screen.dart             # Main admin queue
├── sub_admin_home_screen.dart         # Category queue for sub-admins
├── admin_submission_detail_screen.dart# Workflow controls, chat, reopen approval
├── admin_analytics_screen.dart        # Analytics dashboard
├── app_theme.dart                     # Light & dark Material 3 themes
├── app_settings.dart                  # Persisted theme mode
└── app_widgets.dart                   # Shared UI components
```

---

## 🚀 Getting started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart ≥ 3.10.4)
- Chrome (for web) or an Android/iOS emulator or device

### Run locally

```bash
# 1. Clone the repo
git clone https://github.com/ririnn-n/voicebox.git
cd voicebox

# 2. Install dependencies
flutter pub get

# 3. Run (web on a fixed port)
flutter run -d chrome --web-port 8080
```

Then open **http://localhost:8080**. While it's running, press `r` to hot reload and `q` to quit.

### Other commands

```bash
flutter devices          # list available targets
flutter run -d windows   # run as a Windows desktop app
flutter analyze          # static analysis / lints
flutter test             # run tests
flutter build apk        # build an Android APK
flutter build web        # build for web hosting
```

### Using your own Supabase project

The Supabase URL and publishable key are set in `lib/main.dart`:

```dart
await Supabase.initialize(
  url: 'https://<your-project>.supabase.co',
  anonKey: '<your-publishable-key>',
);
```

To point the app at your own Supabase project, create the tables listed above and enable **Row Level Security** with policies that fit your institution's needs.

---

## 🎨 Theming

All colors come from the theme's `ColorScheme`, so light and dark mode stay consistent:

```dart
final cs = Theme.of(context).colorScheme;
cs.primary / cs.onPrimary                 // brand color: buttons, app bar
cs.secondary / cs.onSecondary             // accent
cs.primaryContainer / cs.secondaryContainer
cs.surface / cs.onSurface                 // cards, sheets
cs.error / cs.onError
```

Shared components such as `AppSurface`, `AppStatCard`, `AppStatusChip`, `AppSearchField` and `AppEmptyState` live in `lib/app_widgets.dart`.

---

<div align="center">

Made with 💙 using Flutter & Supabase

</div>
