
import 'package:flutter/material.dart';
//import 'package:flutter/gestures.dart';

import '../Models/learner_profile.dart';
import '../Services/api_service.dart';

class QuizScreen extends StatefulWidget {
  final String subjectName;

  const QuizScreen({
    super.key,
    this.subjectName = 'Mathematics',
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  List<Map<String, dynamic>> _questions = [];

  int _currentIndex = 0;
  String? _selectedAnswer;

  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _showFeedback = false;
  bool _finished = false;

  String? _error;
  Map<String, dynamic>? _result;

  final Stopwatch _stopwatch = Stopwatch();

  String? get _learnerId => LearnerProfile.current.learnerId;

  @override
  void initState() {
    super.initState();
    _loadQuestions();
  }

  Future<void> _loadQuestions() async {
    final learnerId = _learnerId;

    if (learnerId == null || learnerId.isEmpty) {
      setState(() {
        _isLoading = false;
        _error = 'Learner ID not found. Please log in again.';
      });
      return;
    }

    try {
      final questions = await ApiService.getQuizQuestions(
        learnerId: learnerId,
        subjectName: widget.subjectName,
      );

      if (!mounted) return;

      setState(() {
        _questions = questions;
        _isLoading = false;
        _finished = questions.isEmpty;
      });

      if (questions.isNotEmpty) {
        _stopwatch.start();
      }
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _submitAnswer() async {
    if (_selectedAnswer == null ||
        _isSubmitting ||
        _showFeedback) {
      return;
    }

    final learnerId = _learnerId;

    if (learnerId == null) return;

    final question = _questions[_currentIndex];

    setState(() {
      _isSubmitting = true;
    });

    _stopwatch.stop();

    try {
      final responseTime = _stopwatch.elapsed.inSeconds;

      final result = await ApiService.submitQuizAnswer(
        learnerId: learnerId,
        questionId: question['question_id'],
        selectedAnswer: _selectedAnswer!,
        responseTimeSeconds: responseTime,
      );

      if (!mounted) return;

      setState(() {
        _result = result;
        _showFeedback = true;
        _isSubmitting = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isSubmitting = false;
      });

      _stopwatch.start();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
          ),
        ),
      );
    }
  }

  void _nextQuestion() {
    if (_currentIndex >= _questions.length - 1) {
      setState(() {
        _finished = true;
      });
      return;
    }

    setState(() {
      _currentIndex++;
      _selectedAnswer = null;
      _showFeedback = false;
      _result = null;
    });

    _stopwatch
      ..reset()
      ..start();
  }

  @override
  void dispose() {
    _stopwatch.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FF),
      appBar: AppBar(
        title: Text(widget.subjectName),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF26345D),
        elevation: 0,
      ),
      body: SafeArea(
        child: _buildBody(),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_error != null) {
      return _messageScreen(
        icon: Icons.error_outline_rounded,
        title: 'Unable to load quiz',
        message: _error!,
      );
    }

    if (_finished) {
      return _messageScreen(
        icon: Icons.emoji_events_rounded,
        title: 'Quiz completed!',
        message: 'You have completed all the questions.',
      );
    }

    return _buildQuestion();
  }

  Widget _buildQuestion() {
    final question = _questions[_currentIndex];

    final options = List<String>.from(
      question['options'] ?? [],
    );

    final isCorrect = _result?['is_correct'] == true;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Question ${_currentIndex + 1} of ${_questions.length}',
            style: const TextStyle(
              fontSize: 15,
              color: Colors.grey,
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 12),

          LinearProgressIndicator(
            value: (_currentIndex + 1) / _questions.length,
            minHeight: 8,
            borderRadius: BorderRadius.circular(10),
          ),

          const SizedBox(height: 32),

          const Text(
            'Think carefully!',
            style: TextStyle(
              fontSize: 16,
              color: Color(0xFF5269D8),
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          Text(
            question['question_text'] ?? '',
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: Color(0xFF26345D),
            ),
          ),

          const SizedBox(height: 28),

          for (final option in options)
            _optionTile(option),

          const SizedBox(height: 24),

          if (_showFeedback)
            _feedbackCard(isCorrect),

          const SizedBox(height: 20),

          if (!_showFeedback)
            ElevatedButton(
              onPressed: _selectedAnswer == null || _isSubmitting
                  ? null
                  : _submitAnswer,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 54),
                backgroundColor: const Color(0xFF5269D8),
                foregroundColor: Colors.white,
              ),
              child: _isSubmitting
                  ? const CircularProgressIndicator(
                color: Colors.white,
              )
                  : const Text('Check Answer'),
            )
          else
            ElevatedButton(
              onPressed: _nextQuestion,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(double.infinity, 54),
                backgroundColor: const Color(0xFF5269D8),
                foregroundColor: Colors.white,
              ),
              child: Text(
                _currentIndex == _questions.length - 1
                    ? 'Finish Quiz'
                    : 'Next Question',
              ),
            ),
        ],
      ),
    );
  }

  Widget _optionTile(String option) {
    final selected = _selectedAnswer == option;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: OutlinedButton(
        onPressed: _showFeedback || _isSubmitting
            ? null
            : () {
          setState(() {
            _selectedAnswer = option;
          });
        },
        style: OutlinedButton.styleFrom(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.all(18),
          backgroundColor: selected
              ? const Color(0xFFE5EFFF)
              : Colors.white,
          side: BorderSide(
            color: selected
                ? const Color(0xFF5269D8)
                : Colors.grey.shade300,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                option,
                style: const TextStyle(
                  fontSize: 17,
                  color: Color(0xFF26345D),
                ),
              ),
            ),
            if (selected)
              const Icon(
                Icons.check_circle,
                color: Color(0xFF5269D8),
              ),
          ],
        ),
      ),
    );
  }

  Widget _feedbackCard(bool isCorrect) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isCorrect
            ? const Color(0xFFDDF5E7)
            : const Color(0xFFFFE7EA),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isCorrect ? 'Correct! Great job!' : 'Not quite. Keep learning!',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: isCorrect
                  ? const Color(0xFF26764A)
                  : const Color(0xFFB13F58),
            ),
          ),

          const SizedBox(height: 10),

          Text(
            'Correct answer: ${_result?['correct_answer']}',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),

          const SizedBox(height: 8),

          Text(
            _result?['explanation'] ?? '',
          ),

          const Divider(height: 24),

          Text(
            'Your new Elo rating: ${_result?['new_learner_elo']}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _messageScreen({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              size: 65,
              color: const Color(0xFF5269D8),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Go Back'),
            ),
          ],
        ),
      ),
    );
  }
}
