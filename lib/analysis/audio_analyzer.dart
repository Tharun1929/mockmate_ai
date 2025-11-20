import 'dart:async';
import 'dart:math';
import 'package:record/record.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'dart:io';

/// Real-time on-device audio analysis using DSP
/// Processes microphone audio and outputs metrics for interview evaluation
class AudioAnalyzer {
  final AudioRecorder _recorder;
  final stt.SpeechToText _speechToText;
  
  StreamController<AudioMetrics>? _metricsController;
  bool _isAnalyzing = false;
  Timer? _analysisTimer;
  Timer? _speechTimer;
  
  // Audio processing buffers
  final List<double> _rmsBuffer = [];
  final List<double> _pitchBuffer = [];
  final List<bool> _silenceBuffer = [];
  final List<String> _transcribedWords = [];
  
  // Tracking variables
  int _totalSamples = 0;
  int _silentSamples = 0;
  DateTime? _speechStartTime;
  int _wordCount = 0;
  final List<String> _fillerWords = ['um', 'uh', 'like', 'you know', 'so', 'well', 'actually'];
  int _fillerWordCount = 0;
  
  // Configuration
  static const int sampleRate = 16000;
  static const int bufferSize = 1024;
  static const double silenceThreshold = 0.01; // RMS threshold for silence
  static const double minPitch = 80.0; // Hz
  static const double maxPitch = 400.0; // Hz

  AudioAnalyzer()
      : _recorder = AudioRecorder(),
        _speechToText = stt.SpeechToText();

