# SHIKHAR

**Programme-aligned learning for Indian students — CBSE Classes 6–12, NDA and SAT preparation.**

SHIKHAR is a Flutter app for Android and web with Supabase-backed accounts, admin approval, class assignment, chapter management, synced progress and an OpenAI-powered study helper. Learning content and progress are cached locally so approved students can keep reading offline.

## What is included

- **Bundled curriculum:** CBSE Classes 6–10 and NDA — 30 JSON packs and 600 explained MCQs
- **Secure student flow:** sign-up → email verification → pending approval → admin approval with class assignment → class access
- **Database-enforced access:** Supabase RLS restricts students to approved, published content in their assigned class
- **Student experience**
  - Dashboard with XP, levels, milestones, daily goals and focus timer
  - Class-specific library with synced chapter notes and PDF export
  - Timed practice tests, scoring, answer review and progress history
  - Local-first cache for offline reading and queued progress sync
  - OpenAI study helper grounded in the assigned class syllabus
- **Admin tools**
  - In-app student approval, rejection and class assignment
  - Chapter CMS for classes, subjects, chapters, topics and publication state
  - JSON curriculum import with server-side validation and upserts
  - Programme/class resources and live learning reports
  - OpenAI admin copilot for drafts and planning; it never mutates content directly
- **Teacher tools:** freehand whiteboard and programme library for provisioned teacher accounts
- **Authentication:** email verification, admin approval, forgot-password recovery, local cache reset and in-app APK updates
- **Password recovery:** the deployed web URL is `https://adityapandit-bit.github.io/new.shikhar-/`; Supabase must use this as Site URL and allow `https://adityapandit-bit.github.io/new.shikhar-/**` plus `shikhar://reset-password`. Android recovery links open the installed app; browser links open the deployed web app.
- **Personal chat:** approved students can privately message the admin from Messages; admins can start a conversation from Messages or any approved student's approval card. RPC-validated conversations, participant-only reads, immutable sends and read receipts are enforced by Supabase.
- **iOS:** a macOS CI job generates the iOS host, installs branded icons, configures the `shikhar://reset-password` recovery scheme and verifies a release build without code signing. iOS updates are distributed through App Store/TestFlight rather than the Android APK updater.
- **Design:** SHIKHAR Design System 2.0, Manrope, Devanagari fallback, light/dark themes and responsive layouts

## Supabase project

The app is configured for project `kmmufcxsyxvucfnyaril`.

- Supabase URL: `https://kmmufcxsyxvucfnyaril.supabase.co`
- Client key: the public publishable key in `lib/core/config/supabase_config.dart`
- Admin account retained during the fresh-start migration: `aditya1.rtu@gmail.com`

The publishable key is safe to ship in the client. **Never put `OPENAI_API_KEY`, a service-role key, or a Supabase secret key in Flutter code, assets, logs, or the APK.**

### Server-side AI secret

The `shikhar-ai` Edge Function is deployed with JWT verification and reads `OPENAI_API_KEY` from Supabase Edge Function secrets. Add it in the Supabase dashboard under **Edge Functions → Secrets** (or with the Supabase CLI):

```bash
supabase secrets set OPENAI_API_KEY=... --project-ref kmmufcxsyxvucfnyaril
# Optional model override:
supabase secrets set OPENAI_MODEL=gpt-4o-mini --project-ref kmmufcxsyxvucfnyaril
supabase functions deploy shikhar-ai --project-ref kmmufcxsyxvucfnyaril
```

Until the key is configured, the app and database work normally and the AI helper returns a clear configuration message.

## Database migrations

Migrations live in `supabase/migrations/` and have been applied to the project:

1. `20261209_shikhar_auth_approval_cms.sql` — approval fields, guarded profile updates, admin review RPC, JSON import RPC, generic synced progress tables and restrictive RLS policies. It also removes the two legacy student auth users while retaining the admin and curriculum.
2. `20261209_shikhar_enable_rls.sql` — explicitly enables RLS on every app table.
3. `20261209_shikhar_resource_class_isolation.sql` — ties shared resources to a specific class.
4. `20261209_shikhar_require_verified_email.sql` — blocks approval until Supabase email confirmation and exposes verification status to admins.
5. `20261209_shikhar_secure_practice_tests.sql` — removes student access to answer-key columns, grades online tests in a security-definer RPC, and makes legacy attempt/AI history tables read-only for students.
6. `20261209_shikhar_allow_attempt_reset.sql` — lets students delete only their own server-graded attempt history.
7. `20261210_shikhar_personal_chat.sql` — creates private admin/student conversations, messages, participant RLS and validated chat RPCs.
7. `20261209_shikhar_harden_grants.sql` — removes anonymous table access and non-RLS privileges such as `TRUNCATE` from authenticated clients.

For a new project, apply them in order with the Supabase CLI:

```bash
supabase db push
```

The existing curriculum was retained. Classes 6–9 were added so every bundled programme can be assigned. Class 10, NDA, SAT and senior-secondary classes have explicit programme mappings.

## JSON chapter import

The admin **Content → JSON import** screen accepts one class per import. Existing classes, subjects, chapters and topics are upserted by name.

