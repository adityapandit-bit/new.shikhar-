# SHIKHAR

**Programme-aligned learning for Indian students — CBSE Classes 6–10 and NDA.**

SHIKHAR is a local-first Flutter app for Android and web. Notes, practice tests, progress, teacher whiteboards, and admin resources work without a backend or network connection. There is **no AI** and **no Supabase** integration.

## What is included

- **6 programmes:** CBSE Class 6, 7, 8, 9, 10 and NDA
- **30 offline JSON content packs**
- **600 MCQs** with answer explanations
- **NDA:** Mathematics, General Aptitude and 3 full mock sets — each set has 20 MCQs
- **Student experience**
  - Programme-specific dashboard and subject library
  - Chapter notes with completion tracking
  - PDF export for notes and progress reports
  - Timed chapter tests and full NDA sets
  - Question palette, automatic submission, scoring and answer review
  - Accuracy, streaks, study activity and attempt history
- **Teacher tools**
  - Freehand whiteboard with colors, stroke width, eraser, undo and saved boards
  - Read-only programme library
- **Admin tools**
  - Add/delete programme resources (links, PDFs, videos)
  - Local learning reports across profiles saved on the device
- **Local accounts**
  - Student, teacher and admin profile types
  - Salted password hashes; no credentials leave the device
  - Demo mode for trying the app immediately
- **Design**
  - Minimal Emerald design system
  - Light, dark and system themes
  - Responsive phone, tablet and desktop layouts
  - Bundled Noto Sans Devanagari font for Hindi notes and PDFs

## Data and privacy

All learning data is stored on the current device using `shared_preferences`.

- Accounts: `shikhar_local_accounts`
- Current profile: `shikhar_current_user`
- Progress: `shikhar_attempts_<profile-id>`
- Completed chapters: `shikhar_chapters_<profile-id>`
- Admin resources: `shikhar_resources_v1` (shared by local profiles on the device)
- Whiteboards: `shikhar_whiteboards_<profile-id>`

Uninstalling the app or clearing app storage removes local data. Export important progress reports before doing so.

## Project layout

```text
lib/
  core/
    curriculum/     JSON models, repository and programme controller
    data/           local progress and reporting
    theme/          emerald theme and persisted theme mode
    utils/          web-safe PDF report generation
  features/
    auth/           local accounts, login and programme onboarding
    students/       dashboard, library, tests, results and progress
    teacher/        whiteboard and teacher shell
    admin/          resources and local reports
    shared/         brand and subject UI helpers
assets/
  curriculum/
    index.json      programme manifest
    packs/          30 plain-JSON subject/test packs
  fonts/            Noto Sans Devanagari + OFL license
test/               model, persistence, curriculum and widget tests
tool/               deterministic curriculum generator
```

## Run locally

Flutter 3.27 or newer is required.

```bash
flutter create --project-name shikhar --org com.shikhar --platforms=android,web .
flutter pub get
flutter run
```

The `flutter create` command only generates missing Android/web host files. The application source and assets already live in this repository.

### Checks

```bash
flutter analyze
flutter test
flutter build web --release --base-href /
flutter build apk --release
```

## Update curriculum packs

The JSON packs are generated deterministically:

```bash
python3 tool/generate_curriculum.py
flutter test test/curriculum_models_test.dart
```

Rules enforced by tests:

- exactly 30 packs
- exactly 20 MCQs per pack
- four options and a valid correct answer for every MCQ
- programme IDs inside packs must match the manifest
- NDA has exactly five 20-question sets

## CI

`.github/workflows/flutter-ci.yml` generates platform hosts, installs dependencies, runs analysis and tests, then builds web and APK artifacts. No secrets are required.