  /// Initialize the analyzer
  Future<bool> initialize() async {
    try {
      // Check permissions
      if (await _recorder.hasPermission()) {
        _metricsController = StreamController<AudioMetrics>.broadcast();
        _resetMetrics();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Audio analyzer initialization error: $e');
      return false;
    }
  }

  /// Start analyzing audio
  Future<void> startAnalysis() async {
    if (_isAnalyzing) return;
    
    try {
      // Get temporary directory for recording
      final directory = await getTemporaryDirectory();
      final filePath = '${directory.path}/audio_analysis_${DateTime.now().millisecondsSinceEpoch}.m4a';
      
      // Start recording
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.aacLc,
          sampleRate: sampleRate,
          numChannels: 1,
        ),
        path: filePath,
      );
      
      _isAnalyzing = true;
      _resetMetrics();
      
      // Start speech recognition
      _startSpeechRecognition();
      
      // Process audio frames at ~10 Hz
      _analysisTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) async {
        if (!_isAnalyzing) {
          timer.cancel();
          return;
        }
        
        try {
          await _processAudioFrame();
        } catch (e) {
          debugPrint('Error processing audio frame: $e');
        }
      });
    } catch (e) {
      debugPrint('Error starting audio analysis: $e');
      _isAnalyzing = false;
    }
  }

  /// Stop analyzing
  Future<void> stopAnalysis() async {
    if (!_isAnalyzing) return;
    
    _isAnalyzing = false;
    _analysisTimer?.cancel();
    _analysisTimer = null;
    _speechTimer?.cancel();
    _speechTimer = null;
    
    try {
      final path = await _recorder.stop();
      if (path != null) {
        // Clean up temporary file
        final file = File(path);
        if (await file.exists()) {
          await file.delete();
        }
      }
      await _speechToText.stop();
    } catch (e) {
      debugPrint('Error stopping audio analysis: $e');
    }
  }

  /// Stream of audio metrics
  Stream<AudioMetrics> get metricsStream => 
      _metricsController?.stream ?? const Stream.empty();

  /// Get current aggregated metrics
  AudioMetrics getCurrentMetrics() {
    return AudioMetrics(
      rmsVolume: _calculateRMSVolume(),
      pitch: _calculatePitch(),
      silencePercentage: _calculateSilencePercentage(),
      speechRate: _calculateSpeechRate(),
      fillerWords: _fillerWordCount,
    );
  }

  Future<void> _startSpeechRecognition() async {
    try {
      final available = await _speechToText.initialize();
      if (!available) return;
      
      _speechToText.listen(
        onResult: (result) {
          if (result.finalResult) {
            _processTranscription(result.recognizedWords);
          }
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        partialResults: false,
      );
    } catch (e) {
      debugPrint('Speech recognition error: $e');
    }
  }

  void _processTranscription(String text) {
    final words = text.toLowerCase().split(RegExp(r'\s+'));
    _wordCount += words.length;
    
    // Count filler words
    for (final word in words) {
      if (_fillerWords.contains(word)) {
        _fillerWordCount++;
      }
    }
    
    _transcribedWords.addAll(words);
    
    // Keep only last 100 words for memory efficiency
    if (_transcribedWords.length > 100) {
      _transcribedWords.removeRange(0, _transcribedWords.length - 100);
    }
  }

  Future<void> _processAudioFrame() async {
    try {
      // Get audio amplitude (simplified - in production, use actual audio stream)
      // Note: The record package doesn't provide direct access to audio samples
      // This is a simplified implementation using amplitude detection
      final amplitude = await _getAmplitude();
      
      // Calculate RMS
      final rms = _calculateRMSFromAmplitude(amplitude);
      _rmsBuffer.add(rms);
      if (_rmsBuffer.length > 100) {
        _rmsBuffer.removeAt(0);
      }
      
      // Detect silence
      final isSilent = rms < silenceThreshold;
      _silenceBuffer.add(isSilent);
      if (_silenceBuffer.length > 100) {
        _silenceBuffer.removeAt(0);
      }
      
      if (isSilent) {
        _silentSamples++;
      }
      _totalSamples++;
      
      // Estimate pitch (simplified - in production, use FFT or autocorrelation)
      final pitch = _estimatePitch(amplitude);
      if (pitch > 0) {
        _pitchBuffer.add(pitch);
        if (_pitchBuffer.length > 50) {
          _pitchBuffer.removeAt(0);
        }
      }
      
      // Track speech timing
      if (!isSilent && _speechStartTime == null) {
        _speechStartTime = DateTime.now();
      } else if (isSilent && _speechStartTime != null) {
        _speechStartTime = null;
      }
      
      // Emit metrics every 10 frames (~1 second at 10 Hz)
      if (_totalSamples % 10 == 0) {
        _emitMetrics();
      }
    } catch (e) {
      debugPrint('Error in _processAudioFrame: $e');
    }
  }

  Future<double> _getAmplitude() async {
    try {
      // Get amplitude from recorder
      // Note: This is a simplified approach
      // In production, you would process actual audio samples
      final amplitude = await _recorder.getAmplitude();
      return amplitude.current;
    } catch (e) {
      return 0.0;
    }
  }

  double _calculateRMSFromAmplitude(double amplitude) {
    // Convert amplitude to RMS (simplified)
    // In production, calculate actual RMS from audio samples
    return (amplitude / 32768.0).abs(); // Normalize to 0-1
  }

  double _estimatePitch(double amplitude) {
    // Simplified pitch estimation
    // In production, use FFT or autocorrelation on actual audio samples
    if (amplitude < silenceThreshold) return 0.0;
    
    // Estimate based on amplitude variations (very simplified)
    // Real implementation would analyze frequency domain
    final basePitch = 150.0; // Average speaking pitch
    final variation = (amplitude * 50.0).clamp(-30.0, 30.0);
    return (basePitch + variation).clamp(minPitch, maxPitch);
  }

  double _calculateRMSVolume() {
    if (_rmsBuffer.isEmpty) return 0.0;
    final avg = _rmsBuffer.reduce((a, b) => a + b) / _rmsBuffer.length;
    return avg.clamp(0.0, 1.0);
  }

  double _calculatePitch() {
    if (_pitchBuffer.isEmpty) return 150.0; // Default pitch
    final avg = _pitchBuffer.reduce((a, b) => a + b) / _pitchBuffer.length;
    return avg.clamp(minPitch, maxPitch);
  }

  double _calculateSilencePercentage() {
    if (_totalSamples == 0) return 0.0;
    final ratio = _silentSamples / _totalSamples;
    return ratio.clamp(0.0, 1.0);
  }

  double _calculateSpeechRate() {
    // Words per minute
    if (_speechStartTime == null || _wordCount == 0) return 0.0;
    
    final elapsed = DateTime.now().difference(_speechStartTime!).inSeconds;
    if (elapsed == 0) return 0.0;
    
    final wordsPerSecond = _wordCount / elapsed;
    final wordsPerMinute = wordsPerSecond * 60.0;
    
    // Normalize: ideal is ~150 WPM, score based on how close to ideal
    final idealRate = 150.0;
    final diff = (wordsPerMinute - idealRate).abs();
    final score = 1.0 - (diff / idealRate).clamp(0.0, 1.0);
    
    return wordsPerMinute; // Return actual rate, not normalized score
  }

  void _emitMetrics() {
    if (_metricsController == null || _metricsController!.isClosed) return;
    
    final metrics = AudioMetrics(
      rmsVolume: _calculateRMSVolume(),
      pitch: _calculatePitch(),
      silencePercentage: _calculateSilencePercentage(),
      speechRate: _calculateSpeechRate(),
      fillerWords: _fillerWordCount,
    );
    
    _metricsController!.add(metrics);
  }

  void _resetMetrics() {
    _totalSamples = 0;
    _silentSamples = 0;
    _wordCount = 0;
    _fillerWordCount = 0;
    _speechStartTime = null;
    _rmsBuffer.clear();
    _pitchBuffer.clear();
    _silenceBuffer.clear();
    _transcribedWords.clear();
  }

  /// Dispose resources
  Future<void> dispose() async {
    await stopAnalysis();
    await _recorder.dispose();
    await _metricsController?.close();
    _metricsController = null;
  }
}

