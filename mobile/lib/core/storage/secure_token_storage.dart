import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'app_database.dart';

class SecureTokenStorage {
  SecureTokenStorage({
    FlutterSecureStorage? storage,
    this.fallbackDb,
  }) : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;
  final AppDatabase? fallbackDb;

  static const _tokenKey = 'cinetrack_sanctum_token';
  static const _userKey = 'cinetrack_cached_user';

  Future<void> saveToken(String token) async {
    try {
      await _storage.write(key: _tokenKey, value: token);
    } on PlatformException {
      await fallbackDb?.setMeta(_tokenKey, token);
    }
  }

  Future<String?> readToken() async {
    try {
      final token = await _storage.read(key: _tokenKey);
      if (token != null && token.isNotEmpty) return token;
    } on PlatformException {
      // Fall back to local app_meta on unsigned macOS debug builds
    }
    return fallbackDb?.getMeta(_tokenKey);
  }

  Future<void> saveUserJson(Map<String, dynamic> userJson) async {
    final encoded = jsonEncode(userJson);
    try {
      await _storage.write(key: _userKey, value: encoded);
    } on PlatformException {
      await fallbackDb?.setMeta(_userKey, encoded);
    }
  }

  Future<Map<String, dynamic>?> readUserJson() async {
    String? raw;
    try {
      raw = await _storage.read(key: _userKey);
    } on PlatformException {
      // Fall back to local app_meta on unsigned macOS debug builds
    }
    raw ??= await fallbackDb?.getMeta(_userKey);
    if (raw == null || raw.isEmpty) return null;
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  Future<void> clearAll() async {
    try {
      await _storage.delete(key: _tokenKey);
      await _storage.delete(key: _userKey);
    } on PlatformException {
      // Ignore keychain delete errors on unsigned macOS debug builds
    }
    if (fallbackDb != null) {
      final db = await fallbackDb!.database;
      await db.delete(
        'app_meta',
        where: 'key IN (?, ?)',
        whereArgs: [_tokenKey, _userKey],
      );
    }
  }
}
