import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:material_symbols_icons/material_symbols_icons.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';
import '../utils/responsive_utils.dart';
import '../utils/route_transitions.dart';
import '../widgets/glass_container.dart';
import '../models/interview_models.dart';
import '../services/ai_question_service.dart';
import '../analysis/video_analyzer.dart';
import '../analysis/audio_analyzer.dart';
import '../analysis/combined_metrics.dart';
import 'feedback_screen.dart';

class InterviewScreen extends StatefulWidget {
  final InterviewConfig config;

  const InterviewScreen({
    super.key,
    required this.config,
  });

  @override
  State<InterviewScreen> createState() => _InterviewScreenState();
}

class _InterviewScreenState extends State<InterviewScreen>
    with TickerProviderStateMixin {
  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  List<ChatMessage> _messages = [];
  int _currentQuestionIndex = 0;
  bool _isRecording = false;
  bool _isTyping = false;
  bool _isLoading = false;
  bool _questionsLoading = true;
  String? _loadError;
  String _currentAnswer = '';
  List<Question> _questions = [];
  
  // Video interview variables
  CameraController? _cameraController;
  List<CameraDescription>? _cameras;
  bool _isCameraInitialized = false;
  int _activeCameraIndex = 0;
  XFile? _capturedImage;
  bool _isRecordingVideo = false;
  List<XFile> _recordedVideoFrames = [];
  
  // Conversational audio
  FlutterTts? _tts;
  bool _ttsReady = false;
  bool _autoListening = false;
  bool _pendingAutoSubmit = false;
  Timer? _autoListenResumeTimer;
  Timer? _questionDeliveryTimer;
  double _lastSoundLevel = 0;
  
  // Store answers and evaluations for final feedback
  List<Map<String, dynamic>> _answersAndEvaluations = [];
  bool _isInterviewComplete = false;

  bool get _showAssistantIndicator => _isLoading || _isTyping;
  String get _assistantStatusMessage =>
      _isLoading ? 'Analyzing your response...' : 'Preparing the next question...';

  late AnimationController _animationController;
  late AnimationController _micAnimationController;
  late AnimationController _buttonController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _micScaleAnimation;
  late Animation<double> _buttonScaleAnimation;

  // Speech to text
  stt.SpeechToText? _speech;
  bool _speechAvailable = false;
  stt.ListenMode _listenMode = stt.ListenMode.dictation;
  
  // Real-time analyzers
  VideoAnalyzer? _videoAnalyzer;
  AudioAnalyzer? _audioAnalyzer;
  VideoMetrics? _currentVideoMetrics;
  AudioMetrics? _currentAudioMetrics;
  StreamSubscription<VideoMetrics>? _videoMetricsSubscription;
  StreamSubscription<AudioMetrics>? _audioMetricsSubscription;
  
  bool get _supportsVoiceFlow =>
      widget.config.interviewMode == InterviewMode.voice ||
      widget.config.interviewMode == InterviewMode.video;

  bool get _canAutoListen => _supportsVoiceFlow && _speechAvailable;

  @override
  void initState() {
    super.initState();
    _initializeAnimations();
    _startAnimations();
    
    final isVoiceInterview = widget.config.interviewMode == InterviewMode.voice;
    final isVideoInterview = widget.config.interviewMode == InterviewMode.video;
    
    if (isVideoInterview) {
      _initVideoAnalysis();
      _initCamera();
    }
    
    if (isVoiceInterview || isVideoInterview) {
      _initAudioAnalysis();
      _initSpeech();
      _initTts();
    }
    
    _fetchAIQuestions();
  }

  void _initializeAnimations() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );

    _micAnimationController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    _buttonController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOutCubic,
    ));

    _micScaleAnimation = Tween<double>(
      begin: 1.0,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _micAnimationController,
      curve: Curves.easeInOut,
    ));

    _buttonScaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(
      parent: _buttonController,
      curve: Curves.easeInOut,
    ));
  }

  void _startAnimations() {
    _animationController.forward();
  }
  
  Future<void> _speakIfSupported(String text) async {
    if (!_supportsVoiceFlow) return;
    if (_tts == null || !_ttsReady) {
      _scheduleAutoListening();
      return;
    }
    try {
      await _tts!.stop();
      await _tts!.speak(text);
    } catch (e) {
      debugPrint('TTS speak failed: $e');
      _scheduleAutoListening();
    }
  }
  
  void _scheduleAutoListening() {
    if (!_canAutoListen) return;
    _autoListenResumeTimer?.cancel();
    _autoListenResumeTimer = Timer(const Duration(milliseconds: 450), _startAutoListening);
  }
  
  void _startAutoListening() {
    if (!_canAutoListen || _speech == null) return;
    _autoListening = true;
    _speech!.listen(
      listenMode: _listenMode,
      partialResults: true,
      cancelOnError: true,
      pauseFor: const Duration(seconds: 4),
      listenFor: const Duration(seconds: 45),
      localeId: 'en_US',
      onResult: _handleSpeechResult,
    );
    setState(() {
      _isRecording = true;
    });
  }
  
  void _stopAutoListening() {
    _autoListening = false;
    _speech?.stop();
    setState(() {
      _isRecording = false;
    });
  }
  
  void _handleSpeechResult(dynamic result) {
    final transcript = result.recognizedWords?.trim() ?? '';
    if (transcript.isEmpty) return;
    if (mounted) {
      setState(() {
        _currentAnswer = transcript;
        if (!_supportsVoiceFlow) {
          _textController.text = transcript;
        }
      });
    }
    if (result.finalResult != true) return;
    
    _stopAutoListening();
    
    if (_handleVoiceCommand(transcript)) {
      _currentAnswer = '';
      _textController.clear();
      return;
    }
    
    _pendingAutoSubmit = true;
    Future.delayed(const Duration(milliseconds: 250), () {
      if (mounted && _pendingAutoSubmit) {
        _submitAnswer(autoSubmitted: true);
      }
    });
  }
  
  bool _handleVoiceCommand(String transcript) {
    final normalized = transcript.toLowerCase();
    if (normalized.isEmpty) return false;
    
    if (normalized.contains('repeat question') || normalized == 'repeat') {
      _repeatCurrentQuestion();
      return true;
    }
    
    if (normalized.contains('skip') || normalized.contains('next question')) {
      _skipCurrentQuestion();
      return true;
    }
    
    if (normalized.contains('stop interview') ||
        normalized.contains('end interview') ||
        normalized.contains('finish interview')) {
      _addMessage('Ending the interview as requested.', false);
      _completeInterview();
      return true;
    }
    
    return false;
  }
  
  void _repeatCurrentQuestion() {
    if (_questions.isEmpty) return;
    _addMessage('Sure, let me repeat that.', false);
    _deliverQuestion(_currentQuestionIndex, replay: true);
  }
  
  void _skipCurrentQuestion() {
    if (_questions.isEmpty) return;
    final skippedQuestion = _questions[_currentQuestionIndex];
    _addMessage('Skipping "${skippedQuestion.questionText}" as requested.', false);
    _answersAndEvaluations.add({
      'question': skippedQuestion.questionText,
      'answer': '',
      'score': 0.0,
      'feedback': 'You skipped this question.',
      'strengths': [],
      'improvements': ['Provide an answer next time to get full feedback.'],
      'suggestions': [],
      'skipped': true,
    });
    _advanceToNextQuestion();
  }
  
  void _deliverQuestion(int index, {bool replay = false}) {
    if (index < 0 || index >= _questions.length) return;
    final question = _questions[index];
    if (!replay) {
      _addMessage(question.questionText, false);
    }
    if (_supportsVoiceFlow) {
      _questionDeliveryTimer?.cancel();
      _questionDeliveryTimer = Timer(const Duration(milliseconds: 200), () {
        _speakIfSupported(question.questionText);
      });
    }
  }
  
  void _advanceToNextQuestion() {
    if (_currentQuestionIndex < _questions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
        _isTyping = false;
        _currentAnswer = '';
        _textController.clear();
      });
      Future.delayed(const Duration(milliseconds: 600), () {
        if (mounted) {
          _deliverQuestion(_currentQuestionIndex);
        }
      });
    } else {
      _completeInterview();
    }
  }
  
  Future<void> _maybeScheduleFollowUp(String answer, Question parent, JobRole role) async {
    if (!_shouldTriggerFollowUp(answer)) return;
    try {
      final followUp = await AIQuestionService.generateFollowUpQuestion(
        previousQuestion: parent.questionText,
        userAnswer: answer,
        jobRole: role,
        interviewType: widget.config.interviewType,
        difficultyLevel: widget.config.difficultyLevel,
      );
      if (!mounted) return;
      setState(() {
        _questions.insert(_currentQuestionIndex + 1, followUp);
      });
    } catch (e) {
      debugPrint('Follow up generation failed: $e');
    }
  }
  
  bool _shouldTriggerFollowUp(String answer) {
    final normalized = answer.toLowerCase().trim();
    if (normalized.isEmpty) return false;
    final wordCount = normalized.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    if (normalized.startsWith('no') || normalized.startsWith('not really')) {
      return true;
    }
    return wordCount < 12;
  }

  Future<void> _initSpeech() async {
    _speech = stt.SpeechToText();
    _speechAvailable = await _speech!.initialize(
      onStatus: (status) {
        if (mounted) {
          setState(() {
            if (status == 'listening') {
              _isRecording = true;
            } else if (status == 'notListening') {
              _isRecording = false;
            }
          });
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() {
            _isRecording = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Speech recognition error')),
          );
        }
      },
    );
    setState(() {});
  }
  
  Future<void> _initTts() async {
    try {
      final tts = FlutterTts();
      await tts.setLanguage('en-US');
      await tts.setSpeechRate(0.48);
      await tts.setVolume(1.0);
      await tts.setPitch(1.02);
      tts.setCompletionHandler(() {
        if (mounted && _canAutoListen) {
          _scheduleAutoListening();
        }
      });
      setState(() {
        _tts = tts;
        _ttsReady = true;
      });
    } catch (e) {
      debugPrint('TTS initialization failed: $e');
    }
  }

  Future<void> _initVideoAnalysis() async {
    try {
      _videoAnalyzer = VideoAnalyzer();
      await _videoAnalyzer!.initialize();
      
      // Subscribe to video metrics stream
      _videoMetricsSubscription = _videoAnalyzer!.metricsStream.listen((metrics) {
        if (mounted) {
          setState(() {
            _currentVideoMetrics = metrics;
          });
        }
      });
    } catch (e) {
      debugPrint('Error initializing video analyzer: $e');
    }
  }

  Future<void> _initAudioAnalysis() async {
    try {
      _audioAnalyzer = AudioAnalyzer();
      final initialized = await _audioAnalyzer!.initialize();
      
      if (initialized) {
        // Subscribe to audio metrics stream
        _audioMetricsSubscription = _audioAnalyzer!.metricsStream.listen((metrics) {
          if (mounted) {
            setState(() {
              _currentAudioMetrics = metrics;
            });
          }
        });
        
        // Start analysis automatically
        await _audioAnalyzer!.startAnalysis();
      }
    } catch (e) {
      debugPrint('Error initializing audio analyzer: $e');
    }
  }

  Future<void> _initCamera() async {
    try {
      _cameras = await availableCameras();
      if (_cameras != null && _cameras!.isNotEmpty) {
        _cameraController = CameraController(
          _cameras![_activeCameraIndex],
          ResolutionPreset.medium,
        );
        await _cameraController!.initialize();
        setState(() {
          _isCameraInitialized = true;
        });
        _startVideoRecording();
        
        // Start video analysis when camera is ready
        if (_videoAnalyzer != null && _cameraController != null) {
          _videoAnalyzer!.startAnalysis(_cameraController!);
        }
      }
    } catch (e) {
      debugPrint('Error initializing camera: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Camera initialization failed')),
      );
    }
  }
  
  Future<void> _switchCamera() async {
    if (_cameras == null || _cameras!.length < 2) return;
    _activeCameraIndex = (_activeCameraIndex + 1) % _cameras!.length;
    final selected = _cameras![_activeCameraIndex];
    try {
      await _cameraController?.dispose();
      _cameraController = CameraController(
        selected,
        ResolutionPreset.medium,
      );
      await _cameraController!.initialize();
      if (!mounted) return;
      setState(() {
        _isCameraInitialized = true;
      });
      if (!_isRecordingVideo) {
        _startVideoRecording();
      }
    } catch (e) {
      debugPrint('Unable to switch camera: $e');
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _micAnimationController.dispose();
    _buttonController.dispose();
    _textController.dispose();
    _scrollController.dispose();
    _questionDeliveryTimer?.cancel();
    _autoListenResumeTimer?.cancel();
    _tts?.stop();
    _cameraController?.dispose();
    _videoMetricsSubscription?.cancel();
    _audioMetricsSubscription?.cancel();
    _videoAnalyzer?.dispose();
    _audioAnalyzer?.dispose();
    super.dispose();
  }

  Future<void> _fetchAIQuestions() async {
    setState(() {
      _questionsLoading = true;
    });

    try {
      final generatedQuestions = await AIQuestionService.generateQuestions(
        widget.config,
        count: 5,
      );
      setState(() {
        _questions = generatedQuestions;
        _questionsLoading = false;
      });
      _startInterviewFlow();
    } catch (e) {
      setState(() {
        _questionsLoading = false;
        _loadError = 'Unable to generate questions. Please check your network and server configuration.';
      });
    }
  }

  void _startInterviewFlow() {
    if (_questions.isEmpty) return;
    final intro =
        'Welcome to your ${widget.config.jobRole} interview! I\'ll ask ${_questions.length} questions. Respond naturally and I\'ll follow up like a real interviewer.';
    _addMessage(intro, false);
    _speakIfSupported(intro);
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted) {
        _deliverQuestion(_currentQuestionIndex);
      }
    });
  }

  void _addMessage(String text, bool isUser) {
    setState(() {
      _messages.add(ChatMessage(
        text: text,
        isUser: isUser,
        timestamp: DateTime.now(),
      ));
    });
    
    // Auto scroll to bottom
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _submitAnswer({bool autoSubmitted = false}) async {
    if (_questions.isEmpty) return;
    
    if (!autoSubmitted) {
      _buttonController.forward().then((_) => _buttonController.reverse());
    }
    
    _pendingAutoSubmit = false;
    if (_supportsVoiceFlow) {
      _stopAutoListening();
    }
    
    String answer;
    if (_supportsVoiceFlow) {
      answer = _currentAnswer.trim();
      if (answer.isEmpty) {
        answer = _textController.text.trim();
      }
    } else {
      answer = _textController.text.trim();
    }
    
    if (answer.isEmpty) {
      if (_supportsVoiceFlow) {
        _scheduleAutoListening();
      }
      return;
    }
    
    final currentQuestion = _questions[_currentQuestionIndex];
    
    setState(() {
      _isLoading = true;
    });
    
    _addMessage(answer, true);
    
    _textController.clear();
    _currentAnswer = '';
    
    try {
      JobRole jobRole = JobRole.softwareEngineer;
      for (final role in JobRole.values) {
        if (role.displayName.toLowerCase() == widget.config.jobRole.toLowerCase()) {
          jobRole = role;
          break;
        }
      }
      
      final evaluation = await AIQuestionService.evaluateAnswer(
        question: currentQuestion.questionText,
        userAnswer: answer,
        jobRole: jobRole,
        interviewType: widget.config.interviewType,
        difficultyLevel: widget.config.difficultyLevel,
      );
      
      final score = (evaluation['score'] as num).toDouble();
      
      List<String> _safeList(dynamic value) {
        if (value == null) return [];
        if (value is List) return value.map((e) => e.toString()).toList();
        if (value is String) {
          if (value.contains('\n')) {
            return value.split('\n').where((s) => s.trim().isNotEmpty).toList();
          }
          return [value];
        }
        return [];
      }
      
      // Get real-time analysis metrics
      final videoMetrics = _videoAnalyzer?.getCurrentMetrics();
      final audioMetrics = _audioAnalyzer?.getCurrentMetrics();
      
      // Create combined metrics
      final combinedMetrics = CombinedMetrics(
        videoMetrics: videoMetrics,
        audioMetrics: audioMetrics,
        llmSemanticScore: score / 10.0, // Convert 0-10 score to 0-1
      );
      
      // Get analysis data for feedback
      final analysisData = combinedMetrics.toFeedbackMap();
      
      _answersAndEvaluations.add({
        'question': currentQuestion.questionText,
        'answer': answer,
        'score': score,
        'feedback': evaluation['feedback'] ?? '',
        'strengths': _safeList(evaluation['strengths']) + _safeList(analysisData['strengths']),
        'improvements': _safeList(evaluation['improvements']) + _safeList(analysisData['improvements']),
        'suggestions': _safeList(evaluation['suggestions']) + _safeList(analysisData['suggestions']),
        'videoAnalysis': videoMetrics?.toMap(),
        'audioAnalysis': audioMetrics?.toMap(),
        'combinedMetrics': analysisData,
      });
      
      AIQuestionService.saveAttempt(
        question: currentQuestion.questionText,
        answer: answer,
        score: score,
        feedback: evaluation['feedback'] ?? '',
        jobRole: jobRole,
        interviewType: widget.config.interviewType,
        difficultyLevel: widget.config.difficultyLevel,
      );
      
      final conversationalFeedback = evaluation['feedback'] ??
          'Thanks for the answer. Could you expand on the impact next time?';
      _addMessage(conversationalFeedback, false);
      if (_supportsVoiceFlow) {
        _speakIfSupported(conversationalFeedback);
      }
      
      _maybeScheduleFollowUp(answer, currentQuestion, jobRole);
      
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      _advanceToNextQuestion();
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
      _answersAndEvaluations.add({
        'question': currentQuestion.questionText,
        'answer': answer,
        'score': 0.0,
        'feedback': 'Unable to evaluate answer.',
        'strengths': [],
        'improvements': [],
        'suggestions': [],
      });
      _addMessage('I had trouble reviewing that answer, but let\'s keep going.', false);
      _advanceToNextQuestion();
    }
  }
  
  void _startListening() {
    if (_isLoading || !_speechAvailable) return;
    if (_isRecording) {
      _stopAutoListening();
      return;
    }
    _startAutoListening();
  }
  
  Future<void> _captureVideoFrame() async {
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      try {
        final XFile image = await _cameraController!.takePicture();
        setState(() {
          _capturedImage = image;
          _recordedVideoFrames.add(image);
          if (_recordedVideoFrames.length > 20) {
            _recordedVideoFrames.removeAt(0);
          }
        });
      } catch (e) {
        print('Error capturing video frame: $e');
      }
    }
  }

  Future<void> _startVideoRecording() async {
    if (_isLoading) return;
    if (_cameraController != null && _cameraController!.value.isInitialized) {
      setState(() {
        _isRecordingVideo = true;
        _recordedVideoFrames.clear();
      });
      
      // Capture frames periodically during recording
      _captureVideoFrame();
      Timer.periodic(const Duration(seconds: 2), (timer) {
        if (!_isRecordingVideo || !mounted) {
          timer.cancel();
          return;
        }
        _captureVideoFrame();
      });
    }
  }

  void _stopVideoRecording() {
    setState(() {
      _isRecordingVideo = false;
    });
  }
  
  void _completeInterview() {
    if (_isInterviewComplete) return;
    _pendingAutoSubmit = false;
    if (_supportsVoiceFlow) {
      _stopAutoListening();
    }
    
    setState(() {
      _isInterviewComplete = true;
      _isLoading = false;
      _isTyping = false;
    });
    
    // Calculate overall score
    double totalScore = 0.0;
    for (var eval in _answersAndEvaluations) {
      totalScore += (eval['score'] as num).toDouble();
    }
    final averageScore = _answersAndEvaluations.isEmpty 
        ? 0.0 
        : totalScore / _answersAndEvaluations.length;
    final finalScore = (averageScore * 10).round(); // Convert to 0-100 scale
    
    // Show completion message
    _addMessage('Thank you! You have completed the interview. Let me analyze your performance...', false);
    
    // Navigate to feedback screen after brief delay
    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        Navigator.pushReplacement(
          context,
          RouteTransitions.fadeScaleRoute(
            FeedbackScreen(
              config: widget.config,
              score: finalScore,
              totalQuestions: _questions.length,
              answersAndEvaluations: _answersAndEvaluations,
            ),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final gradient = isDark ? AppTheme.primaryGradient : AppTheme.lightPrimaryGradient;
    
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: gradient,
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildAppBar(),
              Expanded(
                child: _buildContent(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor;
    final borderColor = isDark ? AppTheme.borderColor : AppTheme.lightBorderColor;
    final textColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final backButtonColor = isDark 
        ? Colors.white.withValues(alpha: 0.25) 
        : AppTheme.lightTextPrimary.withValues(alpha: 0.1);
    final iconColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingXL,
        vertical: AppConstants.paddingL,
      ),
      decoration: BoxDecoration(
        color: surfaceColor.withOpacity(0.3),
        border: Border(
          bottom: BorderSide(
            color: borderColor.withOpacity(0.2),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Back button
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: backButtonColor,
                borderRadius: BorderRadius.circular(AppConstants.radiusM),
                border: Border.all(color: borderColor.withOpacity(0.3)),
              ),
              child: Icon(
                Icons.arrow_back,
                color: iconColor,
                size: 22,
              ),
            ),
          ),
          
          const SizedBox(width: AppConstants.paddingM),
          
          // Title with mode indicator
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${widget.config.jobRole} Interview',
                  style: TextStyle(
                    fontSize: ResponsiveUtils.getResponsiveFontSize(
                      context,
                      mobile: 18.0,
                      tablet: 22.0,
                      desktop: 26.0,
                    ),
                    fontWeight: FontWeight.w800,
                    color: textColor,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  widget.config.interviewMode.displayName,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: primaryColor,
                  ),
                ),
              ],
            ),
          ),
          
          // Progress indicator
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppConstants.paddingM,
              vertical: AppConstants.paddingS,
            ),
            decoration: BoxDecoration(
              color: primaryColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(AppConstants.radiusM),
              border: Border.all(
                color: primaryColor,
                width: 1,
              ),
            ),
            child: Text(
              '${_currentQuestionIndex + 1}/${_questions.length}',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_questionsLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
            ),
            const SizedBox(height: AppConstants.paddingL),
            Text(
              'Generating your personalized questions...',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      );
    }

    if (_loadError != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: AppTheme.errorColor,
            ),
            const SizedBox(height: AppConstants.paddingL),
            Text(
              _loadError!,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.errorColor,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppConstants.paddingL),
            ElevatedButton(
              onPressed: _fetchAIQuestions,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Chat messages area
        Expanded(
          child: _buildMessagesArea(),
        ),
        
        // Input area based on mode
        if (widget.config.interviewMode == InterviewMode.text)
          _buildTextInputArea()
        else if (widget.config.interviewMode == InterviewMode.voice)
          _buildVoiceInputArea()
        else
          _buildVideoInputArea(),
      ],
    );
  }

  Widget _buildMessagesArea() {
    final extraItems = _showAssistantIndicator ? 1 : 0;
    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(AppConstants.paddingL),
      itemCount: _messages.length + extraItems,
      itemBuilder: (context, index) {
        if (index >= _messages.length && _showAssistantIndicator) {
          return _buildAssistantIndicator();
        }
        return _buildMessageBubble(_messages[index]);
      },
    );
  }

  Widget _buildMessageBubble(ChatMessage message) {
    final isUser = message.isUser;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppConstants.paddingM),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        child: Container(
          padding: const EdgeInsets.all(AppConstants.paddingM),
          decoration: BoxDecoration(
            color: isUser 
                ? primaryColor 
                : (isDark 
                    ? AppTheme.surfaceColor.withValues(alpha: 0.5) 
                    : Colors.grey.shade100),
            borderRadius: BorderRadius.circular(AppConstants.radiusM),
            border: isUser ? null : Border.all(
              color: isDark 
                  ? AppTheme.borderColor.withValues(alpha: 0.3) 
                  : Colors.grey.shade300,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (!isUser)
                Row(
                  children: [
                    Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: primaryColor,
                      ),
                      child: const Icon(
                        Icons.psychology,
                        size: 16,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: AppConstants.paddingS),
                    Text(
                      'Interviewer',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: primaryColor,
                      ),
                    ),
                  ],
                ),
              if (!isUser)
                const SizedBox(height: AppConstants.paddingS),
              Text(
                message.text,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isUser ? FontWeight.w600 : FontWeight.w500,
                  color: isUser ? Colors.white : textPrimary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAssistantIndicator() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? AppTheme.textPrimary : AppTheme.lightTextPrimary;
    final indicatorColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppConstants.paddingM),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        child: GlassContainer(
          padding: const EdgeInsets.all(AppConstants.paddingM),
          isStrong: true,
          child: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  valueColor: AlwaysStoppedAnimation<Color>(indicatorColor),
                ),
              ),
              const SizedBox(width: AppConstants.paddingM),
              Expanded(
                child: Text(
                  _assistantStatusMessage,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: textColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextInputArea() {
    final canSend = !_isLoading;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor;
    final borderColor = isDark ? AppTheme.borderColor : AppTheme.lightBorderColor;
    final textPrimary = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      decoration: BoxDecoration(
        color: isDark 
            ? surfaceColor.withValues(alpha: 0.3) 
            : Colors.white,
        border: Border(
          top: BorderSide(
            color: borderColor.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingM,
                vertical: AppConstants.paddingS,
              ),
              decoration: BoxDecoration(
                color: isDark 
                    ? AppTheme.surfaceColor.withValues(alpha: 0.5) 
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(AppConstants.radiusM),
                border: Border.all(
                  color: borderColor.withValues(alpha: 0.3),
                ),
              ),
              child: TextField(
                controller: _textController,
                maxLines: null,
                keyboardType: TextInputType.multiline,
                readOnly: _isLoading,
                style: TextStyle(
                  color: textPrimary,
                  fontSize: 16,
                ),
                decoration: InputDecoration(
                  hintText: 'Type your answer...',
                  hintStyle: TextStyle(
                    color: textSecondary,
                  ),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                ),
                onSubmitted: (_) => _submitAnswer(),
              ),
            ),
          ),
          const SizedBox(width: AppConstants.paddingM),
          ScaleTransition(
            scale: _buttonScaleAnimation,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: canSend ? AppTheme.primaryColor : AppTheme.textTertiary,
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: (canSend ? AppTheme.primaryColor : AppTheme.textTertiary)
                        .withOpacity(0.3),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: IconButton(
                onPressed: canSend ? _submitAnswer : null,
                icon: const Icon(
                  Icons.send,
                  color: Colors.white,
                  size: 24,
                ),
                padding: EdgeInsets.zero,
                splashRadius: 25,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVoiceInputArea() {
    final micEnabled = _speechAvailable && !_isLoading;
    final canSubmit = !_isLoading && _currentAnswer.isNotEmpty;
    final micGlow = (_lastSoundLevel / 25).clamp(0.0, 0.6);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor;
    final borderColor = isDark ? AppTheme.borderColor : AppTheme.lightBorderColor;
    final textPrimary = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      decoration: BoxDecoration(
        color: isDark 
            ? surfaceColor.withValues(alpha: 0.3) 
            : Colors.white,
        border: Border(
          top: BorderSide(
            color: borderColor.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          // Live Analysis Badge
          if (_currentAudioMetrics != null)
            Container(
              margin: const EdgeInsets.only(bottom: AppConstants.paddingM),
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingM,
                vertical: AppConstants.paddingS,
              ),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(AppConstants.radiusM),
                border: Border.all(
                  color: AppTheme.primaryColor,
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppConstants.paddingS),
                  const Text(
                    'Live Analysis',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          
          // Real-time Audio Metrics
          if (_currentAudioMetrics != null)
            _buildAudioMetricsDisplay(_currentAudioMetrics!),
          
          // Speech recognition status
          if (_isRecording)
            Container(
              padding: const EdgeInsets.all(AppConstants.paddingM),
              margin: const EdgeInsets.only(bottom: AppConstants.paddingM),
              decoration: BoxDecoration(
                color: AppTheme.errorColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(AppConstants.radiusM),
                border: Border.all(
                  color: AppTheme.errorColor,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: AppTheme.errorColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppConstants.paddingS),
                  const Text(
                    'Listening...',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          
          // Transcribed text
          if (_currentAnswer.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppConstants.paddingM),
              margin: const EdgeInsets.only(bottom: AppConstants.paddingM),
              decoration: BoxDecoration(
                color: isDark 
                    ? surfaceColor.withValues(alpha: 0.5) 
                    : Colors.grey.shade100,
                borderRadius: BorderRadius.circular(AppConstants.radiusM),
                border: Border.all(
                  color: borderColor.withValues(alpha: 0.3),
                ),
              ),
              child: Text(
                _currentAnswer,
                style: TextStyle(
                  color: textPrimary,
                  fontSize: 16,
                ),
              ),
            ),
          
          // Controls
          Row(
            children: [
              // Microphone button
              ScaleTransition(
                scale: _micScaleAnimation,
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: _isRecording
                        ? AppTheme.errorColor
                        : (micEnabled ? AppTheme.primaryColor : AppTheme.textTertiary),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (_isRecording
                                ? AppTheme.errorColor
                              : (micEnabled ? AppTheme.primaryColor : AppTheme.textTertiary))
                          .withOpacity(0.3 + micGlow),
                      blurRadius: 8 + micGlow * 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: IconButton(
                    onPressed: micEnabled ? _startListening : null,
                    icon: Icon(
                      _isRecording ? Icons.stop : Icons.mic,
                      color: Colors.white,
                      size: 28,
                    ),
                    padding: EdgeInsets.zero,
                    splashRadius: 30,
                  ),
                ),
              ),
              
              const SizedBox(width: AppConstants.paddingM),
              
              // Submit button
              Expanded(
                child: ScaleTransition(
                  scale: _buttonScaleAnimation,
                  child: ElevatedButton(
                    onPressed: canSubmit ? _submitAnswer : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: canSubmit 
                          ? primaryColor 
                          : (isDark ? AppTheme.textTertiary : Colors.grey.shade300),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppConstants.radiusL),
                      ),
                    ),
                    child: const Text(
                      'Submit Answer',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVideoInputArea() {
    final allowVideoControl = _isRecordingVideo || !_isLoading;
    final canSubmit = !_isLoading &&
        (_textController.text.trim().isNotEmpty || _currentAnswer.trim().isNotEmpty);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = isDark ? AppTheme.surfaceColor : AppTheme.lightSurfaceColor;
    final borderColor = isDark ? AppTheme.borderColor : AppTheme.lightBorderColor;
    final textPrimary = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      decoration: BoxDecoration(
        color: isDark 
            ? surfaceColor.withValues(alpha: 0.3) 
            : Colors.white,
        border: Border(
          top: BorderSide(
            color: borderColor.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
      ),
      child: Column(
        children: [
          // Live Analysis Badge
          if (_currentVideoMetrics != null || _currentAudioMetrics != null)
            Container(
              margin: const EdgeInsets.only(bottom: AppConstants.paddingM),
              padding: const EdgeInsets.symmetric(
                horizontal: AppConstants.paddingM,
                vertical: AppConstants.paddingS,
              ),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.2),
                borderRadius: BorderRadius.circular(AppConstants.radiusM),
                border: Border.all(
                  color: AppTheme.primaryColor,
                  width: 1,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: AppConstants.paddingS),
                  const Text(
                    'Live Analysis',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          
          // Real-time Video Metrics
          if (_currentVideoMetrics != null)
            _buildVideoMetricsDisplay(_currentVideoMetrics!),
          
          // Camera preview or captured image
          Container(
            height: 200,
            margin: const EdgeInsets.only(bottom: AppConstants.paddingM),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(AppConstants.radiusM),
              border: _isRecordingVideo 
                  ? Border.all(color: AppTheme.errorColor, width: 3)
                  : null,
            ),
            child: Stack(
              children: [
                _isCameraInitialized
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(AppConstants.radiusM),
                        child: CameraPreview(_cameraController!),
                      )
                    : Center(
                        child: Text(
                          'Camera not available',
                          style: TextStyle(
                            color: AppTheme.textTertiary,
                            fontSize: 16,
                          ),
                        ),
                      ),
                if (_isRecordingVideo)
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.errorColor,
                        borderRadius: BorderRadius.circular(AppConstants.radiusS),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'REC',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (_cameras != null && (_cameras!.length > 1))
                  Positioned(
                    bottom: 8,
                    right: 8,
                    child: _buildCameraSwitchButton(),
                  ),
              ],
            ),
          ),
          
          // Controls
          Row(
            children: [
              // Video recording button
              ScaleTransition(
                scale: _buttonScaleAnimation,
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: _isRecordingVideo
                        ? AppTheme.errorColor
                        : (allowVideoControl ? AppTheme.primaryColor : AppTheme.textTertiary),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (_isRecordingVideo
                                ? AppTheme.errorColor
                                : (allowVideoControl ? AppTheme.primaryColor : AppTheme.textTertiary))
                            .withOpacity(0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: IconButton(
                    onPressed: allowVideoControl
                        ? (_isRecordingVideo ? _stopVideoRecording : _startVideoRecording)
                        : null,
                    icon: Icon(
                      _isRecordingVideo ? Icons.stop : Icons.videocam,
                      color: Colors.white,
                      size: 28,
                    ),
                    padding: EdgeInsets.zero,
                    splashRadius: 30,
                  ),
                ),
              ),
              
              const SizedBox(width: AppConstants.paddingM),
              
              // Text input
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.paddingM,
                    vertical: AppConstants.paddingS,
                  ),
                  decoration: BoxDecoration(
                    color: isDark 
                        ? AppTheme.surfaceColor.withValues(alpha: 0.5) 
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(AppConstants.radiusM),
                    border: Border.all(
                      color: borderColor.withValues(alpha: 0.3),
                    ),
                  ),
                  child: TextField(
                    controller: _textController,
                    maxLines: null,
                    keyboardType: TextInputType.multiline,
                    readOnly: _isLoading,
                    style: TextStyle(
                      color: textPrimary,
                      fontSize: 16,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Type your answer...',
                      hintStyle: TextStyle(
                        color: textSecondary,
                      ),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                    onSubmitted: (_) => _submitAnswer(),
                  ),
                ),
              ),
              
              const SizedBox(width: AppConstants.paddingM),
              
              // Submit button
              ScaleTransition(
                scale: _buttonScaleAnimation,
                child: Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: canSubmit 
                        ? primaryColor 
                        : (isDark ? AppTheme.textTertiary : Colors.grey.shade300),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: (canSubmit ? primaryColor : (isDark ? AppTheme.textTertiary : Colors.grey.shade300))
                            .withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: IconButton(
                    onPressed: canSubmit ? _submitAnswer : null,
                    icon: const Icon(
                      Icons.send,
                      color: Colors.white,
                      size: 24,
                    ),
                    padding: EdgeInsets.zero,
                    splashRadius: 25,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
  
  Widget _buildCameraSwitchButton() {
    return GestureDetector(
      onTap: _switchCamera,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.4),
          borderRadius: BorderRadius.circular(AppConstants.radiusM),
          border: Border.all(color: Colors.white24),
        ),
        child: const Icon(
          Icons.cameraswitch,
          color: Colors.white,
        ),
      ),
    );
  }

  Widget _buildVideoMetricsDisplay(VideoMetrics metrics) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppConstants.paddingM),
      padding: const EdgeInsets.all(AppConstants.paddingM),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor.withOpacity(0.5),
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        border: Border.all(
          color: AppTheme.borderColor.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Video Analysis',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppConstants.paddingS),
          Row(
            children: [
              Expanded(
                child: _buildMetricItem(
                  'Eye Contact',
                  metrics.eyeContactScore,
                  Icons.remove_red_eye,
                ),
              ),
              const SizedBox(width: AppConstants.paddingS),
              Expanded(
                child: _buildMetricItem(
                  'Posture',
                  metrics.postureScore,
                  Icons.straighten,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.paddingS),
          Row(
            children: [
              Expanded(
                child: _buildMetricItem(
                  'Head Pose',
                  metrics.headPoseScore,
                  Icons.face,
                ),
              ),
              const SizedBox(width: AppConstants.paddingS),
              Expanded(
                child: _buildMetricItem(
                  'Smile',
                  metrics.smileScore,
                  Icons.sentiment_satisfied,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAudioMetricsDisplay(AudioMetrics metrics) {
    return Container(
      margin: const EdgeInsets.only(bottom: AppConstants.paddingM),
      padding: const EdgeInsets.all(AppConstants.paddingM),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor.withOpacity(0.5),
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        border: Border.all(
          color: AppTheme.borderColor.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Audio Analysis',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: AppConstants.paddingS),
          Row(
            children: [
              Expanded(
                child: _buildMetricItem(
                  'Volume',
                  metrics.rmsVolume,
                  Icons.volume_up,
                ),
              ),
              const SizedBox(width: AppConstants.paddingS),
              Expanded(
                child: _buildMetricItem(
                  'Clarity',
                  1.0 - metrics.silencePercentage,
                  Icons.graphic_eq,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.paddingS),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(AppConstants.paddingS),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceColor.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(AppConstants.radiusS),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.speed,
                            size: 16,
                            color: Colors.white70,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Speech Rate',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${metrics.speechRate.toStringAsFixed(0)} WPM',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: AppConstants.paddingS),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(AppConstants.paddingS),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceColor.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(AppConstants.radiusS),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.chat_bubble_outline,
                            size: 16,
                            color: Colors.white70,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Filler Words',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.white70,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${metrics.fillerWords}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricItem(String label, double value, IconData icon) {
    final color = value > 0.7
        ? Colors.green
        : value > 0.4
            ? Colors.orange
            : Colors.red;
    
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingS),
      decoration: BoxDecoration(
        color: AppTheme.surfaceColor.withOpacity(0.3),
        borderRadius: BorderRadius.circular(AppConstants.radiusS),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: Colors.white70),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.white70,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: value,
                    backgroundColor: Colors.white.withOpacity(0.2),
                    valueColor: AlwaysStoppedAnimation<Color>(color),
                    minHeight: 6,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${(value * 100).toStringAsFixed(0)}%',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}