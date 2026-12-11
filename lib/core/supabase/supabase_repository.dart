import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/app_controller.dart' show FocusSession;
import '../curriculum/curriculum_models.dart';
import '../curriculum/curriculum_repository.dart';

/// Keep published chapter order authoritative while retaining distinct bundled chapters.
List<CurriculumChapter> mergeCurriculumChapters(List<CurriculumChapter> remote, List<CurriculumChapter> local) {
  final chapters = <String, CurriculumChapter>{};
  for (final chapter in remote) {
    chapters[chapter.title.trim().toLowerCase()] = chapter;
  }
  for (final chapter in local) {
    chapters.putIfAbsent(chapter.title.trim().toLowerCase(), () => chapter);
  }
  return chapters.values.toList();
}

/// Hindi has historically been named both Hindi and हिन्दी in the two sources.
String curriculumSubjectKey(String name) {
  final key = name.trim().toLowerCase();
  return key == 'हिन्दी' || key == 'हिंदी' ? 'hindi' : key;
}

/// Preserve the original test ID and answers while mapping exact chapter matches
/// to the authoritative remote ID. Mixed tests remain mixed and are not relabelled.
PracticeTest remapTestChapters(PracticeTest test, List<CurriculumChapter> local, List<CurriculumChapter> remote) {
  final remoteIds = {for (final chapter in remote) chapter.title.trim().toLowerCase(): chapter.id};
  final mapping = <String, String>{};
  for (final chapter in local) {
    final remoteId = remoteIds[chapter.title.trim().toLowerCase()];
    if (remoteId != null) mapping[chapter.id] = remoteId;
  }
  return PracticeTest(
    id: test.id, title: test.title, subjectId: test.subjectId,
    subjectName: test.subjectName, programmeId: test.programmeId,
    durationMinutes: test.durationMinutes, isRemote: test.isRemote,
    questions: test.questions.map((q) => Question(
      id: q.id, chapterId: mapping[q.chapterId] ?? q.chapterId,
      prompt: q.prompt, options: q.options, correctIndex: q.correctIndex,
      explanation: q.explanation, difficulty: q.difficulty,
    )).toList(growable: false),
  );
}

class ChatMessage {
  const ChatMessage({required this.id, required this.conversationId, required this.senderId, required this.body, required this.createdAt, this.readAt});

  factory ChatMessage.fromRow(Map<String, dynamic> row) => ChatMessage(
        id: row['id'] as String,
        conversationId: row['conversation_id'] as String,
        senderId: row['sender_id'] as String,
        body: row['body'] as String,
        createdAt: DateTime.parse(row['created_at'] as String).toLocal(),
        readAt: row['read_at'] == null ? null : DateTime.parse(row['read_at'] as String).toLocal(),
      );

  final String id;
  final String conversationId;
  final String senderId;
  final String body;
  final DateTime createdAt;
  final DateTime? readAt;
}

class LearningClass {
  const LearningClass({required this.id, required this.name, this.programmeId, required this.isActive, this.sortOrder = 0});

  final String id;
  final String name;
  final String? programmeId;
  final bool isActive;
  final int sortOrder;

  factory LearningClass.fromRow(Map<String, dynamic> row) => LearningClass(
        id: row['id'] as String,
        name: row['name'] as String,
        programmeId: row['programme_id'] as String?,
        isActive: row['is_active'] as bool? ?? true,
        sortOrder: (row['sort_order'] as num?)?.toInt() ?? 0,
      );
}

class LearningSubject {
  const LearningSubject({required this.id, required this.classId, required this.name, this.description = '', required this.isActive});

  final String id;
  final String classId;
  final String name;
  final String description;
  final bool isActive;

  factory LearningSubject.fromRow(Map<String, dynamic> row) => LearningSubject(
        id: row['id'] as String,
        classId: row['class_id'] as String,
        name: row['name'] as String,
        description: row['description'] as String? ?? '',
        isActive: row['is_active'] as bool? ?? true,
      );
}

class LearningChapter {
  const LearningChapter({
    required this.id,
    required this.subjectId,
    required this.title,
    this.description = '',
    required this.chapterNumber,
    required this.isPublished,
  });

