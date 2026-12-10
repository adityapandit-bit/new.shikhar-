import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

enum UserRole { student, teacher, admin }

UserRole userRoleFromString(String value) {
  switch (value) {
    case 'admin':
      return UserRole.admin;
    case 'teacher':
      return UserRole.teacher;
    default:
      return UserRole.student;
  }
}

String userRoleToString(UserRole role) {
  switch (role) {
    case UserRole.admin:
      return 'admin';
    case UserRole.teacher:
      return 'teacher';
    case UserRole.student:
      return 'student';
  }
}

enum ApprovalStatus { pending, approved, rejected }

ApprovalStatus approvalStatusFromString(String value) {
  switch (value) {
    case 'approved':
      return ApprovalStatus.approved;
    case 'rejected':
      return ApprovalStatus.rejected;
    default:
      return ApprovalStatus.pending;
  }
}

String approvalStatusToString(ApprovalStatus status) {
  switch (status) {
    case ApprovalStatus.approved:
      return 'approved';
    case ApprovalStatus.rejected:
      return 'rejected';
    case ApprovalStatus.pending:
      return 'pending';
  }
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.programmeId,
    this.classLevel,
    this.phone,
    this.assignedClassId,
    this.approvalStatus = ApprovalStatus.pending,
    this.approvalNote,
    this.isActive = false,
  });

  final String id;
  final String fullName;
  final String email;
  final UserRole role;
  final String? programmeId;
  final int? classLevel;
  final String? phone;
  final String? assignedClassId;
  final ApprovalStatus approvalStatus;
  final String? approvalNote;
  final bool isActive;

  bool get isAdmin => role == UserRole.admin;
  bool get isTeacher => role == UserRole.teacher;
  bool get isApproved => approvalStatus == ApprovalStatus.approved;
  bool get canAccessClass => role == UserRole.student && isApproved && isActive && assignedClassId != null;

  factory UserProfile.fromAccount(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      fullName: json['full_name'] as String? ?? 'Learner',
      email: json['email'] as String? ?? '',
      role: userRoleFromString(json['role'] as String? ?? 'student'),
      programmeId: json['programme_id'] as String?,
      classLevel: (json['class_level'] as num?)?.toInt(),
      phone: json['phone'] as String?,
      assignedClassId: json['assigned_class_id'] as String?,
      approvalStatus: approvalStatusFromString(json['approval_status'] as String? ?? 'pending'),
      approvalNote: json['approval_note'] as String?,
      isActive: json['is_active'] as bool? ?? false,
    );
  }

  factory UserProfile.fromProfileRow(Map<String, dynamic> json, {Map<String, dynamic>? assignedClass}) {
    return UserProfile(
      id: json['id'] as String,
      fullName: json['full_name'] as String? ?? 'Learner',
      email: json['email'] as String? ?? '',
      role: userRoleFromString(json['role'] as String? ?? 'student'),
      programmeId: assignedClass?['programme_id'] as String?,
      classLevel: int.tryParse((assignedClass?['programme_id'] as String? ?? '').split('-').last),
      phone: json['phone'] as String?,
      assignedClassId: json['assigned_class_id'] as String?,
      approvalStatus: approvalStatusFromString(json['approval_status'] as String? ?? 'pending'),
      approvalNote: json['approval_note'] as String?,
      isActive: json['is_active'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': fullName,
        'email': email,
        'role': userRoleToString(role),
        'programme_id': programmeId,
        'class_level': classLevel,
        'phone': phone,
        'assigned_class_id': assignedClassId,
        'approval_status': approvalStatusToString(approvalStatus),
        'approval_note': approvalNote,
        'is_active': isActive,
      };

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? programmeId,
    int? classLevel,
    String? assignedClassId,
    ApprovalStatus? approvalStatus,
    String? approvalNote,
    bool? isActive,
    bool clearProgramme = false,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email,
      role: role,
      programmeId: clearProgramme ? null : (programmeId ?? this.programmeId),
      classLevel: clearProgramme ? null : (classLevel ?? this.classLevel),
      phone: phone ?? this.phone,
      assignedClassId: assignedClassId ?? this.assignedClassId,
      approvalStatus: approvalStatus ?? this.approvalStatus,
      approvalNote: approvalNote ?? this.approvalNote,
      isActive: isActive ?? this.isActive,
    );
  }
}

