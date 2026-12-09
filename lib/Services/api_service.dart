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

class ChatStreamException implements Exception {
  final String message;

  ChatStreamException(this.message);

  @override
  String toString() => message;
}

class ApiService {
  /// Android emulator se laptop ko 10.0.2.2 kehte hain.
  /// Real phone par ye laptop ka IP hoga.
  static String get baseUrl {
    const customUrl = String.fromEnvironment('API_BASE_URL');

    if (customUrl.isNotEmpty) return customUrl;

    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:8000';
    }

    return 'http://127.0.0.1:8000';
  }

  /// Is Firebase user ko backend mein register kiya ja chuka hai ya nahi.
  static String? _syncedUid;

  /// Sign up/login screen yahan role rakhti hai. Agar sync pehli dafa
  /// fail ho jaye to dobara try hone par yehi role istemal hoga.
  static String pendingRole = 'learner';

  /// Logout par call karein.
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

  /// Backend mein user ek dafa register karta hai.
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
  /// Server user ka asli role wapas deta hai.
  /// Jawab: {id, name, email, role}
  static Future<Map<String, dynamic>> syncUser(
    String name, {
    String role = 'learner',
  }) async {
    pendingRole = role;

    final r = await _request('POST', '/users/sync', {
      'name': name,
      'role': role,
    });

    _syncedUid = FirebaseAuth.instance.currentUser?.uid;

    return Map<String, dynamic>.from(r);
  }

  /// Server par is Firebase user ka role.
  /// Register nahi ho to ApiException (401/403/404).
  /// Ye call user ko register NAHI karti.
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

  /// Subject ids that have content for the learner's own grade.
  static Future<List<String>> getAvailableSubjects() async {
    final r = await _send('GET', '/learners/me/available-subjects');

    return [
      for (final s in r['subjects'] as List)
        (s as Map<String, dynamic>)['subject_id'] as String,
    ];
  }

  // ============================================================
  // QUIZ (Emaan/Wasara ka hissa, ab Firebase token ke saath)
  // Learner ki ID server token se pehchanta hai, app se nahi bhejni.
  // ============================================================

  static Future<List<Map<String, dynamic>>> getQuizQuestions(
    String subjectName, {
    String? lessonId,
  }) async {
    final queryParameters = {
      'subject_name': subjectName,
      'lesson_id': ?lessonId,
    };

    final query = Uri(queryParameters: queryParameters).query;

    final r = await _send('GET', '/quiz/questions?$query');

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

  // ============================================================
  // LEARNING CONTENT
  // ============================================================

  static Future<List<Map<String, dynamic>>> getSubjectChapters(
    String subjectId,
  ) async {
    final r = await _send('GET', '/subjects/$subjectId/chapters');

    return List<Map<String, dynamic>>.from(r['chapters'] as List);
  }

  static Future<List<Map<String, dynamic>>> getChapterLessons(
    String chapterId,
  ) async {
    final r = await _send('GET', '/chapters/$chapterId/lessons');

    return List<Map<String, dynamic>>.from(r['lessons'] as List);
  }

  static Future<Map<String, dynamic>> getLesson(String lessonId) async {
    final r = await _send('GET', '/lessons/$lessonId');

    return Map<String, dynamic>.from(r);
  }

  // ============================================================
  // LEARNER PROGRESS AND DASHBOARD STATISTICS
  // ============================================================

  static Future<Map<String, dynamic>> getDashboardStats() async {
    final r = await _send('GET', '/learners/me/dashboard-stats');

    return Map<String, dynamic>.from(r);
  }

  static Future<Map<String, dynamic>> completeLesson(String lessonId) async {
    final r = await _send('POST', '/lessons/$lessonId/complete');

    return Map<String, dynamic>.from(r);
  }

  // ============================================================
  // PARENT / TEACHER DASHBOARDS
  // ============================================================

  static Future<Map<String, dynamic>> getDashboardOverview() async =>
      Map<String, dynamic>.from(await _send('GET', '/dashboard/overview'));

  static Future<Map<String, dynamic>> createLearnerInvite({
    int expiresInHours = 48,
  }) async => Map<String, dynamic>.from(
    await _send('POST', '/dashboard/invites', {
      'expires_in_hours': expiresInHours,
    }),
  );

  // Called from the learner account after adding a code-entry screen.
  static Future<Map<String, dynamic>> redeemLearnerInvite(String code) async =>
      Map<String, dynamic>.from(
        await _send('POST', '/dashboard/redeem-invite', {'code': code.trim()}),
      );

  // ============================================================
  // AI TUTOR — NON-STREAMING
  // ============================================================

  /// Existing complete-response endpoint.
  /// Retained for backward compatibility.
  static Future<Map<String, dynamic>> sendChatMessage({
    required String lessonId,
    required String question,
    String? chatId,
  }) async {
    final r = await _send('POST', '/ai/chat', {
      'lesson_id': lessonId,
      'question': question,
      'chat_id': ?chatId,
    });

    return Map<String, dynamic>.from(r);
  }

  // ============================================================
  // AI TUTOR — REAL-TIME STREAMING
  // ============================================================

  /// Receives status, token and done events from the streaming API.
  /// Throws an exception if generation fails or is interrupted.
  static Stream<Map<String, dynamic>> streamChatMessage({
    required String lessonId,
    required String question,
    String? chatId,
  }) async* {
    await _ensureSynced();

    final client = http.Client();

    try {
      final request = http.Request(
        'POST',
        Uri.parse('$baseUrl/ai/chat/stream'),
      );

      // Attach Firebase authentication headers.
      request.headers.addAll(await _headers());

      request.headers['Accept'] = 'application/x-ndjson';

      // Send lesson, question and optional conversation ID.
      request.body = jsonEncode({
        'lesson_id': lessonId,
        'question': question,
        'chat_id': chatId,
      });

      // Open the streamed HTTP response.
      final response = await client.send(request);

      // Handle HTTP errors before processing stream events.
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final body = await response.stream.bytesToString();

        throw ApiException(response.statusCode, body);
      }

      bool completed = false;

      // Decode UTF-8 bytes and split complete NDJSON lines.
      final lines = response.stream
          .transform(utf8.decoder)
          .transform(const LineSplitter());

      // Process events as they arrive from the backend.
      await for (final line in lines) {
        if (line.trim().isEmpty) continue;

        final decoded = jsonDecode(line);

        if (decoded is! Map<String, dynamic>) {
          throw ChatStreamException('Invalid response from AI Tutor.');
        }

        final event = decoded;

        // Handle server-side streaming errors.
        if (event['type'] == 'error') {
          throw ChatStreamException(
            event['message']?.toString() ??
                'AI Tutor is temporarily unavailable.',
          );
        }

        // The done event confirms successful generation
        // and database persistence.
        if (event['type'] == 'done') {
          completed = true;

          yield event;

          break;
        }

        // Forward status and token events to the UI.
        yield event;
      }

      // A closed connection without a done event is incomplete.
      if (!completed) {
        throw ChatStreamException(
          'The response was interrupted. Please try again.',
        );
      }
    } finally {
      // Release the HTTP connection.
      client.close();
    }
  }

  // ============================================================
  // AI TUTOR — CONVERSATION HISTORY
  // ============================================================

  static Future<List<Map<String, dynamic>>> getLessonChats(
    String lessonId,
  ) async {
    final r = await _send('GET', '/lessons/$lessonId/chats');

    return List<Map<String, dynamic>>.from(r['chats'] as List);
  }

  static Future<List<Map<String, dynamic>>> getChatMessages(
    String chatId,
  ) async {
    final r = await _send('GET', '/ai/chats/$chatId/messages');

    return List<Map<String, dynamic>>.from(r['messages'] as List);
  }
}
