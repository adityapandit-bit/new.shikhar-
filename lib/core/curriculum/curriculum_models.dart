import 'dart:convert';

class CurriculumManifest {
  const CurriculumManifest({required this.programmes});

  final List<ProgrammeDefinition> programmes;

  factory CurriculumManifest.fromJson(Map<String, dynamic> json) {
    final programmes = (json['programmes'] as List<dynamic>? ?? const [])
        .map((item) => ProgrammeDefinition.fromJson(item as Map<String, dynamic>))
        .toList(growable: false);
    return CurriculumManifest(programmes: programmes);
  }

  ProgrammeDefinition? programme(String id) {
    for (final programme in programmes) {
      if (programme.id == id) return programme;
    }
    return null;
  }
}

class ProgrammeDefinition {
  const ProgrammeDefinition({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.packs,
  });

  final String id;
  final String title;
  final String subtitle;
  final String accent;
  final List<String> packs;

  factory ProgrammeDefinition.fromJson(Map<String, dynamic> json) {
    return ProgrammeDefinition(
      id: json['id'] as String,
      title: json['title'] as String,
      subtitle: json['subtitle'] as String,
      accent: json['accent'] as String? ?? '#087F5B',
      packs: (json['packs'] as List<dynamic>? ?? const [])
          .map((path) => path as String)
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'accent': accent,
        'packs': packs,
      };
}

class CurriculumProgramme {
  const CurriculumProgramme({
    required this.definition,
    required this.subjects,
  });

  final ProgrammeDefinition definition;
  final List<CurriculumSubject> subjects;

  String get id => definition.id;
  String get title => definition.title;
  String get subtitle => definition.subtitle;
  String get accent => definition.accent;
  bool get isNda => id == 'nda';

  int get questionCount => subjects.fold(0, (sum, subject) => sum + subject.questions.length);
  int get chapterCount => subjects.fold(0, (sum, subject) => sum + subject.chapters.length);