```json
{
  "class": {
    "name": "Class 6",
    "programme_id": "cbse-6",
    "is_active": true,
    "sort_order": 6
  },
  "subjects": [
    {
      "name": "Mathematics",
      "description": "Foundation mathematics",
      "is_active": true,
      "chapters": [
        {
          "title": "Numbers",
          "description": "Short chapter summary",
          "chapter_number": 1,
          "is_published": true,
          "topics": [
            {
              "title": "Place value",
              "content": "Full note content",
              "topic_order": 1,
              "is_published": true
            }
          ]
        }
      ]
    }
  ]
}
```

The server rejects non-admin imports. Draft chapters and topics remain invisible to students until published.

## Data and offline behavior

Supabase is the source of truth for identity, approval, class assignment, published curriculum, attempts, chapter completion, focus sessions, preferences, resources and AI conversations.

Online practice tests are graded by Supabase after submission; students never receive answer-key columns while taking them. They require a connection to submit. Bundled curriculum tests remain available offline and are scored on-device. Reviewed Class 10 Mathematics chapter sets are chapter-specific; unreviewed CBSE banks are labelled mixed practice rather than chapter tests.

The app keeps a local cache for resilience:

- Profile cache: `shikhar_supabase_profile_cache`
- Programme cache: `shikhar_curriculum_cache_v3_<user-id>_<class-id>` (sanitized online tests; answer keys are never cached)
- Attempts: `shikhar_attempts_<user-id>`
- Completed chapters: `shikhar_chapters_<user-id>`
- Focus sessions: `shikhar_focus_sessions_<user-id>`
- Resources: `shikhar_resources_v1`
- Whiteboards: `shikhar_whiteboards_<profile-id>`

Old local-account keys are ignored. There is no guest or demo bypass: a verified, approved account and class assignment are required before class content opens.

## Project layout

```text
lib/
  core/
    config/         public Supabase client configuration
    curriculum/     JSON models, bundled repository and remote-aware controller
    data/           local-first progress with Supabase sync
    supabase/       typed curriculum, admin and persistence repository
    updates/        automatic APK update checks and installer flow
  features/
    ai/             OpenAI chat UI
    auth/           Supabase auth, approval status and access gate
    admin/          approvals, chapter CMS, resources and reports
    students/       dashboard, library, tests, results and progress
    teacher/        whiteboard and teacher shell
    shared/         brand, settings, search and install helpers
supabase/
  migrations/       approval, RLS and class-isolation migrations
  functions/shikhar-ai/index.ts
assets/             bundled curriculum, fonts and brand masters
test/               model, persistence, curriculum and widget tests
tool/               curriculum generator and platform branding
```

## Run locally

Flutter 3.27 or newer is required.

```bash
flutter create --project-name shikhar --org com.shikhar --platforms=android,web,ios --no-pub .
flutter pub get
dart run flutter_launcher_icons
python3 tool/configure_platforms.py
flutter run
```

Optional compile-time overrides:

```bash
flutter run \
  --dart-define=SUPABASE_URL=https://your-project.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=sb_publishable_...
```

### Checks

```bash
flutter analyze
flutter test
flutter build web --release --base-href /
flutter build apk --release
```

## Curriculum packs

The bundled JSON packs remain deterministic:

```bash
python3 tool/generate_curriculum.py
flutter test test/curriculum_models_test.dart
```

Tests enforce 30 packs, 20 MCQs per pack, four options, valid answers, programme isolation and five 20-question NDA sets.

## CI, releases and PWA

`.github/workflows/flutter-ci.yml` generates and brands platform hosts, installs dependencies, runs analysis and tests, then builds web and APK artifacts. Generated host changes are reported but never auto-committed, avoiding branch races. A manual run with `publish_release=true` attaches the APK and web ZIP to a versioned GitHub release. Builds do not require the OpenAI secret; AI calls use the server-side Edge Function secret.

Android releases retain the in-app updater. On launch and resume it checks the public GitHub latest-release redirect, with the GitHub API as a fallback, then downloads and opens Android's package installer. On-device pop-up/installer behavior still requires device verification.

The web deployment workflow publishes a PWA with offline reuse and a one-tap install sheet where the browser supports `beforeinstallprompt`.

### iOS build and distribution

The `verify-ios` CI job runs on macOS and produces `SHIKHAR-ios-unsigned.zip`, an unsigned `Runner.app` used to validate compilation. It is **not installable on an iPhone**. To create a distributable build on a Mac with Xcode:

```bash
flutter create --project-name shikhar --org com.shikhar --platforms=ios --no-pub .
flutter pub get
dart run flutter_launcher_icons
python3 tool/configure_platforms.py
cd ios
pod install
cd ..
open ios/Runner.xcworkspace
```

Select the `shikhar` bundle identifier, choose a Development Team, and use a unique bundle ID if `com.shikhar` is already registered. Password recovery opens `shikhar://reset-password`, already allowed in Supabase. Device installation requires Apple signing; TestFlight and App Store releases require an Apple Developer Program membership. No Apple private keys or certificates are stored in this repository.
