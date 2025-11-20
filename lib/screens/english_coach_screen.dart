import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:flutter_tts/flutter_tts.dart';
import '../constants/app_constants.dart';
import '../theme/app_theme.dart';
import '../utils/responsive_utils.dart';
import '../widgets/glass_container.dart';
import '../services/ai_question_service.dart';

class EnglishCoachScreen extends StatefulWidget {
  const EnglishCoachScreen({super.key});

  @override
  State<EnglishCoachScreen> createState() => _EnglishCoachScreenState();
}

enum EnglishCoachTab { grammar, vocabulary, phrases }

class _EnglishCoachScreenState extends State<EnglishCoachScreen>
    with TickerProviderStateMixin {
  EnglishCoachTab _selectedTab = EnglishCoachTab.grammar;
  final TextEditingController _grammarTextController = TextEditingController();
  Map<String, dynamic>? _grammarAnalysisResult;
  bool _isAnalyzing = false;
  String? _error;
  List<String> _recentInterviewTips = [];
  bool _recentTipsLoaded = false;
  
  // Speech to text
  stt.SpeechToText? _speech;
  bool _isListening = false;
  bool _speechAvailable = false;
  
  // Text to speech
  FlutterTts? _tts;
  bool _ttsReady = false;
  
  // Vocabulary state
  int _currentVocabularyCard = 0;
  bool _showDefinition = false;
  List<Map<String, String>> _vocabularyCards = [];
  Set<int> _viewedVocabularyCards = {}; // Track viewed cards
  static const int _initialVocabularyCount = 10;
  
  // Base vocabulary pool (unlimited)
  static const List<Map<String, String>> _vocabularyPool = [
    {'word': 'Articulate', 'definition': 'To express clearly and effectively'},
    {'word': 'Eloquent', 'definition': 'Fluent and persuasive in speaking or writing'},
    {'word': 'Coherent', 'definition': 'Logical and consistent'},
    {'word': 'Concise', 'definition': 'Brief and to the point'},
    {'word': 'Proficient', 'definition': 'Competent or skilled in doing something'},
    {'word': 'Versatile', 'definition': 'Able to adapt to many different functions'},
    {'word': 'Initiative', 'definition': 'The ability to assess and initiate things independently'},
    {'word': 'Collaborative', 'definition': 'Produced by or involving two or more parties working together'},
    {'word': 'Innovative', 'definition': 'Featuring new methods; advanced and original'},
    {'word': 'Resilient', 'definition': 'Able to withstand or recover quickly from difficult conditions'},
    {'word': 'Diligent', 'definition': 'Having or showing care and conscientiousness in work'},
    {'word': 'Meticulous', 'definition': 'Showing great attention to detail'},
    {'word': 'Pragmatic', 'definition': 'Dealing with things in a practical way'},
    {'word': 'Strategic', 'definition': 'Relating to the identification of long-term goals'},
    {'word': 'Analytical', 'definition': 'Relating to or using analysis or logical reasoning'},
    {'word': 'Adaptable', 'definition': 'Able to adjust to new conditions'},
    {'word': 'Proactive', 'definition': 'Creating or controlling a situation rather than just responding'},
    {'word': 'Resourceful', 'definition': 'Having the ability to find quick and clever ways to overcome difficulties'},
    {'word': 'Tenacious', 'definition': 'Tending to keep a firm hold of something; persistent'},
    {'word': 'Empathetic', 'definition': 'Showing an ability to understand and share feelings'},
    {'word': 'Diplomatic', 'definition': 'Having or showing skill in dealing with people'},
    {'word': 'Assertive', 'definition': 'Having or showing a confident and forceful personality'},
    {'word': 'Charismatic', 'definition': 'Exercising a compelling charm'},
    {'word': 'Persuasive', 'definition': 'Good at persuading someone to do or believe something'},
    {'word': 'Insightful', 'definition': 'Having or showing an accurate understanding'},
    {'word': 'Visionary', 'definition': 'Thinking about or planning the future with imagination'},
    {'word': 'Methodical', 'definition': 'Done according to a systematic or established procedure'},
    {'word': 'Systematic', 'definition': 'Done or acting according to a fixed plan'},
    {'word': 'Thorough', 'definition': 'Complete with regard to every detail'},
    {'word': 'Precise', 'definition': 'Marked by exactness and accuracy'},
  ];
  
  // Phrases data (unlimited pool)
  List<Map<String, String>> _businessPhrases = [];
  static const List<Map<String, String>> _phrasesPool = [
    {
      'phrase': "Let's circle back on this",
      'meaning': "Let's discuss this again later"
    },
    {
      'phrase': "I'll ping you",
      'meaning': "I'll contact you"
    },
    {
      'phrase': "Let's touch base",
      'meaning': "Let's have a brief meeting"
    },
    {
      'phrase': "Can you loop me in?",
      'meaning': "Can you include me in the conversation?"
    },
    {
      'phrase': "Let's take this offline",
      'meaning': "Let's discuss this privately or later"
    },
    {
      'phrase': "I'll follow up on this",
      'meaning': "I'll check on this and get back to you"
    },
    {
      'phrase': "Let's align on this",
      'meaning': "Let's make sure we agree on this"
    },
    {
      'phrase': "Can we sync up?",
      'meaning': "Can we have a meeting to coordinate?"
    },
    {
      'phrase': "Let's put a pin in it",
      'meaning': "Let's pause this discussion for now"
    },
    {
      'phrase': "I'll keep you in the loop",
      'meaning': "I'll keep you informed about progress"
    },
    {
      'phrase': "Let's brainstorm this",
      'meaning': "Let's generate creative ideas together"
    },
    {
      'phrase': "Can you give me a heads up?",
      'meaning': "Can you give me advance notice?"
    },
    {
      'phrase': "Let's break this down",
      'meaning': "Let's analyze this step by step"
    },
    {
      'phrase': "I'll run this by the team",
      'meaning': "I'll discuss this with the team"
    },
    {
      'phrase': "Let's table this for now",
      'meaning': "Let's postpone this discussion"
    },
    {
      'phrase': "Can you ballpark this?",
      'meaning': "Can you give me a rough estimate?"
    },
    {
      'phrase': "Let's drill down into this",
      'meaning': "Let's examine this in detail"
    },
    {
      'phrase': "I'll flag this for you",
      'meaning': "I'll bring this to your attention"
    },
    {
      'phrase': "Let's double-click on this",
      'meaning': "Let's examine this more closely"
    },
    {
      'phrase': "Can you walk me through this?",
      'meaning': "Can you explain this step by step?"
    },
  ];
  
  final List<Map<String, String>> _quickLessons = [
    {
      'title': 'Email Etiquette',
      'description': 'Learn professional email phrases and formats'
    },
    {
      'title': 'Meeting Phrases',
      'description': 'Common phrases used in business meetings'
    },
    {
      'title': 'Presentation Skills',
      'description': 'How to present ideas clearly and confidently'
    },
    {
      'title': 'Small Talk',
      'description': 'Professional small talk for networking events'
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadRecentInterviewTips();
    _initSpeech();
    _initTts();
    _initializeVocabularyCards();
    _initializePhrases();
  }
  
  void _initializeVocabularyCards() {
    _vocabularyCards = List.from(_vocabularyPool.take(_initialVocabularyCount));
    _viewedVocabularyCards.clear();
    _currentVocabularyCard = 0;
    _showDefinition = false;
  }
  
  void _initializePhrases() {
    _businessPhrases = List.from(_phrasesPool);
  }
  
  void _refreshVocabularyCards() {
    // Shuffle and get new 10 cards
    final shuffled = List<Map<String, String>>.from(_vocabularyPool)..shuffle();
    _vocabularyCards = shuffled.take(_initialVocabularyCount).toList();
    _viewedVocabularyCards.clear();
    _currentVocabularyCard = 0;
    _showDefinition = false;
    setState(() {});
  }
  
  void _loadMorePhrases() {
    // Add more phrases from pool (shuffled)
    final shuffled = List<Map<String, String>>.from(_phrasesPool)..shuffle();
    final currentPhraseTexts = _businessPhrases.map((p) => p['phrase']).toSet();
    final newPhrases = shuffled.where((p) => !currentPhraseTexts.contains(p['phrase'])).take(5).toList();
    _businessPhrases.addAll(newPhrases);
    setState(() {});
  }

  @override
  void dispose() {
    _grammarTextController.dispose();
    _speech?.stop();
    _tts?.stop();
    super.dispose();
  }

  Future<void> _initSpeech() async {
    _speech = stt.SpeechToText();
    _speechAvailable = await _speech!.initialize(
      onStatus: (status) {
        if (mounted) {
          setState(() {
            _isListening = status == 'listening';
          });
        }
      },
      onError: (error) {
        if (mounted) {
          setState(() {
            _isListening = false;
          });
        }
      },
    );
    if (mounted) setState(() {});
  }

  Future<void> _initTts() async {
    try {
      _tts = FlutterTts();
      await _tts!.setLanguage('en-US');
      await _tts!.setSpeechRate(0.5);
      await _tts!.setVolume(1.0);
      await _tts!.setPitch(1.0);
      setState(() {
        _ttsReady = true;
      });
    } catch (e) {
      debugPrint('TTS initialization failed: $e');
    }
  }

  Future<void> _startListening() async {
    if (!_speechAvailable || _speech == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Speech recognition not available')),
      );
      return;
    }

    if (_isListening) {
      await _speech!.stop();
      setState(() {
        _isListening = false;
      });
      return;
    }

    try {
      await _speech!.listen(
        onResult: (result) {
          if (result.finalResult) {
            setState(() {
              _grammarTextController.text = result.recognizedWords;
              _isListening = false;
            });
          }
        },
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
        partialResults: true,
      );
      setState(() {
        _isListening = true;
      });
    } catch (e) {
      debugPrint('Error starting speech recognition: $e');
      setState(() {
        _isListening = false;
      });
    }
  }

  Future<void> _speakText(String text) async {
    if (!_ttsReady || _tts == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Text-to-speech not available')),
      );
      return;
    }

    try {
      await _tts!.stop();
      await _tts!.speak(text);
    } catch (e) {
      debugPrint('Error speaking text: $e');
    }
  }

  Future<void> _loadRecentInterviewTips() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final tips = prefs.getStringList(AppConstants.recentInterviewTipsKey) ?? [];
      if (mounted) {
        setState(() {
          _recentInterviewTips = tips;
          _recentTipsLoaded = true;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _recentTipsLoaded = true;
        });
      }
    }
  }

  Future<void> _checkGrammar() async {
    final text = _grammarTextController.text.trim();
    if (text.isEmpty) {
      setState(() {
        _error = 'Please enter some text to check';
      });
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _error = null;
      _grammarAnalysisResult = null;
    });

    try {
      final result = await AIQuestionService.analyzeEnglish(text: text);
      if (mounted) {
        setState(() {
          _grammarAnalysisResult = result;
          _isAnalyzing = false;
        });
      }
    } catch (e) {
      if (mounted) {
        String errorMessage = 'Failed to check grammar. ';
        final errorStr = e.toString().toLowerCase();
        if (errorStr.contains('network') || errorStr.contains('connection')) {
          errorMessage += 'Please check your internet connection.';
        } else if (errorStr.contains('401') || errorStr.contains('unauthorized')) {
          errorMessage += 'Please sign in again.';
        } else if (errorStr.contains('503') || errorStr.contains('service')) {
          errorMessage += 'Server is temporarily unavailable. Please try again later.';
        } else {
          errorMessage += 'Please try again.';
        }
        setState(() {
          _error = errorMessage;
          _isAnalyzing = false;
        });
      }
    }
  }

  void _applyTipToGrammar(String tip) {
    setState(() {
      _selectedTab = EnglishCoachTab.grammar;
      _grammarTextController.text = 'Practice focus: $tip';
    });
  }

  void _nextVocabularyCard() {
    setState(() {
      // Mark current card as viewed
      _viewedVocabularyCards.add(_currentVocabularyCard);
      
      // Move to next card if not at the end
      if (_currentVocabularyCard < _vocabularyCards.length - 1) {
        _currentVocabularyCard++;
      }
      // If at the end, stay on last card (refresh button will appear)
      _showDefinition = false;
    });
  }

  void _previousVocabularyCard() {
    setState(() {
      _currentVocabularyCard = (_currentVocabularyCard - 1 + _vocabularyCards.length) % _vocabularyCards.length;
      _showDefinition = false;
    });
  }
  
  bool get _canRefreshVocabulary {
    // Can refresh if all cards have been viewed at least once
    return _viewedVocabularyCards.length >= _vocabularyCards.length && 
           _vocabularyCards.isNotEmpty;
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
              _buildTabBar(),
              Expanded(
                child: _buildTabContent(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final backButtonColor = isDark 
        ? Colors.white.withValues(alpha: 0.25) 
        : AppTheme.lightTextPrimary.withValues(alpha: 0.1);
    final iconColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final textColor = isDark ? Colors.white : AppTheme.lightTextPrimary;
    
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppConstants.paddingL,
        vertical: AppConstants.paddingM,
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: backButtonColor,
                borderRadius: BorderRadius.circular(AppConstants.radiusM),
              ),
              child: Icon(
                Icons.arrow_back,
                color: iconColor,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: AppConstants.paddingM),
          Text(
            'English Coach',
            style: TextStyle(
              fontSize: ResponsiveUtils.getResponsiveFontSize(
                context,
                mobile: 22.0,
                tablet: 26.0,
                desktop: 30.0,
              ),
              fontWeight: FontWeight.w800,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    final selectedBgColor = primaryColor;
    final selectedTextColor = Colors.white;
    final unselectedTextColor = isDark ? Colors.white.withValues(alpha: 0.7) : AppTheme.lightTextPrimary;
    final containerBgColor = isDark 
        ? AppTheme.surfaceColor.withValues(alpha: 0.3) 
        : AppTheme.lightCardColor;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: AppConstants.paddingL),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: containerBgColor,
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        border: isDark ? null : Border.all(
          color: AppTheme.lightBorderColor,
          width: 1,
        ),
      ),
      child: Row(
        children: [
          _buildTabButton(
            'Grammar',
            EnglishCoachTab.grammar,
            selectedBgColor,
            selectedTextColor,
            unselectedTextColor,
          ),
          _buildTabButton(
            'Vocabulary',
            EnglishCoachTab.vocabulary,
            selectedBgColor,
            selectedTextColor,
            unselectedTextColor,
          ),
          _buildTabButton(
            'Phrases',
            EnglishCoachTab.phrases,
            selectedBgColor,
            selectedTextColor,
            unselectedTextColor,
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton(
    String label,
    EnglishCoachTab tab,
    Color selectedBgColor,
    Color selectedTextColor,
    Color unselectedTextColor,
  ) {
    final isSelected = _selectedTab == tab;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _selectedTab = tab),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: isSelected ? selectedBgColor : Colors.transparent,
            borderRadius: BorderRadius.circular(AppConstants.radiusM),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                color: isSelected ? selectedTextColor : unselectedTextColor,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTabContent() {
    switch (_selectedTab) {
      case EnglishCoachTab.grammar:
        return _buildGrammarTab();
      case EnglishCoachTab.vocabulary:
        return _buildVocabularyTab();
      case EnglishCoachTab.phrases:
        return _buildPhrasesTab();
    }
  }

  Widget _buildGrammarTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark 
        ? AppTheme.surfaceColor.withValues(alpha: 0.3) 
        : Colors.white;
    final textPrimary = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_recentInterviewTips.isNotEmpty) ...[
            _buildRecentInterviewTipsCard(),
            const SizedBox(height: AppConstants.paddingL),
          ],
          
          // Grammar Checker Section
          Container(
            padding: const EdgeInsets.all(AppConstants.paddingL),
            decoration: BoxDecoration(
              color: cardBgColor,
              borderRadius: BorderRadius.circular(AppConstants.radiusL),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.chat_bubble_outline,
                      color: primaryColor,
                      size: 24,
                    ),
                    const SizedBox(width: AppConstants.paddingS),
                    Text(
                      'Grammar Checker',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: textPrimary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.paddingL),
                Container(
                  padding: const EdgeInsets.all(AppConstants.paddingL),
                  decoration: BoxDecoration(
                    color: isDark 
                        ? AppTheme.surfaceColor.withValues(alpha: 0.5) 
                        : AppTheme.lightSurfaceColor,
                    borderRadius: BorderRadius.circular(AppConstants.radiusM),
                    border: isDark ? null : Border.all(
                      color: AppTheme.lightBorderColor,
                      width: 1,
                    ),
                  ),
                  child: TextField(
                    controller: _grammarTextController,
                    maxLines: 4,
                    style: TextStyle(color: textPrimary),
                    decoration: InputDecoration(
                      hintText: 'Type or speak your sentence here...',
                      hintStyle: TextStyle(color: textSecondary),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(height: AppConstants.paddingM),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _isAnalyzing ? null : _checkGrammar,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppConstants.radiusM),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.send, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Check Grammar',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: AppConstants.paddingM),
                    IconButton(
                      onPressed: _startListening,
                      icon: Icon(
                        _isListening ? Icons.mic : Icons.mic_none,
                        color: _isListening ? AppTheme.errorColor : textSecondary,
                      ),
                      iconSize: 28,
                    ),
                    IconButton(
                      onPressed: () => _speakText(_grammarTextController.text),
                      icon: Icon(
                        Icons.volume_up,
                        color: textSecondary,
                      ),
                      iconSize: 28,
                    ),
                  ],
                ),
                if (_error != null) ...[
                  const SizedBox(height: AppConstants.paddingM),
                  Text(
                    _error!,
                    style: TextStyle(color: AppTheme.errorColor, fontSize: 14),
                  ),
                ],
                if (_isAnalyzing) ...[
                  const SizedBox(height: AppConstants.paddingM),
                  Center(
                    child: CircularProgressIndicator(color: primaryColor),
                  ),
                ],
                if (_grammarAnalysisResult != null) ...[
                  const SizedBox(height: AppConstants.paddingL),
                  _buildGrammarResults(),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppConstants.paddingXL),
          // Practice Exercises Section
          Text(
            'Practice Exercises',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: AppConstants.paddingL),
          _buildPracticeExercise(
            incorrect: "I have been working here since five years.",
            correct: "I have been working here for five years.",
            rule: "Use 'for' with duration, 'since' with starting point.",
          ),
          const SizedBox(height: AppConstants.paddingM),
          _buildPracticeExercise(
            incorrect: "She don't like coffee.",
            correct: "She doesn't like coffee.",
            rule: "Use 'doesn't' with third person singular (he/she/it).",
          ),
        ],
      ),
    );
  }

  Widget _buildPracticeExercise({
    required String incorrect,
    required String correct,
    required String rule,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark 
        ? AppTheme.surfaceColor.withValues(alpha: 0.3) 
        : AppTheme.lightCardColor;
    final textPrimary = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(AppConstants.radiusL),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppTheme.errorColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.close, color: Colors.white, size: 16),
              ),
              const SizedBox(width: AppConstants.paddingS),
              Expanded(
                child: Text(
                  incorrect,
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.paddingM),
          Row(
            children: [
              Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: AppTheme.successColor,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.check, color: Colors.white, size: 16),
              ),
              const SizedBox(width: AppConstants.paddingS),
              Expanded(
                child: Text(
                  correct,
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.paddingM),
          Row(
            children: [
              Icon(Icons.lightbulb_outline, color: AppTheme.warningColor, size: 20),
              const SizedBox(width: AppConstants.paddingS),
              Expanded(
                child: Text(
                  rule,
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGrammarResults() {
    final result = _grammarAnalysisResult!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? Colors.white : AppTheme.lightTextPrimary;
    
    // Get grammar errors
    final grammarErrors = result['grammar_errors'];
    final List<dynamic> errors = grammarErrors is List ? grammarErrors : [];
    
    // Get scores
    final grammarScore = (result['grammar_score'] ?? 7.5) as num;
    final fluencyScore = (result['fluency_score'] ?? 7.5) as num;
    final vocabularyLevel = result['vocabulary_level'] ?? 'intermediate';
    final recommendations = result['recommendations'] ?? [];
    final List<String> recs = recommendations is List 
        ? recommendations.map((e) => e.toString()).toList()
        : [];
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Scores
        Row(
          children: [
            Expanded(
              child: _buildScoreCard('Grammar', grammarScore.toDouble(), AppTheme.primaryColor),
            ),
            const SizedBox(width: AppConstants.paddingM),
            Expanded(
              child: _buildScoreCard('Fluency', fluencyScore.toDouble(), AppTheme.successColor),
            ),
          ],
        ),
        const SizedBox(height: AppConstants.paddingL),
        Container(
          padding: const EdgeInsets.all(AppConstants.paddingM),
          decoration: BoxDecoration(
            color: AppTheme.infoColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppConstants.radiusM),
          ),
          child: Row(
            children: [
              Icon(Icons.book, color: AppTheme.infoColor, size: 20),
              const SizedBox(width: AppConstants.paddingS),
              Text(
                'Vocabulary Level: ${vocabularyLevel.toString().toUpperCase()}',
                style: TextStyle(
                  color: textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        if (errors.isNotEmpty) ...[
          const SizedBox(height: AppConstants.paddingL),
          Text(
            'Grammar Errors Found:',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: AppConstants.paddingM),
          ...errors.map((error) {
            final errorMap = error is Map ? error : {};
            return Container(
              margin: const EdgeInsets.only(bottom: AppConstants.paddingM),
              padding: const EdgeInsets.all(AppConstants.paddingM),
              decoration: BoxDecoration(
                color: AppTheme.errorColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppConstants.radiusM),
                border: Border.all(color: AppTheme.errorColor.withValues(alpha: 0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mistake: ${errorMap['mistake'] ?? ''}',
                    style: TextStyle(color: AppTheme.errorColor, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Correct: ${errorMap['correction'] ?? ''}',
                    style: TextStyle(color: AppTheme.successColor, fontWeight: FontWeight.w600),
                  ),
                  if (errorMap['explanation'] != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      errorMap['explanation'].toString(),
                      style: TextStyle(color: textPrimary, fontSize: 14),
                    ),
                  ],
                ],
              ),
            );
          }).toList(),
        ] else ...[
          const SizedBox(height: AppConstants.paddingL),
          Container(
            padding: const EdgeInsets.all(AppConstants.paddingM),
            decoration: BoxDecoration(
              color: AppTheme.successColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppConstants.radiusM),
            ),
            child: Row(
              children: [
                Icon(Icons.check_circle, color: AppTheme.successColor),
                const SizedBox(width: AppConstants.paddingS),
                Text(
                  'No grammar errors found!',
                  style: TextStyle(color: AppTheme.successColor, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
        ],
        if (recs.isNotEmpty) ...[
          const SizedBox(height: AppConstants.paddingL),
          Text(
            'Recommendations:',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: AppConstants.paddingM),
          ...recs.map((rec) => Container(
            margin: const EdgeInsets.only(bottom: AppConstants.paddingS),
            padding: const EdgeInsets.all(AppConstants.paddingM),
            decoration: BoxDecoration(
              color: AppTheme.infoColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppConstants.radiusM),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lightbulb, color: AppTheme.warningColor, size: 18),
                const SizedBox(width: AppConstants.paddingS),
                Expanded(
                  child: Text(
                    rec,
                    style: TextStyle(color: textPrimary, fontSize: 14),
                  ),
                ),
              ],
            ),
          )).toList(),
        ],
      ],
    );
  }

  Widget _buildScoreCard(String label, double score, Color color) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? Colors.white : AppTheme.lightTextPrimary;
    
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingM),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppConstants.radiusM),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${(score * 10).round()}/100',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentInterviewTipsCard() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    final textPrimary = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final tips = _recentInterviewTips.take(4).toList();

    return GlassContainer(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      isStrong: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.insights, color: accent),
              const SizedBox(width: AppConstants.paddingS),
              Text(
                'From your latest interview',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.paddingS),
          Text(
            'Tap a tip to focus your next practice session.',
            style: TextStyle(
              color: textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: AppConstants.paddingM),
          ...tips.map((tip) {
            return GestureDetector(
              onTap: () => _applyTipToGrammar(tip),
              child: Container(
                margin: const EdgeInsets.only(bottom: AppConstants.paddingS),
                padding: const EdgeInsets.all(AppConstants.paddingM),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppConstants.radiusM),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lightbulb, color: accent, size: 18),
                    const SizedBox(width: AppConstants.paddingS),
                    Expanded(
                      child: Text(
                        tip,
                        style: TextStyle(
                          color: textPrimary,
                          fontSize: 14,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildVocabularyTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark 
        ? AppTheme.surfaceColor.withValues(alpha: 0.3) 
        : AppTheme.lightSurfaceColor;
    final textPrimary = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    final currentCard = _vocabularyCards[_currentVocabularyCard];
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Vocabulary Cards Section
          Row(
            children: [
              Icon(Icons.book_outlined, color: primaryColor, size: 24),
              const SizedBox(width: AppConstants.paddingS),
              Text(
                'Vocabulary Cards',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: textPrimary,
                ),
              ),
              const Spacer(),
              Text(
                '${_currentVocabularyCard + 1}/${_vocabularyCards.length}',
                style: TextStyle(
                  fontSize: 16,
                  color: textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.paddingL),
          Container(
            height: 200,
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [primaryColor, primaryColor.withValues(alpha: 0.7)],
              ),
              borderRadius: BorderRadius.circular(AppConstants.radiusL),
            ),
            child: Center(
              child: Text(
                currentCard['word']!,
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppConstants.paddingL),
          Row(
            children: [
              IconButton(
                onPressed: _previousVocabularyCard,
                icon: Icon(Icons.arrow_back, color: textPrimary),
              ),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => setState(() => _showDefinition = !_showDefinition),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor.withValues(alpha: 0.2),
                    foregroundColor: textPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppConstants.radiusM),
                    ),
                  ),
                  child: Text(
                    _showDefinition ? 'Hide Definition' : 'Show Definition',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              IconButton(
                onPressed: _nextVocabularyCard,
                icon: Icon(Icons.arrow_forward, color: textPrimary),
              ),
            ],
          ),
          // Refresh button (only shows after completing all cards)
          if (_canRefreshVocabulary) ...[
            const SizedBox(height: AppConstants.paddingM),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _refreshVocabularyCards,
                icon: Icon(Icons.refresh, color: Colors.white),
                label: const Text(
                  'Get New Cards',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppConstants.radiusM),
                  ),
                ),
              ),
            ),
          ],
          if (_showDefinition) ...[
            const SizedBox(height: AppConstants.paddingL),
            Container(
              padding: const EdgeInsets.all(AppConstants.paddingL),
              decoration: BoxDecoration(
                color: cardBgColor,
                borderRadius: BorderRadius.circular(AppConstants.radiusL),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          currentCard['definition']!,
                          style: TextStyle(
                            fontSize: 18,
                            color: textPrimary,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _speakText(currentCard['word']!),
                        icon: Icon(Icons.volume_up, color: primaryColor),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppConstants.paddingXL),
          // Learning Progress Section
          Text(
            'Learning Progress',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: AppConstants.paddingL),
          Row(
            children: [
              Expanded(
                child: _buildProgressCard('${_vocabularyCards.length}', 'Total Cards', primaryColor),
              ),
              const SizedBox(width: AppConstants.paddingM),
              Expanded(
                child: _buildProgressCard('${_viewedVocabularyCards.length}', 'Viewed Cards', primaryColor),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressCard(String value, String label, Color primaryColor) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark 
        ? AppTheme.surfaceColor.withValues(alpha: 0.3) 
        : AppTheme.lightSurfaceColor;
    final textPrimary = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    
    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(AppConstants.radiusL),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: primaryColor,
            ),
          ),
          const SizedBox(height: AppConstants.paddingXS),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildPhrasesTab() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBgColor = isDark 
        ? AppTheme.surfaceColor.withValues(alpha: 0.3) 
        : AppTheme.lightSurfaceColor;
    final textPrimary = isDark ? Colors.white : AppTheme.lightTextPrimary;
    final textSecondary = isDark ? AppTheme.textSecondary : AppTheme.lightTextSecondary;
    final primaryColor = isDark ? AppTheme.primaryColor : AppTheme.lightPrimaryColor;
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.paddingL),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Business English Phrases Section
          Text(
            'Business English Phrases',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: AppConstants.paddingL),
          ..._businessPhrases.map((phrase) => Container(
            margin: const EdgeInsets.only(bottom: AppConstants.paddingM),
            padding: const EdgeInsets.all(AppConstants.paddingL),
            decoration: BoxDecoration(
              color: cardBgColor,
              borderRadius: BorderRadius.circular(AppConstants.radiusL),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: primaryColor.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'Phrase',
                        style: TextStyle(
                          fontSize: 12,
                          color: primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.paddingS),
                Text(
                  phrase['phrase']!,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: primaryColor,
                  ),
                ),
                const SizedBox(height: AppConstants.paddingXS),
                Text(
                  phrase['meaning']!,
                  style: TextStyle(
                    fontSize: 16,
                    color: textSecondary,
                  ),
                ),
                const SizedBox(height: AppConstants.paddingM),
                GestureDetector(
                  onTap: () => _speakText(phrase['phrase']!),
                  child: Row(
                    children: [
                      Icon(Icons.volume_up, color: primaryColor, size: 20),
                      const SizedBox(width: 4),
                      Text(
                        'Listen to Pronunciation',
                        style: TextStyle(
                          fontSize: 14,
                          color: primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )).toList(),
          // Load More Phrases Button
          const SizedBox(height: AppConstants.paddingM),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _loadMorePhrases,
              icon: Icon(Icons.add_circle_outline, color: primaryColor),
              label: Text(
                'Load More Phrases',
                style: TextStyle(
                  color: primaryColor,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
                side: BorderSide(color: primaryColor, width: 2),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusM),
                ),
              ),
            ),
          ),
          const SizedBox(height: AppConstants.paddingXL),
          // Quick Lessons Section
          Text(
            'Quick Lessons',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: textPrimary,
            ),
          ),
          const SizedBox(height: AppConstants.paddingL),
          ..._quickLessons.map((lesson) => Container(
            margin: const EdgeInsets.only(bottom: AppConstants.paddingM),
            padding: const EdgeInsets.all(AppConstants.paddingL),
            decoration: BoxDecoration(
              color: cardBgColor,
              borderRadius: BorderRadius.circular(AppConstants.radiusL),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.school, color: primaryColor, size: 24),
                    const SizedBox(width: AppConstants.paddingS),
                    Expanded(
                      child: Text(
                        lesson['title']!,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppConstants.paddingXS),
                Text(
                  lesson['description']!,
                  style: TextStyle(
                    fontSize: 16,
                    color: textSecondary,
                  ),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }
}
