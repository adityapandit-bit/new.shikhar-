import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shikhar/core/curriculum/curriculum_models.dart';
import 'package:shikhar/core/utils/pdf_exporter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('chapter PDF builds with all note sections, including multi-page text', () async {
    final chapter = CurriculumChapter(
      id: 'chapter',
      title: 'Communication Skills',
      summary: 'Review communication.',
      sections: [
        NoteSection(heading: 'Feedback', body: List.filled(180, 'Specific feedback is helpful.').join(' ')),
        const NoteSection(heading: 'Writing', body: 'Use clear and complete sentences.'),
      ],
    );
    final subject = CurriculumSubject(
      id: 'subject', programmeId: 'class', name: 'Artificial Intelligence',
      description: '', icon: 'book', color: '#087F5B',
      chapters: [chapter], questions: const [],
    );
    final bytes = await PdfExporter.buildChapter(subject: subject, chapter: chapter);
    expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
    expect(bytes.length, greaterThan(1000));
  });
}
