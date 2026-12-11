# Academic content implementation status

Status: phase 1 audit and first draft hierarchy batch, not a completed course. Snapshot: 2026-12-09 (UTC); counts are database observations, not claims of curricular completeness.

## Verified source baseline

- NCERT, *Ganita Prakash*, Grade 6, reprint 2026–27: https://ncert.nic.in/textbook/pdf/fegp1ps.pdf — contents list ten chapters. The earlier bundled Grade 6 Mathematics chapter titles are not this edition's contents and must not be presented as the complete current syllabus.
- NCERT, *Curiosity*, Grade 6, reprint 2026–27: https://ncert.nic.in/textbook/pdf/fecu1ps.pdf — contents list twelve chapters; Chapter 1 is designated non-evaluative in the book. Do not automatically require a graded test for that chapter without an explicit local assessment decision.
- CBSE, Class X Mathematics, 2026–27: https://cbseacademic.nic.in/web_material/CurriculumMain27/SecPart1/Maths_SecP1X_2026-27.pdf . This establishes a Class X syllabus scope, not a verified complete mapping of the existing platform contents.
- UPSC, NDA/NA I 2027 examination notice, dated 2 December 2026: https://www.upsc.gov.in/uploads/2026/09/Notif-NDANA-I-27-Engl-02122027.pdf . Before implementing an exam simulator, independently extract the official scheme, question counts, marking and penalty rules; do not infer details from older exams. Official topic groupings and additional preparation categories should be clearly distinguished.
- NCERT books and KIPS books are copyrighted. Use original explanations and properly attributed links; do not reproduce textbooks or paid question banks without permission. The user-provided outline and official CBSE syllabus are the basis for original AI content; a KIPS edition is not a prerequisite.

## Database snapshot and scope

Before the first hierarchy batch, the database had:

| Class | Subjects | Chapter rows | Published chapters | Published topic rows | Published server tests | Questions in published server tests |
|---|---:|---:|---:|---:|---:|---:|
| Class 6 | 0 | 0 | 0 | 0 | 0 | 0 |
| Class 7 | 0 | 0 | 0 | 0 | 0 | 0 |
| Class 8 | 0 | 0 | 0 | 0 | 0 | 0 |
| Class 9 | 0 | 0 | 0 | 0 | 0 | 0 |
| Class 10 | 5 | 86 | 27 | 27 | 0 | 0 |
| NDA Preparation | 5 | 0 | 0 | 0 | 0 | 0 |

Class 10's 27 published topic rows are brief revision notes, not a complete chapter or course. A row count is not a quality or syllabus-completion measure. Existing packaged content also includes local practice questions; it is not counted as server-side tests or certified as complete.

First hierarchy batch: added Class 6 Mathematics and Science, with 10 and 12 chapter rows respectively. All 22 are unpublished drafts, with no lessons or assessments added. The migration is insert-only and preserves existing records and publication status. No class or subject is marked complete.

## Security and functionality audit

- Ten inspected academic, resource and progress tables have RLS enabled. This is a configuration check, not proof of complete cross-user isolation.
- The `authenticated` role lacks SELECT privilege on `test_questions.correct_option` and `test_questions.model_answer`; it can read question text subject to RLS. Existing `submit_practice_test` grades supported remote MCQs on the server. End-to-end negative tests and user isolation must be rerun for each new test type.
- **Critical gap:** existing bundled offline questions include answer indexes and explanations in client-readable JSON and are graded locally. This does not satisfy the requirement that answer keys remain secret before submission. Do not describe bundled tests as secure exams. A safe migration needs reviewed server-side equivalents and a controlled transition before removing or replacing existing features.
- **Content gap:** bundled chapters/questions are not generally validated against current official chapter lists; some notes have unrelated examples. The app currently merges bundled content with remote published content, including locally packaged chapters. This can surface incomplete/unpublished material. Design and test a transition that prevents misleading content while preserving verified published data and user progress.
- Existing test schema and grading support a subset of the desired MCQ functionality. Do not claim configurable marks, negative marking, descriptive grading, comprehensive analysis or exam simulation are complete without implementation and testing.
- Draft chapters are unpublished in the database; the existing app's bundled fallback is a separate content path and is not evidence of compliance with publication requirements.

