import 'package:flutter/material.dart';

// Job Roles
enum JobRole {
  softwareEngineer,
  dataAnalyst,
  productManager,
  marketingExecutive,
  hrExecutive,
}

extension JobRoleExtension on JobRole {
  String get displayName {
    switch (this) {
      case JobRole.softwareEngineer:
        return 'Software Engineer';
      case JobRole.dataAnalyst:
        return 'Data Analyst';
      case JobRole.productManager:
        return 'Product Manager';
      case JobRole.marketingExecutive:
        return 'Marketing Executive';
      case JobRole.hrExecutive:
        return 'HR Executive';
    }
  }
  
  IconData get icon {
    switch (this) {
      case JobRole.softwareEngineer:
        return Icons.computer;
      case JobRole.dataAnalyst:
        return Icons.analytics;
      case JobRole.productManager:
        return Icons.business;
      case JobRole.marketingExecutive:
        return Icons.trending_up;
      case JobRole.hrExecutive:
        return Icons.people;
    }
  }
}

// Interview Types
enum InterviewType {
  hrBehavioral,
  technicalSkillBased,
  mixedComprehensive,
}

extension InterviewTypeExtension on InterviewType {
  String get displayName {
    switch (this) {
      case InterviewType.hrBehavioral:
        return 'HR Behavioral';
      case InterviewType.technicalSkillBased:
        return 'TECHNICAL Skill-Based';
      case InterviewType.mixedComprehensive:
        return 'MIXED Comprehensive';
    }
  }
  
  IconData get icon {
    switch (this) {
      case InterviewType.hrBehavioral:
        return Icons.people;
      case InterviewType.technicalSkillBased:
        return Icons.code;
      case InterviewType.mixedComprehensive:
        return Icons.work;
    }
  }
}

// Difficulty Levels
enum DifficultyLevel {
  beginner,
  intermediate,
  advanced,
}

extension DifficultyLevelExtension on DifficultyLevel {
  String get displayName {
    switch (this) {
      case DifficultyLevel.beginner:
        return 'Beginner 1-2 Years';
      case DifficultyLevel.intermediate:
        return 'Intermediate 3-5 Years';
      case DifficultyLevel.advanced:
        return 'Advanced 5+ Years';
    }
  }
  
  IconData get icon {
    switch (this) {
      case DifficultyLevel.beginner:
        return Icons.school;
      case DifficultyLevel.intermediate:
        return Icons.work;
      case DifficultyLevel.advanced:
        return Icons.star;
    }
  }
}

// Interview Modes
enum InterviewMode {
  text,
  voice,
  video,
}

extension InterviewModeExtension on InterviewMode {
  String get displayName {
    switch (this) {
      case InterviewMode.text:
        return 'Text Interview';
      case InterviewMode.voice:
        return 'Voice Interview';
      case InterviewMode.video:
        return 'Video Interview';
    }
  }

  String get description {
    switch (this) {
      case InterviewMode.text:
        return 'Type your responses';
      case InterviewMode.voice:
        return 'Speak your responses';
      case InterviewMode.video:
        return 'Full video simulation';
    }
  }

  String get duration {
    switch (this) {
      case InterviewMode.text:
        return '15-20 min';
      case InterviewMode.voice:
        return '20-25 min';
      case InterviewMode.video:
        return '25-30 min';
    }
  }

  IconData get icon {
    switch (this) {
      case InterviewMode.text:
        return Icons.chat_bubble_outline;
      case InterviewMode.voice:
        return Icons.mic;
      case InterviewMode.video:
        return Icons.videocam;
    }
  }
}

// Interview Configuration
class InterviewConfig {
  final String jobRole; // Changed from JobRole enum to String to support custom roles
  final InterviewType interviewType;
  final DifficultyLevel difficultyLevel;
  final InterviewMode interviewMode;

  InterviewConfig({
    required this.jobRole,
    required this.interviewType,
    required this.difficultyLevel,
    required this.interviewMode,
  });
  
  // Helper method to check if this is a custom job role
  bool get isCustomJobRole {
    for (final role in JobRole.values) {
      if (role.displayName.toLowerCase() == jobRole.toLowerCase()) {
        return false;
      }
    }
    return true;
  }
  
  // Helper method to get JobRole enum if it's a standard role
  JobRole? get standardJobRole {
    for (final role in JobRole.values) {
      if (role.displayName.toLowerCase() == jobRole.toLowerCase()) {
        return role;
      }
    }
    return null;
  }
}

// Question Model
class Question {
  final String id;
  final String questionText;
  final List<String> options;
  final String correctAnswer;
  final String explanation;
  final JobRole jobRole;
  final InterviewType interviewType;
  final DifficultyLevel difficultyLevel;

  Question({
    required this.id,
    required this.questionText,
    required this.options,
    required this.correctAnswer,
    required this.explanation,
    required this.jobRole,
    required this.interviewType,
    required this.difficultyLevel,
  });
}

// Interview Session
class InterviewSession {
  final String id;
  final InterviewConfig config;
  final List<Question> questions;
  final List<Answer> answers;
  final DateTime startTime;
  final DateTime? endTime;
  final int? score;

  InterviewSession({
    required this.id,
    required this.config,
    required this.questions,
    required this.answers,
    required this.startTime,
    this.endTime,
    this.score,
  });
}

// Answer Model
class Answer {
  final String questionId;
  final String selectedAnswer;
  final bool isCorrect;
  final DateTime timestamp;

  Answer({
    required this.questionId,
    required this.selectedAnswer,
    required this.isCorrect,
    required this.timestamp,
  });
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final bool isSkipped;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.isSkipped = false,
  });
}