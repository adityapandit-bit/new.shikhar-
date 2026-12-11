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

## Class 10 chapter navigation and practice audit

A later live inventory found that all 17 Hindi, 20 English and 22 Social Science chapter rows were marked published even though none had a published topic; the AI unit rows were marked published but the AI subject remains inactive and its topics are drafts. These rows are not complete lessons. The library no longer labels all chapters offline, labels empty notes as not yet published, and the reader does not export an empty chapter PDF or offer completion for it. Existing database publication flags were not changed or deleted in this batch.

The reader now shows only tests whose questions all reference the current chapter. Exact title matches remap bundled chapter-question IDs to the published chapter ID; Hindi/हिन्दी subject aliases merge. Unreviewed mixed practice remains labelled mixed and is not presented as a chapter test. This does not solve the known offline answer-key exposure or certify the bundled mixed banks; notably the old Hindi mixed bank contains incorrect answers and requires replacement.

Five original five-question drafts were inserted in private database tests, correctly scoped to Class 10: बड़े भाई साहब, Subject–Verb Concord, Federalism, Electricity and Probability (25 questions total). They are unpublished and are not PYQs. The three language/social chapters still lack notes, and none of these five short sets constitutes the requested comprehensive chapter assessment. The keys are retained server-side, not added to bundled app assets. Review, complete notes, verified PDF and publication remain pending. The existing bundled tests must not be represented as secure exams.

## First Class 10 revision-note batch

Database migration `class10_revision_notes_first_batch` published three original revision sections each for Hindi B **बड़े भाई साहब**, English Communicative **Subject-Verb Concord**, and Social Science **Federalism**. The notes include worked or written-practice prompts and link to the appropriate official 2026–27 CBSE syllabus. The corresponding three original five-MCQ practice tests are published. A separate migration published the previously drafted five-MCQ Electricity and Probability practice sets where existing revision notes already existed. These are short practice sets, not comprehensive chapter assessments or PYQs; the pre-existing Mathematics/Science notes remain brief. The remaining AI subject and the vast majority of Hindi/English/Social Science chapters still lack published notes, tests, or both. The full Class 10 course is not complete.

The approved Class 10 student role was able to read each of the three new note batches and five questions per test; a rolled-back Federalism submission returned 5/5 and answer-column SELECT was denied. This checks database access and one server-scoring path only, not the app UI, downloaded PDFs, a second student's isolation, or the other four scoring paths. Chapter PDFs are generated from published sections in the app; no separate PDF files were uploaded. Source scope: CBSE Hindi B https://cbseacademic.nic.in/web_material/CurriculumMain27/SecPart1/Hindi_B_SecP1_2026-27.pdf ; CBSE English Communicative https://cbseacademic.nic.in/web_material/CurriculumMain27/SecPart1/English_Communicative_SecP1_2026-27.pdf ; CBSE Social Science https://cbseacademic.nic.in/web_material/CurriculumMain27/SecPart1/SocialScience_SecP1X_2026-27.pdf . Language course choices must still be verified against the student's school; these notes do not establish coverage of other Hindi or English courses.

## Class 10 revision notes: all existing published DB chapters

Published additional original revision notes using migrations `class10_civics_english_revision_batch`, `class10_hindi_poetry_revision_batch`, `class10_hindi_sanchayan_revision`, `class10_hindi_sparsh_remaining_revision`, `class10_social_revision_geography_economics`, `class10_history_geography_revision`, `class10_sst_remaining_revision`, `class10_english_prose_drama_revision`, `class10_english_poetry_revision`, and `class10_ai_revision_unit_notes`. The AI subject was activated and the existing Communication Skills-II practice test published. Notes are short original revision aids, not full textbook coverage, and include original written prompts rather than purported PYQs. Scope is Hindi B, English Communicative 101, Social Science 087 and AI 417; the language courses selected by the school must still be confirmed. AI Statistical Data and Advanced Python require practical work; notes do not replace the practical file, project or viva.

An authenticated approved Class 10 student-role database read found: AI 12/12 chapter rows with published notes (12 sections, one published 10-question test); English 20/20 (22 sections, one 5-question test); Hindi 17/17 (19 sections, one 5-question test); Mathematics 14/14 (14 sections, one 5-question server test); Science 13/13 (13 sections, one 5-question server test); Social Science 22/22 (24 sections, one 5-question test). These are database counts only and exclude local fallback packs. Most chapters still lack chapter-specific server tests; comprehensive tests, authentic PYQs, separate stored chapter PDFs, robust syllabus review and Android/Windows end-to-end validation remain outstanding. The PDF exporter generates a document from the current notes; no individual PDF files were uploaded or tested on devices. Some existing local fallback notes and mixed-question banks are inaccurate or unreviewed, and local keys remain exposed; do not call the entire course verified or secure. Existing notes were preserved and not replaced with placeholders.
