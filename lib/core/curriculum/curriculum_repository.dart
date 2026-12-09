import 'dart:convert';

import 'package:flutter/services.dart';

import 'curriculum_models.dart';

class CurriculumRepository {
  CurriculumRepository({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  CurriculumManifest? _manifest;

  Future<CurriculumManifest> loadManifest() async {
    if (_manifest != null) return _manifest!;
    final raw = await _bundle.loadString('assets/curriculum/index.json');
    _manifest = CurriculumManifest.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    return _manifest!;
  }

  Future<CurriculumProgramme> loadProgramme(String programmeId) async {
    final manifest = await loadManifest();
    final definition = manifest.programme(programmeId);
    if (definition == null) {
      throw ArgumentError('Programme "$programmeId" is not available.');
    }

    final subjects = <CurriculumSubject>[];
    for (final path in definition.packs) {
      final raw = await _bundle.loadString(path);
      final subject = CurriculumSubject.fromJson(jsonDecode(raw) as Map<String, dynamic>);
      if (subject.programmeId != programmeId) {
        throw StateError('Programme isolation violation in pack $path');
      }
      subjects.add(subject);
    }
    return CurriculumProgramme(definition: definition, subjects: subjects);
  }
}
