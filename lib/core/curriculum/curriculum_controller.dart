import 'package:flutter/foundation.dart';

import '../supabase/supabase_repository.dart';
import 'curriculum_models.dart';
import 'curriculum_repository.dart';

class CurriculumController extends ChangeNotifier {
  CurriculumController({CurriculumRepository? repository, SupabaseRepository? supabaseRepository})
      : _repository = repository ?? CurriculumRepository(),
        _supabaseRepository = supabaseRepository ?? SupabaseRepository(localCurriculum: repository ?? CurriculumRepository());

  final CurriculumRepository _repository;
  final SupabaseRepository _supabaseRepository;
  CurriculumManifest? manifest;
  CurriculumProgramme? programme;
  String? assignedClassId;
  bool isLoading = false;
  bool isOffline = false;
  String? error;

  Future<void> loadManifest() async {
    try {
      manifest = await _repository.loadManifest();
      error = null;
      notifyListeners();
    } catch (exception) {
      error = 'Could not load the curriculum. $exception';
      notifyListeners();
    }
  }

  Future<void> selectProgramme(String programmeId, {String? classId, String? userId}) async {
    isLoading = true;
    isOffline = false;
    error = null;
    notifyListeners();
    try {
      if (classId != null && userId != null) {
        try {
          programme = await _supabaseRepository.loadProgramme(programmeId: programmeId, classId: classId);
          await _supabaseRepository.cacheProgramme(userId: userId, classId: classId, programme: programme!);
        } catch (_) {
          final cached = await _supabaseRepository.loadCachedProgramme(userId: userId, classId: classId);
          if (cached == null) rethrow;
          programme = cached;
          isOffline = true;
        }
      } else {
        programme = await _repository.loadProgramme(programmeId);
      }
      assignedClassId = classId;
    } catch (exception) {
      programme = null;
      error = 'Could not open this class. Check your connection and try again.';
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  CurriculumSubject? subject(String id) {
    for (final subject in programme?.subjects ?? const <CurriculumSubject>[]) {
      if (subject.id == id) return subject;
    }
    return null;
  }

  PracticeTest? test(String id) {
    for (final subject in programme?.subjects ?? const <CurriculumSubject>[]) {
      for (final test in subject.tests) {
        if (test.id == id) return test;
      }
    }
    return null;
  }
}