class SessionController extends ChangeNotifier {
  SessionController({SupabaseClient? client}) : _client = client;

  static const _profileCacheKey = 'shikhar_supabase_profile_cache';
  static const _teacherProgrammeKeyPrefix = 'shikhar_teacher_programme_';

  final SupabaseClient? _client;
  StreamSubscription<AuthState>? _authSubscription;
  UserProfile? profile;
  bool isOffline = false;
  bool isBusy = false;
  bool isInitializing = false;
  bool emailConfirmationSent = false;
  bool isRecoveringPassword = false;
  String? error;

  bool get isAuthenticated => profile != null;

  SupabaseClient get _supabase => _client ?? Supabase.instance.client;
  GoTrueClient get _auth => _supabase.auth;

  Future<void> init() async {
    isInitializing = true;
    notifyListeners();
    await _restoreCachedProfile();
    try {
      final session = _auth.currentSession;
      if (session != null) {
        if (kIsWeb) {
          final fragment = Uri.base.fragment;
          isRecoveringPassword = fragment.contains('type=recovery');
        }
        await _loadProfile();
      } else {
        profile = null;
      }
      _authSubscription ??= _auth.onAuthStateChange.listen((state) async {
        switch (state.event) {
          case AuthChangeEvent.signedOut:
            profile = null;
            isOffline = false;
            isRecoveringPassword = false;
            error = null;
            notifyListeners();
            break;
          case AuthChangeEvent.passwordRecovery:
            isRecoveringPassword = true;
            notifyListeners();
            break;
          case AuthChangeEvent.signedIn:
          case AuthChangeEvent.userUpdated:
            try {
              await _loadProfile();
            } catch (_) {
              isOffline = profile != null;
              notifyListeners();
            }
            break;
          default:
            break;
        }
      });
    } catch (_) {
      isOffline = profile != null;
    } finally {
      isInitializing = false;
      notifyListeners();
    }
  }

