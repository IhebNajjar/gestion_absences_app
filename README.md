# EduPresence — DSI 31 Attendance Platform

A cross-platform **Flutter** web application backed by **Supabase** for the centralised,
transparent and fully auditable management of school attendance.

The platform connects the three institutional actors of the DSI 31 programme:

| Role | Workspace | Key capabilities |
| --- | --- | --- |
| **Student** | My Space | Attendance history, one-click self-declaration with a session PIN, absence notices, claim submission with evidence |
| **Teacher** | Teaching Hub | Today's schedule, pending self-declaration validation, one-click roll call, corrections, preliminary claim recommendations |
| **Director** | Supervision | Computed institutional statistics, elimination watchlist, final claim arbitration, institutional rules and the global audit trail |
| **Timetable** | Shared | Interactive week/day view and the convergence point from which every attendance action is launched |

> The entire user-facing website is in **English**. Database column names and workflow
> status values intentionally stay in French (`etudiant`, `enseignant`, `directeur`,
> `retard`, `justifie`, `en_attente`, `validee`, …) to remain compatible with the
> existing models and Supabase schema.

---

## 1. Requirements coverage

### Student tracking and self-declaration

- Personal attendance dashboard with rate, present/late/excused/unjustified counters
  and per-course breakdown.
- Full chronological attendance history with the declaration source
  (teacher roll call, self-declaration, administration).
- **Self-declaration** while the teacher has opened the session declaration window:
  the student enters the 4-digit PIN and is recorded as `present`
  (`declaration_type = auto_declare`) pending teacher validation.
- **Absence notice** before the roll call, which pre-fills the session record.
- **Claims**: choose the affected absence, pick a reason, describe it, attach an
  optional evidence file, and follow the claim through every status.

### Teacher validation and correction

- Teaching Hub with the selected day's sessions, open declaration windows and
  claim counter.
- Validation queue for self-declarations: **Validate**, mark **Late** or mark **Absent**.
- Roll call screen for the whole class with `All present`, per-student status
  selection (`Present`, `Late`, `Absent`, `Excused`) and one-click validation.
- When a roll call is validated, the linked declaration is reused (history and
  identifiers preserved), the declaration window closes and the session becomes
  `terminee`.
- Preliminary claim recommendation, forwarded to the directorate as
  `avis_enseignant`.

### Director statistics, arbitration and rules

- Computed global attendance rate, status composition, per-course performance,
  sessions this week and total tracked students.
- **Elimination watchlist** driven by institutional rules (three unjustified
  absences overall or the per-course cap).
- **Final and binding arbitration** of every disputed claim, with a decision note.
  Approving a claim converts the linked absence to `justifie`; rejecting it leaves
  the absence unjustified. Both outcomes are persisted and audited.
- Rules & audit tab: attendance target, elimination threshold, 48-hour claim
  window, evidence requirement, per-course absence caps, plus a filterable audit
  trail.

### Interactive timetable

- Week strip, date picker and session grid shared by all three roles.
- Every session card is role-aware: open/close the PIN declaration window, take
  roll call, self-declare, submit an absence notice or inspect the attendance
  sheet in read-only mode.
- Sessions are the single convergence point linking students, teachers and the
  directorate.

### Traceability and audit

Every meaningful action is written to an immutable audit trail
(`AuditProvider` + `AuditLog`):

`SELF_DECLARATION`, `ABSENCE_NOTICE`, `DECLARATION_OPENED`, `DECLARATION_CLOSED`,
`ROLL_CALL_VALIDATED`, `PRESENCE_VALIDATED`, `PRESENCE_CORRECTED`,
`CLAIM_SUBMITTED`, `TEACHER_OPINION`, `DIRECTOR_DECISION`, `SESSION_STATUS`,
`SIGN_IN`, `SIGN_OUT`, `ROLE_SWITCH`.

Each entry stores the actor, role, category, target table/id, description and
timestamp. Entries are mirrored to Supabase when a backend is configured and kept
in memory otherwise.

---

## 2. Architecture

```
lib/
├── main.dart                     # Providers, theme, English locale, AuthGate
├── data/
│   └── demo_data.dart            # Rich offline dataset (stable UUIDs, relative dates)
├── models/                       # Immutable models with fromMap / toMap / copyWith
│   ├── user_profile.dart
│   ├── matiere.dart
│   ├── seance.dart
│   ├── presence.dart
│   ├── reclamation.dart
│   └── audit_log.dart
├── services/
│   └── supabase_service.dart     # Supabase reads/writes + in-memory demo fallback
├── providers/                    # ChangeNotifier state layer
│   ├── auth_provider.dart        # Session, email sign-in, one-click demo roles
│   ├── timetable_provider.dart   # Selected date, sessions, declaration windows
│   ├── attendance_provider.dart  # Self-declaration, roll call, validation, KPIs
│   ├── claim_provider.dart       # Submission, teacher opinion, director arbitration
│   ├── supervision_provider.dart # Global/course statistics, at-risk students
│   └── audit_provider.dart       # Audit logging and category filters
├── screens/
│   ├── auth/login_screen.dart    # English login + one-click demo accounts
│   ├── home_shell.dart           # Responsive sidebar / topbar / bottom navigation
│   ├── timetable/                # Interactive week and day view
│   ├── student/                  # Dashboard, claims, claim form
│   ├── teacher/                  # Teaching Hub and roll call sheet
│   └── director/                 # Overview, arbitration, rules & audit
├── theme/app_theme.dart          # Design tokens and Material theme
└── widgets/                      # UI kit, session card, badges, avatars
```

