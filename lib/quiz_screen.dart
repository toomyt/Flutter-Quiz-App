import 'package:flutter/material.dart';
import 'question.dart';
import 'api_service.dart';

String _decodeHtml(String raw) {
  return raw
      .replaceAll('&amp;', '&')
      .replaceAll('&quot;', '"')
      .replaceAll('&#039;', "'")
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&ldquo;', '"')
      .replaceAll('&rdquo;', '"')
      .replaceAll('&lsquo;', "'")
      .replaceAll('&rsquo;', "'")
      .replaceAll('&eacute;', 'é')
      .replaceAll('&Eacute;', 'É')
      .replaceAll('&hellip;', '…');
}

enum _AnswerState { idle, correct, wrong }

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen>
    with SingleTickerProviderStateMixin {
  List<Question> _questions = [];    
  int _currentQuestionIndex = 0;    
  int _score = 0;                   
  bool _answered = false;          
  String? _selectedAnswer;          
  bool _isLoading = true;          
  String? _errorMessage;           
  bool _quizComplete = false;       

  late AnimationController _animController;
  late Animation<double> _fadeAnim;

  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnim =
        CurvedAnimation(parent: _animController, curve: Curves.easeIn);
    _loadQuestions();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadQuestions() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _questions = [];
      _currentQuestionIndex = 0;
      _score = 0;
      _answered = false;
      _selectedAnswer = null;
      _quizComplete = false;
    });

    try {
      final questions = await _apiService.fetchQuestions();
      setState(() {
        _questions = questions;
        _isLoading = false;
      });
      _animController.forward(from: 0);
    } catch (e) {
      setState(() {
        _errorMessage =
            'Could not load questions.\nPlease check your connection and try again.';
        _isLoading = false;
      });
    }
  }

  void _onAnswerTapped(String answer) {
    if (_answered) return; 

    final isCorrect =
        answer == _questions[_currentQuestionIndex].correctAnswer;

    setState(() {
      _answered = true;
      _selectedAnswer = answer;
      if (isCorrect) _score++;
    });

    Future.delayed(const Duration(milliseconds: 1400), _nextQuestion);
  }

  void _nextQuestion() {
    if (_currentQuestionIndex < _questions.length - 1) {
      setState(() {
        _currentQuestionIndex++;
        _answered = false;
        _selectedAnswer = null;
      });
      _animController.forward(from: 0);
    } else {
      setState(() => _quizComplete = true);
    }
  }

  _AnswerState _stateFor(String answer) {
    if (!_answered) return _AnswerState.idle;
    final correct = _questions[_currentQuestionIndex].correctAnswer;
    if (answer == correct) return _AnswerState.correct;
    if (answer == _selectedAnswer) return _AnswerState.wrong;
    return _AnswerState.idle;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      body: SafeArea(child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return _buildLoader();
    if (_errorMessage != null) return _buildError();
    if (_quizComplete) {
      return _ResultScreen(
        score: _score,
        total: _questions.length,
        onRestart: _loadQuestions,
      );
    }
    return _buildQuiz();
  }

  Widget _buildLoader() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            color: Color(0xFFBD93F9),
            strokeWidth: 2.5,
          ),
          SizedBox(height: 20),
          Text(
            'Fetching questions…',
            style: TextStyle(color: Color(0xFF6272A4), fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded,
                color: Color(0xFFFF5555), size: 56),
            const SizedBox(height: 20),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: Color(0xFFF8F8F2), fontSize: 16, height: 1.6),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _loadQuestions,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFBD93F9),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                    horizontal: 32, vertical: 14),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(40)),
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuiz() {
    final question = _questions[_currentQuestionIndex];
    final progress = (_currentQuestionIndex + 1) / _questions.length;

    return FadeTransition(
      opacity: _fadeAnim,
      child: Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'TRIVIA QUIZ',
                  style: TextStyle(
                    color: const Color(0xFFBD93F9).withOpacity(0.8),
                    fontSize: 12,
                    letterSpacing: 3,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                _ScorePill(score: _score),
              ],
            ),

            const SizedBox(height: 20),

            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: const Color(0xFF282A36),
                    valueColor: const AlwaysStoppedAnimation(
                        Color(0xFFBD93F9)),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Question ${_currentQuestionIndex + 1} of ${_questions.length}',
                  style: const TextStyle(
                      color: Color(0xFF6272A4), fontSize: 12),
                ),
              ],
            ),

            const SizedBox(height: 16),

            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF282A36),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFF44475A)),
              ),
              child: Text(
                _decodeHtml(question.category).toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF8BE9FD),
                  fontSize: 10,
                  letterSpacing: 1.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),

            const SizedBox(height: 24),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1E1E2E), Color(0xFF282A36)],
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                    color: const Color(0xFF44475A).withOpacity(0.5)),
              ),
              child: Text(
                _decodeHtml(question.question),
                style: const TextStyle(
                  color: Color(0xFFF8F8F2),
                  fontSize: 18,
                  fontFamily: 'Georgia',
                  height: 1.6,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),

            const SizedBox(height: 28),

            Expanded(
              child: ListView.separated(
                physics: const NeverScrollableScrollPhysics(),
                itemCount: question.allAnswers.length,
                separatorBuilder: (_, __) =>
                    const SizedBox(height: 12),
                itemBuilder: (context, i) {
                  final answer = question.allAnswers[i];
                  return _AnswerButton(
                    text: _decodeHtml(answer),
                    state: _stateFor(answer),
                    onTap: _answered
                        ? null
                        : () => _onAnswerTapped(answer),
                  );
                },
              ),
            ),

            const SizedBox(height: 12),

            AnimatedOpacity(
              opacity: _answered ? 1.0 : 0.0,
              duration: const Duration(milliseconds: 300),
              child: Center(
                child: TextButton(
                  onPressed: _answered ? _nextQuestion : null,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _currentQuestionIndex < _questions.length - 1
                            ? 'Next Question'
                            : 'See Results',
                        style: const TextStyle(
                          color: Color(0xFFBD93F9),
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(Icons.arrow_forward_rounded,
                          color: Color(0xFFBD93F9), size: 18),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AnswerButton extends StatelessWidget {
  final String text;
  final _AnswerState state;
  final VoidCallback? onTap;

  const _AnswerButton({
    required this.text,
    required this.state,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color borderColor;
    Color textColor;
    IconData? icon;

    switch (state) {
      case _AnswerState.correct:
        bgColor = const Color(0xFF1DB954).withOpacity(0.2);
        borderColor = const Color(0xFF1DB954);
        textColor = const Color(0xFF1DB954);
        icon = Icons.check_circle_rounded;
        break;
      case _AnswerState.wrong:
        bgColor = const Color(0xFFE53935).withOpacity(0.15);
        borderColor = const Color(0xFFE53935);
        textColor = const Color(0xFFE53935);
        icon = Icons.cancel_rounded;
        break;
      case _AnswerState.idle:
        bgColor = const Color(0xFF1E1E2E).withOpacity(0.6);
        borderColor = const Color(0xFF44475A);
        textColor = const Color(0xFFF8F8F2);
        icon = null;
    }

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
        width: double.infinity,
        padding:
            const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: borderColor, width: 1.5),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: textColor,
                  fontSize: 15,
                  fontFamily: 'Georgia',
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
            ),
            if (icon != null) ...[
              const SizedBox(width: 10),
              Icon(icon, color: borderColor, size: 22),
            ],
          ],
        ),
      ),
    );
  }
}

