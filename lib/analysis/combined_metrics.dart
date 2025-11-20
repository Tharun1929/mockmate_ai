import 'video_analyzer.dart';
import 'audio_analyzer.dart';

/// Combines audio, video, and LLM semantic scores into final metrics
class CombinedMetrics {
  final VideoMetrics? videoMetrics;
  final AudioMetrics? audioMetrics;
  final double? llmSemanticScore; // From LLM answer evaluation (0.0 - 1.0)
  
  CombinedMetrics({
    this.videoMetrics,
    this.audioMetrics,
    this.llmSemanticScore,
  });

  /// Calculate final confidence score
  double get confidenceScore {
    double totalWeight = 0.0;
    double weightedSum = 0.0;
    
    // Video metrics weight: 30%
    if (videoMetrics != null) {
      weightedSum += videoMetrics!.overallScore * 0.30;
      totalWeight += 0.30;
    }
    
    // Audio metrics weight: 30%
    if (audioMetrics != null) {
      weightedSum += audioMetrics!.overallScore * 0.30;
      totalWeight += 0.30;
    }
    
    // LLM semantic score weight: 40%
    if (llmSemanticScore != null) {
      weightedSum += llmSemanticScore! * 0.40;
      totalWeight += 0.40;
    }
    
    // Normalize if weights don't sum to 1.0
    if (totalWeight > 0) {
      return (weightedSum / totalWeight).clamp(0.0, 1.0);
    }
    
    return 0.5; // Default if no metrics available
  }

  /// Get detailed feedback map for FeedbackScreen
  Map<String, dynamic> toFeedbackMap() {
    final feedback = <String, dynamic>{
      'confidence_score': confidenceScore,
      'video_analysis': videoMetrics?.toMap(),
      'audio_analysis': audioMetrics?.toMap(),
      'semantic_score': llmSemanticScore,
    };
    
    // Add strengths
    final strengths = <String>[];
    if (videoMetrics != null) {
      if (videoMetrics!.eyeContactScore > 0.7) {
        strengths.add('Good eye contact maintained');
      }
      if (videoMetrics!.postureScore > 0.7) {
        strengths.add('Maintained good posture');
      }
      if (videoMetrics!.smileScore > 0.6) {
        strengths.add('Appropriate facial expressions');
      }
    }
    
    if (audioMetrics != null) {
      if (audioMetrics!.speechRate > 120 && audioMetrics!.speechRate < 180) {
        strengths.add('Good speaking pace');
      }
      if (audioMetrics!.rmsVolume > 0.3 && audioMetrics!.rmsVolume < 0.7) {
        strengths.add('Clear voice projection');
      }
      if (audioMetrics!.fillerWords < 3) {
        strengths.add('Minimal use of filler words');
      }
    }
    
    if (llmSemanticScore != null && llmSemanticScore! > 0.7) {
      strengths.add('Strong content and relevance');
    }
    
    feedback['strengths'] = strengths;
    
    // Add improvements
    final improvements = <String>[];
    if (videoMetrics != null) {
      if (videoMetrics!.eyeContactScore < 0.6) {
        improvements.add('Try to maintain better eye contact with the camera');
      }
      if (videoMetrics!.postureScore < 0.6) {
        improvements.add('Work on maintaining an upright, confident posture');
      }
      if (videoMetrics!.headPoseScore < 0.6) {
        improvements.add('Keep your head aligned and facing forward');
      }
    }
    
    if (audioMetrics != null) {
      if (audioMetrics!.speechRate < 100) {
        improvements.add('Try speaking a bit faster to maintain engagement');
      } else if (audioMetrics!.speechRate > 200) {
        improvements.add('Slow down slightly for better clarity');
      }
      if (audioMetrics!.silencePercentage > 0.3) {
        improvements.add('Reduce long pauses in your speech');
      }
      if (audioMetrics!.fillerWords > 5) {
        improvements.add('Work on reducing filler words like "um" and "uh"');
      }
    }
    
    if (llmSemanticScore != null && llmSemanticScore! < 0.6) {
      improvements.add('Provide more detailed and relevant answers');
    }
    
    feedback['improvements'] = improvements;
    
    // Add suggestions
    final suggestions = <String>[];
    if (videoMetrics != null && videoMetrics!.overallScore < 0.7) {
      suggestions.add('Practice maintaining eye contact and good posture');
    }
    if (audioMetrics != null && audioMetrics!.overallScore < 0.7) {
      suggestions.add('Practice speaking clearly and at a moderate pace');
    }
    if (confidenceScore < 0.7) {
      suggestions.add('Continue practicing to improve overall interview performance');
    }
    
    feedback['suggestions'] = suggestions;
    
    return feedback;
  }

  /// Get summary text for display
  String getSummaryText() {
    if (confidenceScore >= 0.8) {
      return 'Excellent performance! You demonstrated strong communication skills and confidence.';
    } else if (confidenceScore >= 0.6) {
      return 'Good performance with room for improvement. Keep practicing to refine your skills.';
    } else {
      return 'Practice more to improve your interview skills. Focus on the areas highlighted in feedback.';
    }
  }

  /// Check if metrics are available
  bool get hasMetrics => videoMetrics != null || audioMetrics != null || llmSemanticScore != null;
}