### Data strategy

`SupabaseService` attempts the Supabase query first, then falls back to the local
demo dataset if Supabase is not initialised, unreachable or empty. Demo mutations
(submitting a claim, validating attendance, arbitrating a claim, logging an audit
event) are written back to the in-memory demo lists so the whole workflow can be
presented without any backend. `SupabaseService.resetDemoData()` restores the
pristine dataset (also used by tests).

---

## 3. Demo accounts

The login screen exposes one-click access. Email sign-in also works in demo mode.

| Role | Email | Password |
| --- | --- | --- |
| Student | `iheb.najjar@dsi31.edu` | any (demo mode) |
| Teacher | `yassine.trabelsi@dsi31.edu` | any (demo mode) |
| Director | `director@dsi31.edu` | any (demo mode) |

Additional student profiles: `sarah.khalil@dsi31.edu`, `ahmed.mansour@dsi31.edu`,
`mariem.ayadi@dsi31.edu`, `nour.benamor@dsi31.edu`, `omar.gharbi@dsi31.edu`.

The demo dataset deliberately contains:

- a full week of sessions around **today** (relative dates, so it never expires);
- pending self-declarations to validate;
- an open PIN window (`1234`) on the current Cross-Platform Development session;
- claims at **every** workflow stage (`en_attente`, `avis_enseignant`, `validee`,
  `rejetee`);
- unjustified absences and a student above the elimination threshold;
- a seeded audit trail.

---

## 4. End-to-end workflow

1. **Teacher** opens the declaration window for a session from the timetable or the
   Teaching Hub. The session card shows the active PIN.
2. **Student** enters the PIN to self-declare presence, or submits an absence notice.
   The declaration is stored as `auto_declare` and is pending validation.
3. **Teacher** validates or corrects each declaration from the Teaching Hub, or runs
   the full roll call. The session is closed and marked `terminee`.
4. **Student** contests an absence within the 48-hour window by submitting a claim
   with a reason and optional evidence.
5. **Teacher** reviews the claim and records a preliminary recommendation
   (`avis_enseignant`).
6. **Director** issues the final decision. Acceptance converts the absence to
   `justifie`; rejection keeps it unjustified. The decision note is stored.
7. Every step above is recorded in the audit trail and reflected in student,
   teacher and director statistics.

---

## 5. Supabase setup

1. Create a Supabase project.
2. Open the SQL editor and run [`supabase_schema.sql`](supabase_schema.sql). It creates
   the tables, indexes, demonstration RLS policies and a seed dataset aligned with
   `lib/data/demo_data.dart`.
3. Create a `.env` file at the project root:

```env
SUPABASE_URL=https://YOUR-PROJECT.supabase.co
SUPABASE_ANON_KEY=YOUR-ANON-KEY
```

4. Rebuild/restart the app. If the file is missing or the values are invalid, the app
   automatically runs in offline demo mode.

The schema contains: `classes`, `matieres`, `profiles`, `seances`, `presences`,
`reclamations` and `audit_logs`. The supplied RLS policies are intentionally open
for evaluation; production deployments should scope them to `auth.uid()` and the
role stored in `public.profiles`.

---

## 6. Running the project

```bash
flutter pub get
flutter run -d chrome      # web
flutter run                # mobile / desktop target
```

Useful checks:

```bash
flutter analyze
flutter test
flutter build web --release
```

### Test suite

- `test/models_test.dart` — model parsing, status helpers, pending validation,
  claim lifecycle, audit mapping.
- `test/attendance_logic_test.dart` — PIN self-declaration rules, teacher
  validation, record reuse during roll call, attendance-rate bounds.
- `test/providers_test.dart` — teacher recommendation, director approval/rejection
  (including the `justifie` conversion) and audit filtering.
- `test/widget_test.dart` — English login screen and demo-role navigation.

---

## 7. Notes and limitations

- Internal identifiers and workflow statuses remain French for schema
  compatibility; all visible strings are English.
- The demo dataset is in memory. Restarting the app restores the seeded state;
  Supabase persistence is used automatically when configured.
- Evidence uploads capture a file name/URL for the workflow; storage bucket wiring
  is left to the deployment.
- The responsive shell uses a desktop sidebar, a topbar with role switching, and a
  mobile bottom navigation bar.