  final String id;
  final String subjectId;
  final String title;
  final String description;
  final int chapterNumber;
  final bool isPublished;

  factory LearningChapter.fromRow(Map<String, dynamic> row) => LearningChapter(
        id: row['id'] as String,
        subjectId: row['subject_id'] as String,
        title: row['title'] as String,
        description: row['description'] as String? ?? '',
        chapterNumber: (row['chapter_number'] as num?)?.toInt() ?? 0,
        isPublished: row['is_published'] as bool? ?? false,
      );
}

class LearningTopic {
  const LearningTopic({
    required this.id,
    required this.chapterId,
    required this.title,
    this.content = '',
    required this.topicOrder,
    required this.isPublished,
  });

  final String id;
  final String chapterId;
  final String title;
  final String content;
  final int topicOrder;
  final bool isPublished;

  factory LearningTopic.fromRow(Map<String, dynamic> row) => LearningTopic(
        id: row['id'] as String,
        chapterId: row['chapter_id'] as String,
        title: row['title'] as String,
        content: row['content'] as String? ?? '',
        topicOrder: (row['topic_order'] as num?)?.toInt() ?? 0,
        isPublished: row['is_published'] as bool? ?? false,
      );
}

class SupabaseRepository {
  SupabaseRepository({SupabaseClient? client, CurriculumRepository? localCurriculum})
      : _client = client,
        _localCurriculum = localCurriculum ?? CurriculumRepository();

  final SupabaseClient? _client;
  final CurriculumRepository _localCurriculum;

  SupabaseClient get client => _client ?? Supabase.instance.client;
  String? get currentUserId => client.auth.currentUser?.id;

  Future<List<LearningClass>> listClasses() async {
    final rows = await client.from('learning_classes').select().order('sort_order').order('name');
    return rows.map((row) => LearningClass.fromRow(Map<String, dynamic>.from(row as Map))).toList();
  }

  Future<List<LearningSubject>> listSubjects(String classId) async {
    final rows = await client.from('learning_subjects').select().eq('class_id', classId).order('name');
    return rows.map((row) => LearningSubject.fromRow(Map<String, dynamic>.from(row as Map))).toList();
  }

  Future<List<LearningChapter>> listChapters(String subjectId) async {
    final rows = await client.from('learning_chapters').select().eq('subject_id', subjectId).order('chapter_number').order('title');
    return rows.map((row) => LearningChapter.fromRow(Map<String, dynamic>.from(row as Map))).toList();
  }

  Future<List<LearningTopic>> listTopics(String chapterId) async {
    final rows = await client.from('learning_topics').select().eq('chapter_id', chapterId).order('topic_order').order('title');
    return rows.map((row) => LearningTopic.fromRow(Map<String, dynamic>.from(row as Map))).toList();
  }

  Future<LearningClass> saveClass({String? id, required String name, String? programmeId, required bool isActive, int sortOrder = 0}) async {
    final payload = {'name': name.trim(), 'programme_id': programmeId, 'is_active': isActive, 'sort_order': sortOrder};
    final row = id == null
        ? await client.from('learning_classes').insert(payload).select().single()
        : await client.from('learning_classes').update(payload).eq('id', id).select().single();
    return LearningClass.fromRow(row);
  }

  Future<LearningSubject> saveSubject({String? id, required String classId, required String name, String description = '', required bool isActive}) async {
    final payload = {'class_id': classId, 'name': name.trim(), 'description': description.trim(), 'is_active': isActive};
    final row = id == null
        ? await client.from('learning_subjects').insert(payload).select().single()
        : await client.from('learning_subjects').update(payload).eq('id', id).select().single();
    return LearningSubject.fromRow(row);
  }

