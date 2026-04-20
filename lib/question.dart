import 'dart:convert';

class Question {
  final String category;
  final String difficulty;
  final String question;
  final String correctAnswer;
  final List<String> allAnswers; 

  Question({
    required this.category,
    required this.difficulty,
    required this.question,
    required this.correctAnswer,
    required this.allAnswers,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    final correct = json['correct_answer'] as String;
    final incorrect = List<String>.from(json['incorrect_answers']);

    final combined = [correct, ...incorrect]..shuffle();

    return Question(
      category: json['category'] as String,
      difficulty: json['difficulty'] as String,
      question: json['question'] as String,
      correctAnswer: correct,
      allAnswers: combined,
    );
  }
}