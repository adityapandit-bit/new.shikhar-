import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shikhar/core/curriculum/curriculum_models.dart';
import 'package:shikhar/core/supabase/supabase_repository.dart';

void main() {
  test('published chapters keep their order and replace duplicate bundled notes', () {
    const remoteA = CurriculumChapter(id: 'remote-a', title: ' A ', summary: 'published', sections: []);
    const remoteB = CurriculumChapter(id: 'remote-b', title: 'B', summary: 'published', sections: []);
    const localB = CurriculumChapter(id: 'local-b', title: 'b', summary: 'bundled', sections: []);
    const localC = CurriculumChapter(id: 'local-c', title: 'C', summary: 'bundled', sections: []);
    final merged = mergeCurriculumChapters([remoteA, remoteB], [localB, localC]);
    expect(merged.map((chapter) => chapter.id), ['remote-a', 'remote-b', 'local-c']);
  });

  test('Hindi subject names merge and matching chapter tests use published IDs', () {
    expect(curriculumSubjectKey('हिन्दी'), curriculumSubjectKey('Hindi'));
    final subject = CurriculumSubject.fromJson(
      jsonDecode(File('assets/curriculum/packs/cbse-10-mathematics.json').readAsStringSync()) as Map<String, dynamic>,
    );
    const remote = CurriculumChapter(id: 'server-real', title: 'Real Numbers', summary: '', sections: []);
    final mapped = remapTestChapters(subject.tests.first, subject.chapters, [remote]);
    expect(mapped.questions.every((q) => q.chapterId == 'server-real'), isTrue);
    expect(mapped.id, subject.tests.first.id);
    final other = remapTestChapters(subject.tests[1], subject.chapters, [remote]);
    expect(other.questions.every((q) => q.chapterId != 'server-real'), isTrue);
  });

  test('chapter practice excludes mixed and unrelated questions', () {
    final subject = CurriculumSubject.fromJson(
      jsonDecode(File('assets/curriculum/packs/cbse-10-science.json').readAsStringSync()) as Map<String, dynamic>,
    );
    expect(subject.testsForChapter(subject.chapters.first.id), isEmpty);
    final math = CurriculumSubject.fromJson(
      jsonDecode(File('assets/curriculum/packs/cbse-10-mathematics.json').readAsStringSync()) as Map<String, dynamic>,
    );
    expect(math.testsForChapter(math.chapters.first.id).single.title, 'Real Numbers');
  });

  group('Bundled curriculum', () {
    test('contains exactly 30 plain-JSON packs with 20 valid MCQs each', () {
      final files = Directory('assets/curriculum/packs')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.json'))
          .toList();
      expect(files, hasLength(30));

      for (final file in files) {
        final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        final subject = CurriculumSubject.fromJson(json);
        expect(subject.questions, hasLength(20), reason: file.path);
        expect(subject.questions.map((question) => question.id).toSet(), hasLength(20));
        for (final question in subject.questions) {
          expect(question.options, hasLength(4), reason: question.id);
          expect(question.correctIndex, inInclusiveRange(0, 3), reason: question.id);
          expect(question.prompt, isNotEmpty);
          expect(question.explanation, isNotEmpty);
        }
      }
    });

    test('manifest points only to packs for the same programme', () {
      final manifestJson = jsonDecode(File('assets/curriculum/index.json').readAsStringSync()) as Map<String, dynamic>;
      final manifest = CurriculumManifest.fromJson(manifestJson);
      expect(manifest.programmes, hasLength(6));
      expect(manifest.programmes.map((programme) => programme.id), containsAll(['cbse-6', 'cbse-10', 'nda']));

      for (final programme in manifest.programmes) {
        expect(programme.packs, hasLength(5));
        for (final path in programme.packs) {
          final subject = CurriculumSubject.fromJson(jsonDecode(File(path).readAsStringSync()) as Map<String, dynamic>);
          expect(subject.programmeId, programme.id, reason: path);
        }
      }
    });

    test('CBSE subject creates one five-question test per chapter', () {
      final subject = CurriculumSubject.fromJson(
        jsonDecode(File('assets/curriculum/packs/cbse-10-mathematics.json').readAsStringSync()) as Map<String, dynamic>,
      );
      expect(subject.chapters, hasLength(4));
      expect(subject.tests, hasLength(4));
      expect(subject.tests.every((test) => test.totalQuestions == 5), isTrue);
      expect(subject.tests.every((test) => test.durationMinutes == 10), isTrue);
    });

    test('Real Numbers test contains only reviewed Real Numbers questions', () {
      final subject = CurriculumSubject.fromJson(
        jsonDecode(File('assets/curriculum/packs/cbse-10-mathematics.json').readAsStringSync()) as Map<String, dynamic>,
      );
      final realNumbers = subject.tests.singleWhere((test) => test.title == 'Real Numbers');
      expect(realNumbers.questions.map((question) => question.prompt), [
        'What is the HCF of 96 and 404?',
        'What is the prime factorisation of 72?',
        'If the HCF of 12 and 18 is 6, what is their LCM?',
        'Which number is irrational?',
        'Which decimal expansion represents a rational number?',
      ]);
      expect(realNumbers.questions.every((question) => question.chapterId == subject.chapters.first.id), isTrue);
      expect(CurriculumSubject.fromJson(subject.toJson()).chapterTestsVerified, isTrue);
    });

    test('unreviewed CBSE banks are labelled mixed rather than chapter tests', () {
      final subject = CurriculumSubject.fromJson(
        jsonDecode(File('assets/curriculum/packs/cbse-10-science.json').readAsStringSync()) as Map<String, dynamic>,
      );
      expect(subject.chapterTestsVerified, isFalse);
      expect(subject.tests, hasLength(1));
      expect(subject.tests.single.title, 'Science — Mixed Practice');
      expect(subject.tests.single.totalQuestions, 20);
    });

    test('chapter notes include substantive worked examples', () {
      final files = Directory('assets/curriculum/packs')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.endsWith('.json'))
          .toList();
      for (final file in files) {
        final subject = CurriculumSubject.fromJson(jsonDecode(file.readAsStringSync()) as Map<String, dynamic>);
        for (final chapter in subject.chapters) {
          expect(chapter.sections, hasLength(3), reason: chapter.id);
          expect(chapter.sections[1].body.length, greaterThan(200), reason: chapter.id);
          expect(chapter.sections[1].body, contains('Answer:'), reason: chapter.id);
        }
      }
    });

    test('NDA contains five full 20-question sets', () {
      final files = Directory('assets/curriculum/packs')
          .listSync()
          .whereType<File>()
          .where((file) => file.path.contains('/nda-'))
          .toList();
      expect(files, hasLength(5));
      for (final file in files) {
        final subject = CurriculumSubject.fromJson(jsonDecode(file.readAsStringSync()) as Map<String, dynamic>);
        expect(subject.programmeId, 'nda');
        expect(subject.questions, hasLength(20));
        expect(subject.tests, hasLength(1));
        expect(subject.tests.single.totalQuestions, 20);
      }
    });
  });

  group('JSON round trips', () {
    test('attempt preserves scoring and completion data', () {
      final original = Attempt(
        id: 'attempt-1',
        testId: 'test-1',
        testTitle: 'Algebra practice',
        subjectId: 'cbse-10-mathematics',
        subjectName: 'Mathematics',
        programmeId: 'cbse-10',
        score: 4,
        total: 5,
        durationSeconds: 185,
        completedAt: DateTime.utc(2026, 12, 9, 10),
      );
      final restored = Attempt.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.score, 4);
      expect(restored.total, 5);
      expect(restored.accuracy, 0.8);
      expect(restored.completedAt, original.completedAt);
    });

    test('resource preserves class and programme visibility', () {
      final original = ResourceItem(
        id: 'resource-1',
        classId: 'class-8',
        programmeId: 'cbse-8',
        subjectId: 'cbse-8-science',
        title: 'Revision sheet',
        description: 'Practice resource',
        type: 'pdf',
        url: 'https://example.com/revision.pdf',
        createdAt: DateTime.utc(2026, 12, 9),
      );
      final restored = ResourceItem.fromJson(original.toJson());
      expect(restored.classId, 'class-8');
      expect(restored.programmeId, 'cbse-8');
      expect(restored.type, 'pdf');
      expect(restored.url, original.url);
    });

    test('remote practice tests survive programme cache serialization', () {
      final question = Question(
        id: 'q1',
        chapterId: 'chapter-1',
        prompt: 'What is 2 + 2?',
        options: const ['3', '4', '5', '6'],
        correctIndex: 1,
        explanation: '2 + 2 = 4.',
        difficulty: 'Easy',
      );
      final subject = CurriculumSubject(
        id: 'remote-maths',
        programmeId: 'cbse-10',
        name: 'Mathematics',
        description: '',
        icon: 'math',
        color: '#2563EB',
        chapters: const [],
        questions: const [],
        practiceTests: [
          PracticeTest(
            id: 'remote-test-1',
            title: 'Remote practice',
            subjectId: 'remote-maths',
            subjectName: 'Mathematics',
            programmeId: 'cbse-10',
            durationMinutes: 10,
            questions: [question],
            isRemote: true,
          ),
        ],
      );
      final programme = CurriculumProgramme(
        definition: const ProgrammeDefinition(id: 'cbse-10', title: 'Class 10', subtitle: '', accent: '#087F5B', packs: []),
        subjects: [subject],
      );
      final restored = CurriculumProgramme.fromJson(programme.toJson());
      expect(restored.subjects.single.tests.single.id, 'remote-test-1');
      expect(restored.subjects.single.tests.single.isRemote, isTrue);
      expect(restored.subjects.single.tests.single.questions.single.correctIndex, 1);
    });

    test('whiteboard strokes and points round trip', () {
      final original = WhiteboardDocument(
        id: 'board-1',
        title: 'Triangles',
        programmeId: 'cbse-10',
        strokes: const [
          WhiteboardStroke(
            color: 0xFF087F5B,
            width: 4,
            eraser: false,
            points: [OffsetPoint(10, 20), OffsetPoint(30, 40)],
          ),
        ],
        updatedAt: DateTime.utc(2026, 12, 9, 12),
      );
      final restored = WhiteboardDocument.fromJson(original.toJson());
      expect(restored.title, 'Triangles');
      expect(restored.strokes.single.points, hasLength(2));
      expect(restored.strokes.single.points.last.x, 30);
      expect(restored.strokes.single.color, 0xFF087F5B);
    });
  });
}
