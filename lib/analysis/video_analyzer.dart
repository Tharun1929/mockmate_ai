import 'dart:async';
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'dart:ui' as ui;

/// Real-time on-device video analysis using MediaPipe/ML Kit
/// Processes camera frames and outputs metrics for interview evaluation
class VideoAnalyzer {
  final FaceDetector _faceDetector;
  final PoseDetector _poseDetector;
  StreamController<VideoMetrics>? _metricsController;
  bool _isAnalyzing = false;
  Timer? _analysisTimer;
  
  // Tracking variables for metrics calculation
  int _totalFrames = 0;
  int _framesWithFace = 0;
  int _framesWithEyeContact = 0;
  int _framesWithSmile = 0;
  int _blinkCount = 0;
  double _lastEyeOpenProbability = 1.0;
  List<double> _headPoseScores = [];
  List<double> _postureScores = [];
  List<double> _smileScores = [];
  List<double> _mouthMovementScores = [];
  
  VideoAnalyzer()
      : _faceDetector = FaceDetector(
          options: FaceDetectorOptions(
            enableLandmarks: true,
            enableClassification: true,
            enableTracking: true,
            minFaceSize: 0.1,
          ),
        ),
        _poseDetector = PoseDetector(
          options: PoseDetectorOptions(
            mode: PoseDetectionMode.stream,
            model: PoseDetectionModel.accurate,
          ),
        );

  /// Initialize the analyzer
  Future<void> initialize() async {
    _metricsController = StreamController<VideoMetrics>.broadcast();
    _resetMetrics();
  }

