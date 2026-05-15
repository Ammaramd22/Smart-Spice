import 'dart:convert';
import 'package:http/http.dart' as http;

class PriceService {
  final String baseUrl;
  final http.Client client;

  PriceService({
    this.baseUrl = 'http://10.0.2.2:8000',
    http.Client? client,
  }) : client = client ?? http.Client();

  Future<List<String>> fetchSpices() async {
    final res = await client.get(Uri.parse('$baseUrl/spices'));
    if (res.statusCode != 200) {
      throw Exception('Server error ${res.statusCode}');
    }
    final List<dynamic> data = jsonDecode(res.body);
    return data.map((e) => e.toString()).toList();
  }

  Future<Map<String, dynamic>> predictNext(String spice) async {
    final uri = Uri.parse('$baseUrl/predict_next').replace(queryParameters: {
      'spice': spice,
    });

    final res = await client.get(uri);
    if (res.statusCode != 200) {
      throw Exception('Prediction failed (${res.statusCode}): ${res.body}');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> predictCustom({
    required String spice,
    required String month,
    required double lag1,
    required double lag2,
  }) async {
    final res = await client.post(
      Uri.parse('$baseUrl/predict_custom'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'spice': spice,
        'month': month,
        'lag1': lag1,
        'lag2': lag2,
      }),
    );

    if (res.statusCode != 200) {
      throw Exception('Custom prediction failed (${res.statusCode}): ${res.body}');
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }
}