/// Audio analysis metrics
class AudioMetrics {
  final double rmsVolume; // 0.0 - 1.0
  final double pitch; // Hz
  final double silencePercentage; // 0.0 - 1.0
  final double speechRate; // Words per minute
  final int fillerWords; // Count

  AudioMetrics({
    required this.rmsVolume,
    required this.pitch,
    required this.silencePercentage,
    required this.speechRate,
    required this.fillerWords,
  });

  /// Get overall audio performance score
  double get overallScore {
    // Volume score (should be moderate, not too quiet/loud)
    final volumeScore = (1.0 - (rmsVolume - 0.5).abs() * 2).clamp(0.0, 1.0);
    
    // Pitch score (should be in normal speaking range)
    final idealPitch = 150.0;
    final pitchDiff = (pitch - idealPitch).abs();
    final pitchScore = (1.0 - (pitchDiff / 100.0)).clamp(0.0, 1.0);
    
    // Silence score (less silence is better, but some pauses are natural)
    final silenceScore = (1.0 - silencePercentage * 1.5).clamp(0.0, 1.0);
    
    // Speech rate score (closer to 150 WPM is better)
    final idealRate = 150.0;
    final rateDiff = (speechRate - idealRate).abs();
    final rateScore = (1.0 - (rateDiff / idealRate)).clamp(0.0, 1.0);
    
    // Filler words penalty (fewer is better)
    final fillerScore = (1.0 - (fillerWords / 10.0).clamp(0.0, 1.0));
    
    return (volumeScore * 0.20 +
            pitchScore * 0.15 +
            silenceScore * 0.25 +
            rateScore * 0.25 +
            fillerScore * 0.15);
  }

  Map<String, dynamic> toMap() {
    return {
      'rms_volume': rmsVolume,
      'pitch': pitch,
      'silence_percentage': silencePercentage,
      'speech_rate': speechRate,
      'filler_words': fillerWords,
      'overall_score': overallScore,
    };
  }
}