  /// Start analyzing camera frames
  void startAnalysis(CameraController cameraController) {
    if (_isAnalyzing) return;
    _isAnalyzing = true;
    _resetMetrics();
    
    // Process frames at ~10 FPS for performance
    _analysisTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) async {
      if (!_isAnalyzing || !cameraController.value.isInitialized) {
        timer.cancel();
        return;
      }
      
      try {
        final image = await cameraController.takePicture();
        await _processFrame(image.path);
      } catch (e) {
        debugPrint('Error processing frame: $e');
      }
    });
  }

  /// Stop analyzing
  void stopAnalysis() {
    _isAnalyzing = false;
    _analysisTimer?.cancel();
    _analysisTimer = null;
  }

  /// Stream of video metrics
  Stream<VideoMetrics> get metricsStream => 
      _metricsController?.stream ?? const Stream.empty();

  /// Get current aggregated metrics
  VideoMetrics getCurrentMetrics() {
    return VideoMetrics(
      eyeContactScore: _calculateEyeContactScore(),
      headPoseScore: _calculateHeadPoseScore(),
      smileScore: _calculateSmileScore(),
      mouthMovementScore: _calculateMouthMovementScore(),
      blinkRate: _calculateBlinkRate(),
      postureScore: _calculatePostureScore(),
    );
  }

  Future<void> _processFrame(String imagePath) async {
    try {
      final inputImage = InputImage.fromFilePath(imagePath);
      
      // Process face and pose detection in parallel
      final results = await Future.wait([
        _faceDetector.processImage(inputImage),
        _poseDetector.processImage(inputImage),
      ]);
      
      final faces = results[0] as List<Face>;
      final poses = results[1] as List<Pose>;
      
      _totalFrames++;
      
      if (faces.isNotEmpty) {
        _framesWithFace++;
        await _analyzeFace(faces.first);
      }
      
      if (poses.isNotEmpty) {
        await _analyzePose(poses.first);
      }
      
      // Emit metrics every 10 frames (~1 second at 10 FPS)
      if (_totalFrames % 10 == 0) {
        _emitMetrics();
      }
    } catch (e) {
      debugPrint('Error in _processFrame: $e');
    }
  }

  Future<void> _analyzeFace(Face face) async {
    // Eye contact detection
    // Check if face is looking at camera (head pose angles)
    final headEulerY = face.headEulerAngleY ?? 0.0;
    final headEulerZ = face.headEulerAngleZ ?? 0.0;
    
    // Eye contact: face should be relatively straight (small angles)
    final eyeContactThreshold = 15.0; // degrees
    if (headEulerY.abs() < eyeContactThreshold && headEulerZ.abs() < eyeContactThreshold) {
      _framesWithEyeContact++;
    }
    
    // Smile detection
    final smileProbability = face.smilingProbability ?? 0.0;
    if (smileProbability > 0.5) {
      _framesWithSmile++;
    }
    _smileScores.add(smileProbability);
    if (_smileScores.length > 30) {
      _smileScores.removeAt(0);
    }
    
    // Blink detection
    final leftEyeOpen = face.leftEyeOpenProbability ?? 1.0;
    final rightEyeOpen = face.rightEyeOpenProbability ?? 1.0;
    final avgEyeOpen = (leftEyeOpen + rightEyeOpen) / 2.0;
    
    // Detect blink: eye was open, now closed
    if (_lastEyeOpenProbability > 0.5 && avgEyeOpen < 0.3) {
      _blinkCount++;
    }
    _lastEyeOpenProbability = avgEyeOpen;
    
    // Head pose score (how well-aligned the head is)
    final headPoseScore = 1.0 - ((headEulerY.abs() + headEulerZ.abs()) / 60.0).clamp(0.0, 1.0);
    _headPoseScores.add(headPoseScore);
    if (_headPoseScores.length > 30) {
      _headPoseScores.removeAt(0);
    }
    
    // Mouth movement (for speech detection)
    // This is a simplified version - in production, track mouth landmarks
    final mouthMovement = (face.smilingProbability ?? 0.0) * 0.5;
    _mouthMovementScores.add(mouthMovement);
    if (_mouthMovementScores.length > 30) {
      _mouthMovementScores.removeAt(0);
    }
  }

  Future<void> _analyzePose(Pose pose) async {
    // Posture analysis based on shoulder and spine alignment
    final leftShoulder = pose.landmarks[PoseLandmarkType.leftShoulder];
    final rightShoulder = pose.landmarks[PoseLandmarkType.rightShoulder];
    final leftHip = pose.landmarks[PoseLandmarkType.leftHip];
    final rightHip = pose.landmarks[PoseLandmarkType.rightHip];
    
    if (leftShoulder != null && rightShoulder != null && 
        leftHip != null && rightHip != null) {
      // Calculate shoulder alignment (should be level)
      final shoulderDiff = (leftShoulder.y - rightShoulder.y).abs();
      final hipDiff = (leftHip.y - rightHip.y).abs();
      
      // Calculate spine alignment (should be vertical)
      final shoulderMidY = (leftShoulder.y + rightShoulder.y) / 2;
      final hipMidY = (leftHip.y + rightHip.y) / 2;
      final spineAlignment = (shoulderMidY - hipMidY).abs();
      
      // Posture score: lower differences = better posture
      final postureScore = 1.0 - ((shoulderDiff + hipDiff + spineAlignment * 0.1) / 100.0).clamp(0.0, 1.0);
      _postureScores.add(postureScore);
      if (_postureScores.length > 30) {
        _postureScores.removeAt(0);
      }
    }
  }

  double _calculateEyeContactScore() {
    if (_totalFrames == 0) return 0.5;
    final ratio = _framesWithEyeContact / _totalFrames;
    return ratio.clamp(0.0, 1.0);
  }

  double _calculateHeadPoseScore() {
    if (_headPoseScores.isEmpty) return 0.7;
    final avg = _headPoseScores.reduce((a, b) => a + b) / _headPoseScores.length;
    return avg.clamp(0.0, 1.0);
  }

  double _calculateSmileScore() {
    if (_smileScores.isEmpty) return 0.5;
    final avg = _smileScores.reduce((a, b) => a + b) / _smileScores.length;
    return avg.clamp(0.0, 1.0);
  }

  double _calculateMouthMovementScore() {
    if (_mouthMovementScores.isEmpty) return 0.5;
    // Calculate variance to detect movement
    final avg = _mouthMovementScores.reduce((a, b) => a + b) / _mouthMovementScores.length;
    final variance = _mouthMovementScores.map((x) => (x - avg) * (x - avg)).reduce((a, b) => a + b) / _mouthMovementScores.length;
    // Higher variance = more movement = better for speech
    return (variance * 10).clamp(0.0, 1.0);
  }

  double _calculateBlinkRate() {
    // Blinks per minute (assuming ~10 FPS processing)
    if (_totalFrames == 0) return 0.0;
    final framesPerMinute = _totalFrames * 6; // 10 FPS * 6 = 60 seconds
    final blinksPerMinute = (_blinkCount / _totalFrames) * framesPerMinute;
    // Normal blink rate is 15-20 per minute
    // Score based on how close to 17.5 blinks/min
    final idealRate = 17.5;
    final diff = (blinksPerMinute - idealRate).abs();
    return (1.0 - (diff / idealRate)).clamp(0.0, 1.0);
  }

  double _calculatePostureScore() {
    if (_postureScores.isEmpty) return 0.7;
    final avg = _postureScores.reduce((a, b) => a + b) / _postureScores.length;
    return avg.clamp(0.0, 1.0);
  }

  void _emitMetrics() {
    if (_metricsController == null || _metricsController!.isClosed) return;
    
    final metrics = VideoMetrics(
      eyeContactScore: _calculateEyeContactScore(),
      headPoseScore: _calculateHeadPoseScore(),
      smileScore: _calculateSmileScore(),
      mouthMovementScore: _calculateMouthMovementScore(),
      blinkRate: _calculateBlinkRate(),
      postureScore: _calculatePostureScore(),
    );
    
    _metricsController!.add(metrics);
  }

  void _resetMetrics() {
    _totalFrames = 0;
    _framesWithFace = 0;
    _framesWithEyeContact = 0;
    _framesWithSmile = 0;
    _blinkCount = 0;
    _lastEyeOpenProbability = 1.0;
    _headPoseScores.clear();
    _postureScores.clear();
    _smileScores.clear();
    _mouthMovementScores.clear();
  }

  /// Dispose resources
  Future<void> dispose() async {
    stopAnalysis();
    await _faceDetector.close();
    await _poseDetector.close();
    await _metricsController?.close();
    _metricsController = null;
  }
}

/// Video analysis metrics
class VideoMetrics {
  final double eyeContactScore; // 0.0 - 1.0
  final double headPoseScore; // 0.0 - 1.0
  final double smileScore; // 0.0 - 1.0
  final double mouthMovementScore; // 0.0 - 1.0
  final double blinkRate; // 0.0 - 1.0 (normalized)
  final double postureScore; // 0.0 - 1.0

  VideoMetrics({
    required this.eyeContactScore,
    required this.headPoseScore,
    required this.smileScore,
    required this.mouthMovementScore,
    required this.blinkRate,
    required this.postureScore,
  });

  /// Get overall video performance score
  double get overallScore {
    return (eyeContactScore * 0.25 +
            headPoseScore * 0.15 +
            smileScore * 0.15 +
            mouthMovementScore * 0.10 +
            blinkRate * 0.10 +
            postureScore * 0.25);
  }

  Map<String, dynamic> toMap() {
    return {
      'eye_contact_score': eyeContactScore,
      'head_pose_score': headPoseScore,
      'smile_score': smileScore,
      'mouth_movement_score': mouthMovementScore,
      'blink_rate': blinkRate,
      'posture_score': postureScore,
      'overall_score': overallScore,
    };
  }
}