class _ResultScreen extends StatelessWidget {
  final int score;
  final int total;
  final VoidCallback onRestart;

  const _ResultScreen({
    required this.score,
    required this.total,
    required this.onRestart,
  });

  String get _message {
    final ratio = score / total;
    if (ratio == 1.0) return '🏆 Perfect Score!';
    if (ratio >= 0.8) return '🌟 Excellent!';
    if (ratio >= 0.6) return '👍 Good Job!';
    if (ratio >= 0.4) return '📚 Keep Studying!';
    return '💪 Better Luck Next Time!';
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text(
              'QUIZ COMPLETE',
              style: TextStyle(
                color: Color(0xFF6272A4),
                fontSize: 13,
                letterSpacing: 4,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 24),
            Container(
              width: 160,
              height: 160,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: const Color(0xFFBD93F9), width: 3),
                gradient: const RadialGradient(
                  colors: [Color(0xFF282A36), Color(0xFF1A1A2E)],
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$score',
                    style: const TextStyle(
                      color: Color(0xFFBD93F9),
                      fontSize: 56,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'out of $total',
                    style: const TextStyle(
                      color: Color(0xFF6272A4),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),
            Text(
              _message,
              style: const TextStyle(
                color: Color(0xFFF8F8F2),
                fontSize: 22,
                fontWeight: FontWeight.w600,
                fontFamily: 'Georgia',
              ),
            ),
            const SizedBox(height: 48),
            GestureDetector(
              onTap: onRestart,
              child: Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 40, vertical: 16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFBD93F9), Color(0xFFFF79C6)],
                  ),
                  borderRadius: BorderRadius.circular(50),
                ),
                child: const Text(
                  'Play Again',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScorePill extends StatelessWidget {
  final int score;
  const _ScorePill({required this.score});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF282A36),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
            color: const Color(0xFFBD93F9).withOpacity(0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded,
              color: Color(0xFFFFB86C), size: 16),
          const SizedBox(width: 5),
          Text(
            '$score pts',
            style: const TextStyle(
              color: Color(0xFFF8F8F2),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}