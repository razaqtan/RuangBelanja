import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/auth_user.dart';

class AuthService {
  AuthService({Future<SharedPreferences> Function()? prefsProvider})
    : _prefsProvider = prefsProvider ?? SharedPreferences.getInstance;

  static const String currentUserKey = 'current_auth_user_v1';
  static const String registeredUsersKey = 'registered_users_v1';

  static const String demoEmail = 'mahsa@ruangbelanja.id';
  static const String demoPassword = '123456';

  static final AuthUser _demoUser = const AuthUser(
    id: 'user-demo-1',
    name: 'Mahsa Muhammad',
    email: demoEmail,
    phone: '081234567890',
    address: 'Jl. Gajayana No. 50, Lowokwaru, Malang',
  );

  final Future<SharedPreferences> Function() _prefsProvider;

  Future<AuthUser?> loadCurrentUser() async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(currentUserKey);
    if (raw == null || raw.trim().isEmpty) return null;

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return null;
      return AuthUser.fromJson(Map<String, dynamic>.from(decoded));
    } catch (_) {
      return null;
    }
  }

  Future<AuthUser> login({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedPassword = password.trim();

    if (normalizedEmail.isEmpty || !normalizedEmail.contains('@')) {
      throw const FormatException('Masukkan alamat email yang valid.');
    }
    if (normalizedPassword.length < 6) {
      throw const FormatException('Kata sandi minimal 6 karakter.');
    }

    final records = await _loadUserRecords();
    final match = records.cast<Map<String, dynamic>?>().firstWhere(
      (item) => (item?['email'] as String?)?.toLowerCase() == normalizedEmail,
      orElse: () => null,
    );

    if (match == null) {
      throw const FormatException(
        'Akun tidak ditemukan. Silakan daftar atau gunakan akun demo.',
      );
    }

    if ((match['password'] as String?) != normalizedPassword) {
      throw const FormatException('Kata sandi salah. Coba periksa kembali.');
    }

    final user = AuthUser.fromJson(match);
    await _saveCurrentUser(user);
    return user;
  }

  Future<AuthUser> register({
    required String name,
    required String email,
    required String password,
    String phone = '',
    String address = '',
  }) async {
    final normalizedName = name.trim();
    final normalizedEmail = email.trim().toLowerCase();
    final normalizedPassword = password.trim();

    if (normalizedName.length < 2) {
      throw const FormatException('Nama lengkap minimal 2 karakter.');
    }
    if (normalizedEmail.isEmpty || !normalizedEmail.contains('@')) {
      throw const FormatException('Masukkan alamat email yang valid.');
    }
    if (normalizedPassword.length < 6) {
      throw const FormatException('Kata sandi minimal 6 karakter.');
    }

    final records = await _loadUserRecords();
    final alreadyExists = records.any(
      (item) => (item['email'] as String?)?.toLowerCase() == normalizedEmail,
    );
    if (alreadyExists) {
      throw const FormatException(
        'Email sudah terdaftar. Silakan masuk dengan akun tersebut.',
      );
    }

    final newUser = AuthUser(
      id: 'user-${DateTime.now().microsecondsSinceEpoch}',
      name: normalizedName,
      email: normalizedEmail,
      phone: phone.trim(),
      address: address.trim(),
    );

    final updatedRecords = [
      ...records,
      {...newUser.toJson(), 'password': normalizedPassword},
    ];
    await _saveUserRecords(updatedRecords);
    await _saveCurrentUser(newUser);
    return newUser;
  }

  Future<AuthUser> updateProfile(AuthUser updatedUser) async {
    final records = await _loadUserRecords();
    final updatedRecords = records.map((record) {
      if (record['id'] == updatedUser.id) {
        return {...record, ...updatedUser.toJson()};
      }
      return record;
    }).toList();
    await _saveUserRecords(updatedRecords);
    await _saveCurrentUser(updatedUser);
    return updatedUser;
  }

  Future<void> logout() async {
    final prefs = await _prefsProvider();
    await prefs.remove(currentUserKey);
  }

  Future<List<Map<String, dynamic>>> _loadUserRecords() async {
    final prefs = await _prefsProvider();
    final raw = prefs.getString(registeredUsersKey);
    if (raw == null || raw.trim().isEmpty) {
      return [
        {..._demoUser.toJson(), 'password': demoPassword},
      ];
    }

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        return [
          {..._demoUser.toJson(), 'password': demoPassword},
        ];
      }
      final list = decoded
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      final hasDemo = list.any((item) => item['email'] == demoEmail);
      if (!hasDemo) {
        list.insert(0, {..._demoUser.toJson(), 'password': demoPassword});
      }
      return list;
    } catch (_) {
      return [
        {..._demoUser.toJson(), 'password': demoPassword},
      ];
    }
  }

  Future<void> _saveUserRecords(List<Map<String, dynamic>> records) async {
    final prefs = await _prefsProvider();
    await prefs.setString(registeredUsersKey, jsonEncode(records));
  }

  Future<void> _saveCurrentUser(AuthUser user) async {
    final prefs = await _prefsProvider();
    await prefs.setString(currentUserKey, jsonEncode(user.toJson()));
  }
}

