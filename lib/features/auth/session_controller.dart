import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.role,
    this.programmeId,
    this.classLevel,
  });

  final String id;
  final String fullName;
  final String email;
  final UserRole role;
  final String? programmeId;
  final int? classLevel;

  bool get isAdmin => role == UserRole.admin;
  bool get isTeacher => role == UserRole.teacher;

  factory UserProfile.fromAccount(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      fullName: json['full_name'] as String? ?? 'Learner',
      email: json['email'] as String? ?? '',
      role: userRoleFromString(json['role'] as String? ?? 'student'),
      programmeId: json['programme_id'] as String?,
      classLevel: (json['class_level'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toAccount({String? passwordSalt, String? passwordHash}) => {
        'id': id,
        'full_name': fullName,
        'email': email,
        'role': userRoleToString(role),
        'programme_id': programmeId,
        'class_level': classLevel,
        if (passwordSalt != null) 'password_salt': passwordSalt,
        if (passwordHash != null) 'password_hash': passwordHash,
      };

  UserProfile copyWith({String? programmeId, int? classLevel}) {
    return UserProfile(
      id: id,
      fullName: fullName,
      email: email,
      role: role,
      programmeId: programmeId ?? this.programmeId,
      classLevel: classLevel ?? this.classLevel,
    );
  }
}

class SessionController extends ChangeNotifier {
  UserProfile? profile;
  bool isOffline = false;
  bool isBusy = false;
  String? error;

  Map<String, dynamic> _accounts = {};
  static const _accountsKey = 'shikhar_local_accounts';
  static const _currentUserKey = 'shikhar_current_user';

  bool get isAuthenticated => profile != null;

  Future<void> init() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_accountsKey);
    if (raw != null) {
      _accounts = Map<String, dynamic>.from(jsonDecode(raw) as Map);
    }
    final currentUserId = preferences.getString(_currentUserKey);
    if (currentUserId == null) return;
    for (final entry in _accounts.entries) {
      final account = Map<String, dynamic>.from(entry.value as Map);
      if (account['id'] == currentUserId) {
        profile = UserProfile.fromAccount(account);
        notifyListeners();
        return;
      }
    }
  }

  Future<bool> signIn(String email, String password) async {
    return _runAuth(() async {
      final normalizedEmail = email.trim().toLowerCase();
      final account = _findAccount(normalizedEmail);
      if (account == null) {
        throw const _AuthException('No local account found for this email. Create one first.');
      }
      final expectedHash = account['password_hash'] as String? ?? '';
      final salt = account['password_salt'] as String? ?? '';
      if (_hashPassword(password, salt) != expectedHash) {
        throw const _AuthException('That email and password do not match.');
      }
      profile = UserProfile.fromAccount(account);
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_currentUserKey, profile!.id);
    });
  }

  Future<bool> signUp({
    required String fullName,
    required String email,
    required String password,
    required UserRole role,
  }) async {
    return _runAuth(() async {
      final normalizedEmail = email.trim().toLowerCase();
      if (_findAccount(normalizedEmail) != null) {
        throw const _AuthException('A local account already exists for this email.');
      }
      final random = Random.secure();
      final saltBytes = List<int>.generate(16, (_) => random.nextInt(256));
      final salt = base64Encode(saltBytes);
      final id = DateTime.now().microsecondsSinceEpoch.toString();
      final account = UserProfile(
        id: id,
        fullName: fullName.trim(),
        email: normalizedEmail,
        role: role,
      ).toAccount(passwordSalt: salt, passwordHash: _hashPassword(password, salt));
      _accounts[normalizedEmail] = account;
      await _saveAccounts();
      profile = UserProfile.fromAccount(account);
      final preferences = await SharedPreferences.getInstance();
      await preferences.setString(_currentUserKey, id);
    });
  }

  Future<bool> continueOffline() async {
    isOffline = true;
    error = null;
    profile = const UserProfile(
      id: 'offline-demo',
      fullName: 'Explorer',
      email: 'offline@shikhar.local',
      role: UserRole.student,
    );
    notifyListeners();
    return true;
  }

  Future<void> clearProgramme() async {
    if (profile == null) return;
    profile = UserProfile(
      id: profile!.id,
      fullName: profile!.fullName,
      email: profile!.email,
      role: profile!.role,
    );
    notifyListeners();
    if (!isOffline) {
      final existing = _findAccount(profile!.email) ?? {};
      _accounts[profile!.email] = {...existing, ...profile!.toAccount()};
      await _saveAccounts();
    }
  }

  Future<void> completeOnboarding({required String programmeId, int? classLevel}) async {
    if (profile == null) return;
    final updated = profile!.copyWith(programmeId: programmeId, classLevel: classLevel);
    profile = updated;
    notifyListeners();
    if (!isOffline) {
      final existing = _findAccount(updated.email) ?? {};
      _accounts[updated.email] = {
        ...existing,
        ...updated.toAccount(),
      };
      await _saveAccounts();
    }
  }

  Future<void> updateDisplayName(String fullName) async {
    if (profile == null) return;
    final updated = UserProfile(
      id: profile!.id,
      fullName: fullName.trim(),
      email: profile!.email,
      role: profile!.role,
      programmeId: profile!.programmeId,
      classLevel: profile!.classLevel,
    );
    profile = updated;
    notifyListeners();
    if (!isOffline) {
      final existing = _findAccount(updated.email) ?? {};
      _accounts[updated.email] = {...existing, ...updated.toAccount()};
      await _saveAccounts();
    }
  }

  Future<bool> changePassword({required String currentPassword, required String newPassword}) async {
    return _runAuth(() async {
      if (profile == null || isOffline) {
        throw const _AuthException('Demo profiles do not have a password.');
      }
      final account = _findAccount(profile!.email);
      if (account == null) throw const _AuthException('Local account not found.');
      final salt = account['password_salt'] as String? ?? '';
      final expectedHash = account['password_hash'] as String? ?? '';
      if (_hashPassword(currentPassword, salt) != expectedHash) {
        throw const _AuthException('Your current password is incorrect.');
      }
      final random = Random.secure();
      final newSalt = base64Encode(List<int>.generate(16, (_) => random.nextInt(256)));
      _accounts[profile!.email] = {
        ...account,
        'password_salt': newSalt,
        'password_hash': _hashPassword(newPassword, newSalt),
      };
      await _saveAccounts();
    });
  }

  Future<void> signOut() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.remove(_currentUserKey);
    profile = null;
    isOffline = false;
    error = null;
    notifyListeners();
  }

  Future<void> _saveAccounts() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(_accountsKey, jsonEncode(_accounts));
  }

  Map<String, dynamic>? _findAccount(String email) {
    final value = _accounts[email];
    return value == null ? null : Map<String, dynamic>.from(value as Map);
  }

  String _hashPassword(String password, String salt) {
    return sha256.convert(utf8.encode('$salt:$password')).toString();
  }

  Future<bool> _runAuth(Future<void> Function() action) async {
    isBusy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } catch (exception) {
      error = exception is _AuthException ? exception.message : 'Could not complete that request. Please try again.';
      return false;
    } finally {
      isBusy = false;
      notifyListeners();
    }
  }
}

class _AuthException implements Exception {
  const _AuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