  Future<bool> signIn(String email, String password) async {
    return _runAuth(() async {
      final response = await _auth.signInWithPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      if (response.session == null) {
        throw const _AuthException('Sign-in did not complete. Please try again.');
      }
      await _loadProfile();
    });
  }

  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    return _runAuth(() async {
      final response = await _auth.signUp(
        email: email.trim().toLowerCase(),
        password: password,
        data: {'full_name': fullName.trim()},
      );
      emailConfirmationSent = response.session == null;
      if (response.session != null) {
        await _loadProfile();
      } else {
        profile = null;
      }
    });
  }

  Future<bool> resendConfirmation(String email) async {
    return _runAuth(() async {
      await _auth.resend(type: OtpType.signup, email: email.trim().toLowerCase());
      emailConfirmationSent = true;
    });
  }

  Future<bool> sendPasswordResetEmail(String email) {
    final address = email.trim().toLowerCase();
    if (!address.contains('@') || !address.contains('.')) {
      error = 'Enter a valid email address.';
      return Future.value(false);
    }
    return _runAuth(() async {
      await _auth.resetPasswordForEmail(
        address,
        redirectTo: kIsWeb
            ? 'https://adityapandit-bit.github.io/new.shikhar-/'
            : 'shikhar://reset-password',
      );
    });
  }

  Future<bool> completePasswordRecovery(String newPassword) {
    return _runAuth(() async {
      await _auth.updateUser(UserAttributes(password: newPassword));
      await _auth.signOut();
      profile = null;
      isRecoveringPassword = false;
    });
  }

  Future<void> cancelPasswordRecovery() async {
    if (_auth.currentSession != null) await _auth.signOut();
    profile = null;
    isRecoveringPassword = false;
    error = null;
    notifyListeners();
  }

  Future<bool> refreshProfile() async {
    return _runAuth(() async {
      if (_auth.currentSession == null) {
        throw const _AuthException('Sign in again to refresh your access status.');
      }
      await _loadProfile();
    });
  }

  Future<void> signOut() async {
    isBusy = true;
    notifyListeners();
    try {
      if (_auth.currentSession != null) {
        await _auth.signOut();
      }
    } catch (_) {
      // Local sign-out still clears the cached identity when offline.
    } finally {
      profile = null;
      isOffline = false;
      isRecoveringPassword = false;
      isBusy = false;
      error = null;
      emailConfirmationSent = false;
      final preferences = await SharedPreferences.getInstance();
      await preferences.remove(_profileCacheKey);
      notifyListeners();
    }
  }

  Future<bool> updateDisplayName(String fullName) async {
    return _runAuth(() async {
      final name = fullName.trim();
      if (name.length < 2) throw const _AuthException('Enter your full name.');
      await _supabase.rpc('update_own_profile', params: {'p_full_name': name});
      await _loadProfile();
    });
  }

  Future<bool> changePassword({required String currentPassword, required String newPassword}) async {
    return _runAuth(() async {
      final current = profile;
      if (current == null) throw const _AuthException('Sign in first.');
      await _auth.signInWithPassword(email: current.email, password: currentPassword);
      await _auth.updateUser(UserAttributes(password: newPassword));
    });
  }

  // Teacher accounts are provisioned internally and may still choose a
  // programme. Student programme access always comes from admin assignment.
  Future<void> completeOnboarding({required String programmeId, int? classLevel}) async {
    final current = profile;
    if (current == null || !current.isTeacher) return;
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('$_teacherProgrammeKeyPrefix${current.id}', programmeId);
    profile = current.copyWith(programmeId: programmeId, classLevel: classLevel);
    await _cacheProfile(profile!);
    notifyListeners();
  }

  Future<void> clearProgramme() async {
    final current = profile;
    if (current == null || !current.isTeacher) return;
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove('$_teacherProgrammeKeyPrefix${current.id}');
    profile = current.copyWith(clearProgramme: true);
    await _cacheProfile(profile!);
    notifyListeners();
  }

  Future<void> _loadProfile() async {
    final userId = _auth.currentUser?.id;
    if (userId == null) {
      profile = null;
      notifyListeners();
      return;
    }
    final row = await _supabase.from('profiles').select().eq('id', userId).maybeSingle();
    if (row == null) throw const _AuthException('Your SHIKHAR profile is not available yet.');
    Map<String, dynamic>? assignedClass;
    final classId = row['assigned_class_id'] as String?;
    if (classId != null) {
      assignedClass = await _supabase.from('learning_classes').select('id,name,programme_id').eq('id', classId).maybeSingle();
    }
    var loadedProfile = UserProfile.fromProfileRow(row, assignedClass: assignedClass);
    if (loadedProfile.isTeacher) {
      final preferences = await SharedPreferences.getInstance();
      final teacherProgramme = preferences.getString('$_teacherProgrammeKeyPrefix${loadedProfile.id}');
      if (teacherProgramme != null) {
        loadedProfile = loadedProfile.copyWith(
          programmeId: teacherProgramme,
          classLevel: int.tryParse(teacherProgramme.split('-').last),
        );
      }
    }
    profile = loadedProfile;
    isOffline = false;
    error = null;
    await _cacheProfile(profile!);
    notifyListeners();
  }

  Future<void> _cacheProfile(UserProfile value) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_profileCacheKey, jsonEncode(value.toJson()));
  }

  Future<void> _restoreCachedProfile() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_profileCacheKey);
    if (raw == null) return;
    try {
      profile = UserProfile.fromAccount(jsonDecode(raw) as Map<String, dynamic>);
      isOffline = true;
    } catch (_) {
      await preferences.remove(_profileCacheKey);
    }
  }

  Future<bool> _runAuth(Future<void> Function() action) async {
    isBusy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on AuthException catch (exception) {
      error = exception.message;
      return false;
    } on _AuthException catch (exception) {
      error = exception.message;
      return false;
    } catch (_) {
      error = 'Could not complete that request. Check your connection and try again.';
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }
}

class _AuthException implements Exception {
  const _AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
