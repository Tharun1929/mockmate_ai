import 'package:flutter/material.dart';

class OnboardingModel {
  final String title;
  final String description;
  final IconData icon;
  final Color primaryColor;
  final Color secondaryColor;
  final String animationAsset; // For future Lottie animations

  OnboardingModel({
    required this.title,
    required this.description,
    required this.icon,
    required this.primaryColor,
    required this.secondaryColor,
    this.animationAsset = '',
  });
}

class OnboardingData {
  static List<OnboardingModel> getOnboardingData() {
    return [
      OnboardingModel(
        title: "Ace Your Interviews",
        description: "Practice mock interviews with AI-powered feedback and personalized coaching to boost your confidence.",
        icon: Icons.psychology_outlined,
        primaryColor: const Color(0xFF6366F1),
        secondaryColor: const Color(0xFF8B5CF6),
      ),
      OnboardingModel(
        title: "Learn Fluent English",
        description: "Improve your English speaking skills with interactive conversations and pronunciation guidance.",
        icon: Icons.record_voice_over_outlined,
        primaryColor: const Color(0xFF10B981),
        secondaryColor: const Color(0xFF06D6A0),
      ),
      OnboardingModel(
        title: "Track Your Progress",
        description: "Monitor your improvement with detailed analytics and performance insights over time.",
        icon: Icons.trending_up_outlined,
        primaryColor: const Color(0xFFF59E0B),
        secondaryColor: const Color(0xFFEAB308),
      ),
      OnboardingModel(
        title: "Get Started Today",
        description: "Join thousands of users who have improved their interview skills and English fluency with MockMate AI.",
        icon: Icons.rocket_launch_outlined,
        primaryColor: const Color(0xFFEF4444),
        secondaryColor: const Color(0xFFF97316),
      ),
    ];
  }
}
