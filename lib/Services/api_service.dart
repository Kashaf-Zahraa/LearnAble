import 'dart:convert';
import 'dart:io' show Platform;

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  final int status;
  final String body;
  ApiException(this.status, this.body);

  /// Server ka saaf paigham (detail), warna generic.
  String get message {
    try {
      final data = jsonDecode(body);
      if (data is Map<String, dynamic> && data['detail'] is String) {
        return data['detail'] as String;
      }
    } catch (_) {}
    return 'Request failed ($status).';
  }

  @override
  String toString() => 'ApiException($status): $body';
}

class ApiService {
  /// Android emulator se laptop ko 10.0.2.2 kehte hain.
  /// Real phone par ye laptop ka IP hoga, jaise http://192.168.1.5:8000
  static String get baseUrl {
    if (!kIsWeb && Platform.isAndroid) return 'http://10.0.2.2:8000';
    return 'http://127.0.0.1:8000';
  }

  /// Is Firebase user ko backend mein register kiya ja chuka hai ya nahi
  static String? _syncedUid;

  /// Sign up/login screen yahan role rakhti hai. Agar sync pehli dafa
  /// fail ho jaye to dobara try hone par yehi role istemal hoga.
  static String pendingRole = 'learner';

  /// Logout par call karein
  static void reset() {
    _syncedUid = null;
    pendingRole = 'learner';
  }

  static Future<Map<String, String>> _headers() async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<dynamic> _request(
      String method,
      String path, [
        Object? body,
      ]) async {
    final uri = Uri.parse('$baseUrl$path');
    final headers = await _headers();
    final encoded = body == null ? null : jsonEncode(body);
    late http.Response res;
    if (method == 'GET') {
      res = await http.get(uri, headers: headers);
    } else if (method == 'PUT') {
      res = await http.put(uri, headers: headers, body: encoded);
    } else {
      res = await http.post(uri, headers: headers, body: encoded);
    }
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return jsonDecode(res.body);
    }
    throw ApiException(res.statusCode, res.body);
  }

  /// Backend mein user ek dafa register karta hai (khud ba khud hota hai).
  static Future<void> _ensureSynced() async {
    final u = FirebaseAuth.instance.currentUser;
    if (u == null || _syncedUid == u.uid) return;
    final dn = u.displayName?.trim() ?? '';
    final name = dn.isNotEmpty ? dn : (u.email ?? 'Learner').split('@').first;
    await _request('POST', '/users/sync', {'name': name, 'role': pendingRole});
    _syncedUid = u.uid;
  }

  static Future<dynamic> _send(
      String method,
      String path, [
        Object? body,
      ]) async {
    await _ensureSynced();
    return _request(method, path, body);
  }

  /// Sign up / login ke foran baad call hota hai.
  /// Server user ka asli role wapas deta hai (existing user ka purana role).
  /// Jawab: {id, name, email, role}
  static Future<Map<String, dynamic>> syncUser(
      String name, {
        String role = 'learner',
      }) async {
    pendingRole = role;
    final r = await _request('POST', '/users/sync', {'name': name, 'role': role});
    _syncedUid = FirebaseAuth.instance.currentUser?.uid;
    return Map<String, dynamic>.from(r);
  }

  /// Server par is Firebase user ka role. Register nahi ho to ApiException
  /// (401/403/404). Ye call user ko register NAHI karti.
  static Future<Map<String, dynamic>> getMe() async =>
      Map<String, dynamic>.from(await _request('GET', '/users/me'));

  static Future<Map<String, dynamic>> getProfile() async =>
      Map<String, dynamic>.from(await _send('GET', '/learners/me/profile'));

  static Future<void> saveProfile(Map<String, dynamic> data) =>
      _send('PUT', '/learners/me/profile', data);

  static Future<Map<String, dynamic>> getPreferences() async =>
      Map<String, dynamic>.from(await _send('GET', '/learners/me/preferences'));

  static Future<void> savePreferences(Map<String, dynamic> data) =>
      _send('PUT', '/learners/me/preferences', data);

  static Future<List<String>> getSubjects() async {
    final r = await _send('GET', '/learners/me/subjects');
    return List<String>.from(r['subjects'] as List);
  }

  static Future<void> saveSubjects(List<String> ids) =>
      _send('PUT', '/learners/me/subjects', {'subjects': ids});

  // ============================================================
  // QUIZ (Emaan/Wasara ka hissa, ab Firebase token ke saath)
  // Learner ki ID server token se pehchanta hai, app se nahi bhejni.
  // ============================================================

  static Future<List<Map<String, dynamic>>> getQuizQuestions(
      String subjectName,
      ) async {
    final r = await _send(
      'GET',
      '/quiz/questions?subject_name=${Uri.encodeQueryComponent(subjectName)}',
    );
    return List<Map<String, dynamic>>.from(r['questions'] as List);
  }

  static Future<Map<String, dynamic>> submitQuizAnswer({
    required String questionId,
    required String selectedAnswer,
    required int responseTimeSeconds,
  }) async {
    final r = await _send('POST', '/quiz/submit', {
      'question_id': questionId,
      'selected_answer': selectedAnswer,
      'response_time_seconds': responseTimeSeconds,
    });
    return Map<String, dynamic>.from(r);
  }
}