  factory CurriculumProgramme.fromJson(Map<String, dynamic> json) {
    return CurriculumProgramme(
      definition: ProgrammeDefinition.fromJson(json['definition'] as Map<String, dynamic>),
      subjects: (json['subjects'] as List<dynamic>? ?? const [])
          .map((item) => CurriculumSubject.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => {
        'definition': definition.toJson(),
        'subjects': subjects.map((subject) => subject.toJson()).toList(),
      };
}

class CurriculumSubject {
  const CurriculumSubject({
    required this.id,
    required this.programmeId,
    required this.name,
    required this.description,
    required this.icon,
    required this.color,
    required this.chapters,
    required this.questions,
    this.isMock = false,
    this.chapterTestsVerified = false,
    this.practiceTests = const [],
  });

  final String id;
  final String programmeId;
  final String name;
  final String description;
  final String icon;
  final String color;
  final List<CurriculumChapter> chapters;
  final List<Question> questions;
  final bool isMock;
  final bool chapterTestsVerified;
  final List<PracticeTest> practiceTests;

  factory CurriculumSubject.fromJson(Map<String, dynamic> json) {
    return CurriculumSubject(
      id: json['id'] as String,
      programmeId: json['programmeId'] as String,
      name: json['name'] as String,
      description: json['description'] as String? ?? '',
      icon: json['icon'] as String? ?? 'book',
      color: json['color'] as String? ?? '#087F5B',
      chapters: (json['chapters'] as List<dynamic>? ?? const [])
          .map((item) => CurriculumChapter.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      questions: (json['questions'] as List<dynamic>? ?? const [])
          .map((item) => Question.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      isMock: json['isMock'] as bool? ?? false,
      chapterTestsVerified: json['chapterTestsVerified'] as bool? ?? false,
      practiceTests: (json['tests'] as List<dynamic>? ?? const [])
          .map((item) => PracticeTest.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'programmeId': programmeId,
        'name': name,
        'description': description,
        'icon': icon,
        'color': color,
        'chapters': chapters.map((chapter) => chapter.toJson()).toList(),
        'questions': questions.map((question) => question.toJson()).toList(),
        'isMock': isMock,
        'chapterTestsVerified': chapterTestsVerified,
        'tests': practiceTests.map((test) => test.toJson()).toList(),
      };

  /// Only a test whose every question belongs to this chapter is shown here.
  List<PracticeTest> testsForChapter(String chapterId) => tests
      .where((test) => test.questions.isNotEmpty &&
          test.questions.every((question) => question.chapterId == chapterId))
      .toList(growable: false);

  List<PracticeTest> get tests {
    if (practiceTests.isNotEmpty) return practiceTests;
    if (questions.isEmpty) return const [];
    if (isMock || programmeId == 'nda' || !chapterTestsVerified) {
      return [
        PracticeTest(
          id: '$id-test',
          title: isMock ? name : programmeId == 'nda' ? '$name — Full Practice' : '$name — Mixed Practice',
          subjectId: id,
          subjectName: name,
          programmeId: programmeId,
          durationMinutes: programmeId == 'nda' ? 30 : 10,
          questions: questions,
        ),
      ];
    }

    final tests = <PracticeTest>[];
    for (final chapter in chapters) {
      final questions = this.questions.where((question) => question.chapterId == chapter.id).toList();
      if (questions.isNotEmpty) {
        tests.add(
          PracticeTest(
            id: '$id-${chapter.id}-test',
            title: chapter.title,
            subjectId: id,
            subjectName: name,
            programmeId: programmeId,
            durationMinutes: 10,
            questions: questions,
          ),
        );
      }
    }
    return tests;
  }
}

class CurriculumChapter {
  const CurriculumChapter({
    required this.id,
    required this.title,
    required this.summary,
    required this.sections,
  });

  final String id;
  final String title;
  final String summary;
  final List<NoteSection> sections;

  factory CurriculumChapter.fromJson(Map<String, dynamic> json) {
    return CurriculumChapter(
      id: json['id'] as String,
      title: json['title'] as String,
      summary: json['summary'] as String? ?? '',
      sections: (json['sections'] as List<dynamic>? ?? const [])
          .map((item) => NoteSection.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'summary': summary,
        'sections': sections.map((section) => section.toJson()).toList(),
      };
}

class NoteSection {
  const NoteSection({required this.heading, required this.body});

  final String heading;
  final String body;

  factory NoteSection.fromJson(Map<String, dynamic> json) {
    return NoteSection(
      heading: json['heading'] as String,
      body: json['body'] as String,
    );
  }

  Map<String, dynamic> toJson() => {'heading': heading, 'body': body};
}

class Question {
  const Question({
    required this.id,
    required this.chapterId,
    required this.prompt,
    required this.options,
    required this.correctIndex,
    required this.explanation,
    required this.difficulty,
  });

  final String id;
  final String chapterId;
  final String prompt;
  final List<String> options;
  final int correctIndex;
  final String explanation;
  final String difficulty;

  factory Question.fromJson(Map<String, dynamic> json) {
    return Question(
      id: json['id'] as String,
      chapterId: json['chapterId'] as String,
      prompt: json['prompt'] as String,
      options: (json['options'] as List<dynamic>).map((option) => option as String).toList(growable: false),
      correctIndex: (json['correctIndex'] as num).toInt(),
      explanation: json['explanation'] as String? ?? '',
      difficulty: json['difficulty'] as String? ?? 'Medium',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'chapterId': chapterId,
        'prompt': prompt,
        'options': options,
        'correctIndex': correctIndex,
        'explanation': explanation,
        'difficulty': difficulty,
      };

  String get correctAnswer => options[correctIndex];
}

class PracticeTest {
  const PracticeTest({
    required this.id,
    required this.title,
    required this.subjectId,
    required this.subjectName,
    required this.programmeId,
    required this.durationMinutes,
    required this.questions,
    this.isRemote = false,
  });

  final String id;
  final String title;
  final String subjectName;
  final String subjectId;
  final String programmeId;
  final int durationMinutes;
  final List<Question> questions;
  final bool isRemote;

  int get totalQuestions => questions.length;

  factory PracticeTest.fromJson(Map<String, dynamic> json) {
    return PracticeTest(
      id: json['id'] as String,
      title: json['title'] as String,
      subjectId: json['subjectId'] as String,
      subjectName: json['subjectName'] as String,
      programmeId: json['programmeId'] as String,
      durationMinutes: (json['durationMinutes'] as num?)?.toInt() ?? 10,
      isRemote: json['isRemote'] as bool? ?? false,
      questions: (json['questions'] as List<dynamic>? ?? const [])
          .map((item) => Question.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'subjectId': subjectId,
        'subjectName': subjectName,
        'programmeId': programmeId,
        'durationMinutes': durationMinutes,
        'isRemote': isRemote,
        'questions': questions.map((question) => question.toJson()).toList(),
      };
}

class Attempt {
  const Attempt({
    required this.id,
    required this.testId,
    required this.testTitle,
    required this.subjectId,
    required this.subjectName,
    required this.programmeId,
    required this.score,
    required this.total,
    required this.durationSeconds,
    required this.completedAt,
  });

  final String id;
  final String testId;
  final String testTitle;
  final String subjectId;
  final String subjectName;
  final String programmeId;
  final int score;
  final int total;
  final int durationSeconds;
  final DateTime completedAt;

  double get accuracy => total == 0 ? 0 : score / total;

  factory Attempt.fromJson(Map<String, dynamic> json) {
    return Attempt(
      id: json['id'] as String,
      testId: json['test_id'] as String? ?? json['testId'] as String,
      testTitle: json['test_title'] as String? ?? json['testTitle'] as String,
      subjectId: json['subject_id'] as String? ?? json['subjectId'] as String,
      subjectName: json['subject_name'] as String? ?? json['subjectName'] as String,
      programmeId: json['programme_id'] as String? ?? json['programmeId'] as String,
      score: (json['score'] as num).toInt(),
      total: (json['total'] as num).toInt(),
      durationSeconds: (json['duration_seconds'] as num? ?? json['durationSeconds'] as num? ?? 0).toInt(),
      completedAt: DateTime.parse(json['completed_at'] as String? ?? json['completedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'test_id': testId,
        'test_title': testTitle,
        'subject_id': subjectId,
        'subject_name': subjectName,
        'programme_id': programmeId,
        'score': score,
        'total': total,
        'duration_seconds': durationSeconds,
        'completed_at': completedAt.toUtc().toIso8601String(),
      };
}

class ResourceItem {
  const ResourceItem({
    required this.id,
    required this.programmeId,
    required this.subjectId,
    required this.title,
    required this.description,
    required this.type,
    required this.url,
    required this.createdAt,
    this.classId,
  });

  final String id;
  final String programmeId;
  final String? classId;
  final String subjectId;
  final String title;
  final String description;
  final String type;
  final String url;
  final DateTime createdAt;

  factory ResourceItem.fromJson(Map<String, dynamic> json) {
    return ResourceItem(
      id: json['id'] as String,
      programmeId: json['programme_id'] as String? ?? json['programmeId'] as String,
      subjectId: json['subject_id'] as String? ?? json['subjectId'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      type: json['type'] as String? ?? 'link',
      url: json['url'] as String,
      classId: json['class_id'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String? ?? json['createdAt'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'class_id': classId,
        'programme_id': programmeId,
        'subject_id': subjectId,
        'title': title,
        'description': description,
        'type': type,
        'url': url,
        'created_at': createdAt.toUtc().toIso8601String(),
      };
}

class WhiteboardDocument {
  const WhiteboardDocument({
    required this.id,
    required this.title,
    required this.programmeId,
    required this.strokes,
    required this.updatedAt,
  });

  final String id;
  final String title;
  final String programmeId;
  final List<WhiteboardStroke> strokes;
  final DateTime updatedAt;

  WhiteboardDocument copyWith({List<WhiteboardStroke>? strokes, DateTime? updatedAt}) {
    return WhiteboardDocument(
      id: id,
      title: title,
      programmeId: programmeId,
      strokes: strokes ?? this.strokes,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory WhiteboardDocument.fromJson(Map<String, dynamic> json) {
    return WhiteboardDocument(
      id: json['id'] as String,
      title: json['title'] as String,
      programmeId: json['programme_id'] as String? ?? json['programmeId'] as String,
      strokes: (json['strokes'] as List<dynamic>? ?? const [])
          .map((item) => WhiteboardStroke.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
      updatedAt: DateTime.parse(json['updated_at'] as String? ?? json['updatedAt'] as String),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'programme_id': programmeId,
        'strokes': strokes.map((stroke) => stroke.toJson()).toList(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
      };
}

class WhiteboardStroke {
  const WhiteboardStroke({
    required this.color,
    required this.width,
    required this.eraser,
    required this.points,
  });

  final int color;
  final double width;
  final bool eraser;
  final List<OffsetPoint> points;

  factory WhiteboardStroke.fromJson(Map<String, dynamic> json) {
    return WhiteboardStroke(
      color: (json['color'] as num).toInt(),
      width: (json['width'] as num).toDouble(),
      eraser: json['eraser'] as bool? ?? false,
      points: (json['points'] as List<dynamic>)
          .map((item) => OffsetPoint.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }

  Map<String, dynamic> toJson() => {
        'color': color,
        'width': width,
        'eraser': eraser,
        'points': points.map((point) => point.toJson()).toList(),
      };
}

class OffsetPoint {
  const OffsetPoint(this.x, this.y);

  final double x;
  final double y;

  factory OffsetPoint.fromJson(Map<String, dynamic> json) {
    return OffsetPoint((json['x'] as num).toDouble(), (json['y'] as num).toDouble());
  }

  Map<String, dynamic> toJson() => {'x': x, 'y': y};
}

String? decodeNullableString(dynamic value) {
  if (value == null) return null;
  if (value is String && value.isEmpty) return null;
  return value.toString();
}

String encodeJson(Object? value) => jsonEncode(value);
