import 'package:flutter/foundation.dart';

import 'curriculum_models.dart';
import 'curriculum_repository.dart';

class CurriculumController extends ChangeNotifier {
  CurriculumController({CurriculumRepository? repository})
      : _repository = repository ?? CurriculumRepository();

  final CurriculumRepository _repository;
  CurriculumManifest? manifest;
  CurriculumProgramme? programme;
  bool isLoading = false;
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

  Future<void> selectProgramme(String programmeId) async {
    isLoading = true;
    error = null;
    notifyListeners();
    try {
      programme = await _repository.loadProgramme(programmeId);
    } catch (exception) {
      programme = null;
      error = 'Could not open this programme. $exception';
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