## Remaining work

1. Verify current source and edition for every other class/subject and language course; map each chapter before importing. Use the supplied AI outline and official syllabus; do not reproduce copyrighted KIPS content.
2. Design pending/completion status and distinguish reviewed material from existing brief notes; author, attribute and review original lessons and reviews. Do not publish empty drafts as complete.
3. Move reviewed practice into private answer-key storage and server-side scoring without deleting student history; verify old clients, answer-key leakage and class isolation. Add appropriately graded assessments in stages.
4. Build NDA subject hierarchy and dated current-affairs publishing workflow based on the current notice and reviewed sources. Implement examination rules only after verification.
5. Extend analytics, admin tools and descriptive assessment; perform role-based transactional tests and actual two-student Android end-to-end tests.

No Android device testing or end-to-end completion verification was performed for this batch. Existing app, authentication and content remain in place; no existing records were deleted or overwritten.

## Class 10 AI and uploaded book prelims

The supplied topic outline was compared to the official [CBSE Class X AI 417, 2026–27 curriculum](https://cbseacademic.nic.in/web_material/Curriculum27/Sec/417-AI-X.pdf) and [Class X Employability Skills curriculum](https://cbseacademic.nic.in/web_material/Curriculum27/Sec/EmployabilitySkills-X.pdf). Twelve curriculum units (five employability and seven subject-specific) have been added as unpublished drafts under an inactive Class 10 AI subject. Three original Communication Skills topic drafts were added; the subject, units and topics are not complete or student-published. This is an outline, not a full KIPS edition table of contents. The practical/project assessment component and complete lessons, reviews, tests and detailed syllabus alignment remain pending.

The user supplied preliminary pages/contents PDFs for NCERT Class X Mathematics, Science, Geography, Economics, History, Political Science and Hindi (the NCERT files say reprint 2026–27), plus English literature, main course and workbook prelims. These are not complete textbook chapter files. Language courses and applicable syllabus must be independently confirmed before mapping; do not assume that these contents reflect the current assessed syllabus or copy copyrighted book text into the platform. The supplied outline is not a KIPS book or edition, and no complete KIPS book was received.

## Communication Skills-II draft batch

Five further original topic drafts and one draft chapter-specific practice test (10 original MCQs, not PYQs) were added to the Class 10 AI Communication Skills-II unit. Together with the earlier three topics, this is eight draft topic rows. None is published; the subject and unit remain inactive/unpublished. This batch is not a complete chapter: broad question types, further syllabus review and a verified chapter PDF are outstanding. Database migration history contains `class10_ai_communication_more_drafts` and `class10_ai_communication_practice_draft`.

In a rolled-back transaction only, an authenticated Class 10 student could read all 10 practice questions once the subject, chapter and test were temporarily published; answer-column SELECT was denied, and server submission of the ten correct choices scored 10/10. This is a limited database-level test, not a live publication, end-to-end app test, or proof of comprehensive security. Client-side PDF export exists, but actual output and coverage have not been verified. The previous CI and Windows workflow runs 48756301861 and 48756301769 both completed successfully.

## Windows PDF export repair

The Windows build generates a default runner, which did not implement the Android-only `shikhar/file_export` method channel. The native Dart exporter now writes to the Windows Downloads directory with non-overwriting filenames; Android retains its existing channel and web retains its existing download implementation. Added tests for collision-safe file writing and chapter PDF generation. CI and actual Windows/Android device verification are required before considering this verified; PDF generation exports the current visible notes, not a separately curated textbook PDF.
