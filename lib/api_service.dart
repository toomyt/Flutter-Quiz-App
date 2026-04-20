import 'dart:convert';
import 'package:http/http.dart' as http;
import 'question.dart';

class ApiService {
  static const String _baseUrl = 'https://opentdb.com/api.php'
      '?amount=10'
      '&category=9'
      '&difficulty=easy'
      '&type=multiple';

  Future<List<Question>> fetchQuestions() async {
    final uri = Uri.parse(_baseUrl);
    final response = await http.get(uri);

    if (response.statusCode == 200) {
      final Map<String, dynamic> data = json.decode(response.body);

      if (data['response_code'] != 0) {
        throw Exception(
            'API returned error code: ${data['response_code']}');
      }

      final List resultsJson = data['results'];
      return resultsJson.map((item) => Question.fromJson(item)).toList();
    } else {
      throw Exception(
          'Failed to load questions. Status: ${response.statusCode}');
    }
  }
}