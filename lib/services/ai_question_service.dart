import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import '../models/interview_models.dart';

class AIQuestionService {
  static const String _baseUrl =
      String.fromEnvironment('API_BASE_URL', defaultValue: 'http://localhost:4000/api');

  static Uri _uri(String path) => Uri.parse('$_baseUrl$path');

  static Future<Map<String, String>> _authorizedHeaders() async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken(true);
    final headers = {'Content-Type': 'application/json'};
    if (token != null) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  static void _handleErrorResponse(http.Response response) {
    if (response.statusCode == 401) {
      throw Exception('Session expired. Please sign in again.');
    }
    if (response.statusCode >= 400) {
      throw Exception(
        'Request failed (${response.statusCode}): ${response.body.isNotEmpty ? response.body : 'Unknown error'}',
      );
    }
  }

  static Future<List<Question>> generateQuestions(InterviewConfig config, {int count = 5}) async {
    final response = await http.post(
      _uri('/ai/generate-questions'),
      headers: await _authorizedHeaders(),
      body: jsonEncode({
        'job_role': config.jobRole,
        'interview_type': config.interviewType.displayName,
        'difficulty_level': config.difficultyLevel.displayName,
        'count': count,
      }),
    );
    _handleErrorResponse(response);

    final data = jsonDecode(response.body);
    final questions = <Question>[];
    for (final questionData in data['questions']) {
      questions.add(Question(
        id: questionData['id'],
        questionText: questionData['question_text'],
        options: List<String>.from(questionData['options'] ?? const []),
        correctAnswer: questionData['correct_answer'] ?? '',
        explanation: questionData['explanation'] ?? '',
        jobRole: _parseJobRole(questionData['job_role'] ?? config.jobRole),
        interviewType: _parseInterviewType(questionData['interview_type'] ?? config.interviewType.displayName),
        difficultyLevel: _parseDifficultyLevel(questionData['difficulty_level'] ?? config.difficultyLevel.displayName),
      ));
    }
    return questions;
  }
  
  // Generate a follow-up question based on user's previous answer
  static Future<Question> generateFollowUpQuestion({
    required String previousQuestion,
    required String userAnswer,
    required JobRole jobRole,
    required InterviewType interviewType,
    required DifficultyLevel difficultyLevel,
  }) async {
    final response = await http.post(
      _uri('/ai/generate-followup'),
      headers: await _authorizedHeaders(),
      body: jsonEncode({
        'previous_question': previousQuestion,
        'user_answer': userAnswer,
        'job_role': jobRole.displayName,
        'interview_type': interviewType.displayName,
        'difficulty_level': difficultyLevel.displayName,
      }),
    );
    _handleErrorResponse(response);

    final data = jsonDecode(response.body);
    return Question(
      id: data['id'],
      questionText: data['question_text'],
      options: List<String>.from(data['options'] ?? const []),
      correctAnswer: data['correct_answer'] ?? '',
      explanation: data['explanation'] ?? '',
      jobRole: _parseJobRole(data['job_role'] ?? jobRole.displayName),
      interviewType: _parseInterviewType(data['interview_type'] ?? interviewType.displayName),
      difficultyLevel: _parseDifficultyLevel(data['difficulty_level'] ?? difficultyLevel.displayName),
    );
  }

  // Evaluate user answer with AI
  static Future<Map<String, dynamic>> evaluateAnswer({
    required String question,
    required String userAnswer,
    required JobRole jobRole,
    InterviewType? interviewType,
    DifficultyLevel? difficultyLevel,
  }) async {
    final response = await http.post(
      _uri('/ai/evaluate-answer'),
      headers: await _authorizedHeaders(),
      body: jsonEncode({
        'question': question,
        'user_answer': userAnswer,
        'job_role': jobRole.displayName,
        'interview_type': interviewType?.displayName,
        'difficulty_level': difficultyLevel?.displayName,
      }),
    );
    _handleErrorResponse(response);

    return jsonDecode(response.body);
  }
  
  // Save attempt for progress tracking
  static Future<void> saveAttempt({
    required String question,
    required String answer,
    required double score,
    required String feedback,
    required JobRole jobRole,
    required InterviewType interviewType,
    required DifficultyLevel difficultyLevel,
  }) async {
    try {
      await http.post(
        _uri('/progress/save-attempt'),
        headers: await _authorizedHeaders(),
        body: jsonEncode({
          'question': question,
          'answer': answer,
          'score': score,
          'feedback': feedback,
          'job_role': jobRole.displayName,
          'interview_type': interviewType.displayName,
          'difficulty_level': difficultyLevel.displayName,
        }),
      );
    } catch (e) {
      // Silent fail for progress tracking
      print('Failed to save progress: $e');
    }
  }

  // Get user progress
  static Future<Map<String, dynamic>> getProgress() async {
    final response = await http.get(
      _uri('/progress'),
      headers: await _authorizedHeaders(),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    _handleErrorResponse(response);
    return {};
  }

  // English learning analysis
  static Future<Map<String, dynamic>> analyzeEnglish({
    required String text,
  }) async {
    final response = await http.post(
      _uri('/english/analyze'),
      headers: await _authorizedHeaders(),
      body: jsonEncode({
        'text': text,
      }),
    );
    _handleErrorResponse(response);

    return jsonDecode(response.body);
  }
  
  // Helper to safely convert to list
  static List<String> _safeList(dynamic value) {
    if (value == null) return [];
    if (value is List) return value.map((e) => e.toString()).toList();
    if (value is String) return [value];
    return [];
  }
  
  // Note: Audio and video analysis are now handled on-device
  // See lib/analysis/audio_analyzer.dart and lib/analysis/video_analyzer.dart

  static JobRole _parseJobRole(String value) {
    // Try to match with standard job roles
    for (final role in JobRole.values) {
      if (role.displayName.toLowerCase() == value.toLowerCase()) return role;
    }
    // If no match, return software engineer as default
    return JobRole.softwareEngineer;
  }

  static InterviewType _parseInterviewType(String value) {
    for (final t in InterviewType.values) {
      if (t.displayName.toLowerCase() == value.toLowerCase()) return t;
    }
    return InterviewType.mixedComprehensive;
  }

  static DifficultyLevel _parseDifficultyLevel(String value) {
    for (final d in DifficultyLevel.values) {
      if (d.displayName.toLowerCase() == value.toLowerCase()) return d;
    }
    return DifficultyLevel.intermediate;
  }

}