  Future<LearningChapter> saveChapter({
    String? id,
    required String subjectId,
    required String title,
    String description = '',
    required int chapterNumber,
    required bool isPublished,
  }) async {
    final payload = {
      'subject_id': subjectId,
      'title': title.trim(),
      'description': description.trim(),
      'chapter_number': chapterNumber,
      'is_published': isPublished,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
    final row = id == null
        ? await client.from('learning_chapters').insert(payload).select().single()
        : await client.from('learning_chapters').update(payload).eq('id', id).select().single();
    return LearningChapter.fromRow(row);
  }

  Future<void> deleteChapter(String id) => client.from('learning_chapters').delete().eq('id', id);

  Future<void> setChapterPublished(String id, bool published) => client.from('learning_chapters').update({'is_published': published, 'updated_at': DateTime.now().toUtc().toIso8601String()}).eq('id', id);

  Future<LearningTopic> saveTopic({
    String? id,
    required String chapterId,
    required String title,
    String content = '',
    required int topicOrder,
    required bool isPublished,
  }) async {
    final payload = {
      'chapter_id': chapterId,
      'title': title.trim(),
      'content': content.trim(),
      'topic_order': topicOrder,
      'is_published': isPublished,
    };
    final row = id == null
        ? await client.from('learning_topics').insert(payload).select().single()
        : await client.from('learning_topics').update(payload).eq('id', id).select().single();
    return LearningTopic.fromRow(row);
  }

  Future<void> deleteTopic(String id) => client.from('learning_topics').delete().eq('id', id);

  Future<void> setTopicPublished(String id, bool published) => client.from('learning_topics').update({'is_published': published}).eq('id', id);

  Future<Map<String, dynamic>> importCurriculum(Map<String, dynamic> payload) async {
    return await client.rpc('import_curriculum_json', params: {'payload': payload});
  }

  Future<List<Map<String, dynamic>>> listStudents() async {
    final dynamic rows = await client.rpc<dynamic>('admin_list_students');
    return (rows as List<dynamic>).map((row) => Map<String, dynamic>.from(row as Map)).toList();
  }

  Future<List<Map<String, dynamic>>> listChatConversations() async {
    final dynamic rows = await client.rpc<dynamic>('list_chat_conversations');
    return (rows as List<dynamic>).map((row) => Map<String, dynamic>.from(row as Map)).toList();
  }

  Future<String> startChatConversation({String? studentId}) async {
    final dynamic result = await client.rpc<dynamic>('start_chat_conversation', params: {'p_student_id': studentId});
    return result as String;
  }

  Future<List<ChatMessage>> listChatMessages(String conversationId) async {
    final dynamic rows = await client.rpc<dynamic>('list_chat_messages_with_receipts', params: {'p_conversation_id': conversationId});
    return (rows as List<dynamic>).map((row) => ChatMessage.fromRow(Map<String, dynamic>.from(row as Map))).toList();
  }

  Future<void> sendChatMessage({required String conversationId, required String body}) async {
    await client.rpc<dynamic>('send_chat_message', params: {'p_conversation_id': conversationId, 'p_body': body});
  }

  Future<void> markChatRead(String conversationId, List<String> messageIds) async {
    if (messageIds.isEmpty) return;
    await client.rpc<dynamic>('mark_chat_messages_read', params: {'p_conversation_id': conversationId, 'p_message_ids': messageIds});
  }

  Future<void> reviewStudent({required String userId, required String status, String? classId, String? note}) async {
    await client.rpc('admin_review_student', params: {
      'p_user_id': userId,
      'p_status': status,
      'p_class_id': classId,
      'p_note': note,
    });
  }

  Future<CurriculumProgramme> loadProgramme({required String programmeId, required String classId}) async {
    final classRow = await client.from('learning_classes').select().eq('id', classId).maybeSingle();
    if (classRow == null) throw StateError('Your assigned class is not available.');
    final learningClass = LearningClass.fromRow(classRow);
    final subjectRows = await client.from('learning_subjects').select().eq('class_id', classId).eq('is_active', true).order('name');
    final remoteSubjects = <CurriculumSubject>[];

    for (final rawSubject in subjectRows) {
      final subject = Map<String, dynamic>.from(rawSubject as Map);
      final subjectId = subject['id'] as String;
      final chapterRows = await client.from('learning_chapters').select().eq('subject_id', subjectId).eq('is_published', true).order('chapter_number');
      final chapterIds = chapterRows.map((row) => (row as Map)['id'] as String).toList();
      final topicRows = chapterIds.isEmpty
          ? <dynamic>[]
          : await client.from('learning_topics').select().inFilter('chapter_id', chapterIds).eq('is_published', true).order('topic_order');
      final topicsByChapter = <String, List<Map<String, dynamic>>>{};
      for (final rawTopic in topicRows) {
        final topic = Map<String, dynamic>.from(rawTopic as Map);
        (topicsByChapter[topic['chapter_id'] as String] ??= []).add(topic);
      }

      final chapters = chapterRows.map((rawChapter) {
        final chapter = Map<String, dynamic>.from(rawChapter as Map);
        final topics = topicsByChapter[chapter['id'] as String] ?? const <Map<String, dynamic>>[];
        return CurriculumChapter(
          id: chapter['id'] as String,
          title: chapter['title'] as String,
          summary: chapter['description'] as String? ?? '',
          sections: topics
              .map((topic) => NoteSection(heading: topic['title'] as String, body: topic['content'] as String? ?? ''))
              .toList(growable: false),
        );
      }).toList();

      final testRows = await client.from('learning_tests').select().eq('subject_id', subjectId).eq('is_published', true).order('created_at');
      final testIds = testRows.map((row) => (row as Map)['id'] as String).toList();
      final questionRows = testIds.isEmpty
          ? <dynamic>[]
          : await client.from('test_questions').select('id,test_id,question_type,question_text,option_a,option_b,option_c,option_d,question_order').inFilter('test_id', testIds).order('question_order');
      final questionsByTest = <String, List<Map<String, dynamic>>>{};
      for (final rawQuestion in questionRows) {
        final question = Map<String, dynamic>.from(rawQuestion as Map);
        (questionsByTest[question['test_id'] as String] ??= []).add(question);
      }
      final tests = <PracticeTest>[];
      for (final rawTest in testRows) {
        final test = Map<String, dynamic>.from(rawTest as Map);
        final questions = _questionsFromRows(questionsByTest[test['id'] as String] ?? const [], chapterId: test['chapter_id'] as String? ?? '');
        if (questions.isEmpty) continue;
        tests.add(PracticeTest(
          id: test['id'] as String,
          title: test['title'] as String,
          subjectId: subjectId,
          subjectName: subject['name'] as String,
          programmeId: programmeId,
          durationMinutes: questions.length > 20 ? 30 : 10,
          questions: questions,
          isRemote: true,
        ));
      }

      remoteSubjects.add(CurriculumSubject(
        id: subjectId,
        programmeId: programmeId,
        name: subject['name'] as String,
        description: subject['description'] as String? ?? '',
        icon: _iconForSubject(subject['name'] as String),
        color: _colorForSubject(subject['name'] as String),
        chapters: chapters,
        questions: const [],
        practiceTests: tests,
      ));
    }

    CurriculumProgramme? localProgramme;
    try {
      localProgramme = await _localCurriculum.loadProgramme(programmeId);
    } catch (_) {
      localProgramme = null;
    }
    final subjects = _mergeSubjects(remoteSubjects, localProgramme?.subjects ?? const []);
    return CurriculumProgramme(
      definition: ProgrammeDefinition(
        id: programmeId,
        title: learningClass.name,
        subtitle: 'Admin-approved class · synced notes and practice',
        accent: localProgramme?.accent ?? '#087F5B',
        packs: const [],
      ),
      subjects: subjects,
    );
  }

  Future<CurriculumProgramme?> loadCachedProgramme({required String userId, required String classId}) async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_cacheKey(userId, classId));
    if (raw == null) return null;
    try {
      return CurriculumProgramme.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> cacheProgramme({required String userId, required String classId, required CurriculumProgramme programme}) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_cacheKey(userId, classId), jsonEncode(programme.toJson()));
  }

  Future<List<Attempt>> fetchAttempts(String userId) async {
    final rows = await client.from('student_test_attempts').select().eq('user_id', userId).order('completed_at', ascending: false);
    return rows.map((row) => Attempt.fromJson(Map<String, dynamic>.from(row as Map))).toList();
  }

  Future<void> deleteAllAttempts(String userId) => client.from('student_test_attempts').delete().eq('user_id', userId);

  Future<void> deleteAllFocusSessions(String userId) => client.from('student_focus_sessions').delete().eq('user_id', userId);

  Future<Map<String, DateTime>> fetchChapterProgress(String userId) async {
    final rows = await client.from('student_chapter_progress').select().eq('user_id', userId);
    return {
      for (final row in rows)
        (row as Map)['chapter_id'] as String: DateTime.parse((row as Map)['completed_at'] as String).toLocal(),
    };
  }

  Future<void> upsertChapterProgress(String userId, String chapterId, DateTime completedAt) async {
    await client.from('student_chapter_progress').upsert({
      'user_id': userId,
      'chapter_id': chapterId,
      'completed_at': completedAt.toUtc().toIso8601String(),
    }, onConflict: 'user_id,chapter_id');
  }

  Future<void> deleteChapterProgress(String userId, String chapterId) => client.from('student_chapter_progress').delete().eq('user_id', userId).eq('chapter_id', chapterId);

  Future<void> deleteAllChapterProgress(String userId) => client.from('student_chapter_progress').delete().eq('user_id', userId);

  Future<List<FocusSession>> fetchFocusSessions(String userId) async {
    final rows = await client.from('student_focus_sessions').select().eq('user_id', userId).order('completed_at', ascending: false);
    return rows.map((row) {
      final map = Map<String, dynamic>.from(row as Map);
      return FocusSession(id: map['id'] as String, minutes: (map['minutes'] as num).toInt(), completedAt: DateTime.parse(map['completed_at'] as String).toLocal());
    }).toList();
  }

  Future<void> upsertFocusSession(String userId, FocusSession session) async {
    await client.from('student_focus_sessions').upsert({
      'id': session.id,
      'user_id': userId,
      'minutes': session.minutes,
      'completed_at': session.completedAt.toUtc().toIso8601String(),
    }, onConflict: 'id');
  }

  Future<int?> fetchDailyGoal(String userId) async {
    final row = await client.from('student_preferences').select('daily_goal_minutes').eq('user_id', userId).maybeSingle();
    return row == null ? null : (row['daily_goal_minutes'] as num).toInt();
  }

  Future<void> saveDailyGoal(String userId, int minutes) async {
    await client.from('student_preferences').upsert({
      'user_id': userId,
      'daily_goal_minutes': minutes,
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    }, onConflict: 'user_id');
  }

  Future<List<ResourceItem>> fetchResources() async {
    final rows = await client.from('app_resources').select().order('created_at', ascending: false);
    return rows.map((row) => ResourceItem.fromJson(Map<String, dynamic>.from(row as Map))).toList();
  }

  Future<void> upsertResource(ResourceItem resource) async {
    await client.from('app_resources').upsert({
      ...resource.toJson(),
      if (currentUserId != null) 'created_by': currentUserId,
    }, onConflict: 'id');
  }

  Future<void> deleteResource(String id) => client.from('app_resources').delete().eq('id', id);

  Future<List<Map<String, dynamic>>> fetchAdminAttempts() async {
    final rows = await client.from('student_test_attempts').select().order('completed_at', ascending: false).limit(200);
    return rows.map((row) => Map<String, dynamic>.from(row as Map)).toList();
  }

  Future<({Attempt attempt, PracticeTest test})> submitPracticeTest({
    required PracticeTest test,
    required Map<int, int> answers,
    required int durationSeconds,
  }) async {
    final response = await client.rpc('submit_practice_test', params: {
      'p_test_id': test.id,
      'p_answers': {for (final entry in answers.entries) '${entry.key}': entry.value},
      'p_duration_seconds': durationSeconds,
    });
    final result = Map<String, dynamic>.from(response as Map);
    final attempt = Attempt.fromJson(Map<String, dynamic>.from(result['attempt'] as Map));
    final questions = (result['questions'] as List<dynamic>).map((item) {
      final row = Map<String, dynamic>.from(item as Map);
      return Question(
        id: row['id'] as String,
        chapterId: row['chapter_id'] as String? ?? '',
        prompt: row['prompt'] as String,
        options: (row['options'] as List<dynamic>).map((option) => option as String).toList(growable: false),
        correctIndex: (row['correct_index'] as num).toInt(),
        explanation: row['explanation'] as String? ?? '',
        difficulty: row['difficulty'] as String? ?? 'Medium',
      );
    }).toList(growable: false);
    return (
      attempt: attempt,
      test: PracticeTest(
        id: test.id,
        title: test.title,
        subjectId: test.subjectId,
        subjectName: test.subjectName,
        programmeId: test.programmeId,
        durationMinutes: test.durationMinutes,
        questions: questions,
        isRemote: true,
      ),
    );
  }

  Future<Map<String, dynamic>> askAi({required String message, String? conversationId}) async {
    final response = await client.functions.invoke(
      'shikhar-ai',
      body: {'message': message, if (conversationId != null) 'conversation_id': conversationId},
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  String _cacheKey(String userId, String classId) => 'shikhar_curriculum_cache_v4_${userId}_$classId';

  List<Question> _questionsFromRows(List<Map<String, dynamic>> rows, {required String chapterId}) {
    final questions = <Question>[];
    for (final row in rows) {
      if (row['question_type'] != 'mcq') continue;
      final options = [row['option_a'], row['option_b'], row['option_c'], row['option_d']];
      if (options.any((option) => option == null)) continue;
      questions.add(Question(
        id: row['id'] as String,
        chapterId: chapterId,
        prompt: row['question_text'] as String,
        options: options.cast<String>(),
        correctIndex: -1,
        explanation: '',
        difficulty: 'Medium',
      ));
    }
    return questions;
  }

  List<CurriculumSubject> _mergeSubjects(List<CurriculumSubject> remote, List<CurriculumSubject> local) {
    final remoteByName = {for (final subject in remote) curriculumSubjectKey(subject.name): subject};
    final localByName = {for (final subject in local) curriculumSubjectKey(subject.name): subject};
    final names = <String>{...remoteByName.keys, ...localByName.keys};
    final merged = <CurriculumSubject>[];
    for (final name in names) {
      final remoteSubject = remoteByName[name];
      final localSubject = localByName[name];
      if (remoteSubject == null) {
        merged.add(localSubject!);
        continue;
      }
      if (localSubject == null) {
        merged.add(remoteSubject);
        continue;
      }
      merged.add(CurriculumSubject(
        id: remoteSubject.id,
        programmeId: remoteSubject.programmeId,
        name: remoteSubject.name,
        description: remoteSubject.description.isNotEmpty ? remoteSubject.description : localSubject.description,
        icon: localSubject.icon,
        color: localSubject.color,
        chapters: mergeCurriculumChapters(remoteSubject.chapters, localSubject.chapters),
        questions: localSubject.questions,
        isMock: localSubject.isMock,
        practiceTests: [
          ...localSubject.tests.map((test) => remapTestChapters(test, localSubject.chapters, remoteSubject.chapters)),
          ...remoteSubject.practiceTests,
        ],
      ));
    }
    return merged;
  }

  String _iconForSubject(String name) {
    final value = name.toLowerCase();
    if (value.contains('math')) return 'math';
    if (value.contains('science') || value.contains('physics') || value.contains('chemistry') || value.contains('biology')) return 'science';
    if (value.contains('history') || value.contains('social') || value.contains('geography') || value.contains('political')) return 'history';
    if (value.contains('english')) return 'english';
    if (value.contains('hindi')) return 'hindi';
    return 'book';
  }

  String _colorForSubject(String name) {
    final value = name.toLowerCase();
    if (value.contains('math')) return '#2563EB';
    if (value.contains('science') || value.contains('physics') || value.contains('chemistry') || value.contains('biology')) return '#0F766E';
    if (value.contains('history') || value.contains('social') || value.contains('geography') || value.contains('political')) return '#D97706';
    if (value.contains('english')) return '#7C3AED';
    if (value.contains('hindi')) return '#DB2777';
    return '#087F5B';
  }
}
