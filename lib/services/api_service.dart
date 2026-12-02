import 'dart:convert';
import 'package:http/http.dart' as http;
import 'config.dart';

class ApiService {
  static Future<Map<String, dynamic>> post(Map<String, dynamic> payload) async {
    final client = http.Client();
    try {
      final request = http.Request('POST', Uri.parse(AppConfig.baseUrl))
        ..headers['Content-Type'] = 'application/json'
        ..body = jsonEncode(payload)
        ..followRedirects = false;

      final streamedResponse = await client.send(request);
      final response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 302 || response.statusCode == 301) {
        final redirectUrl = response.headers['location'];
        if (redirectUrl != null) {
          final redirectedResponse = await client.get(Uri.parse(redirectUrl));
          return jsonDecode(redirectedResponse.body);
        }
      }
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Koneksi gagal: $e'};
    } finally {
      client.close();
    }
  }

  static Future<Map<String, dynamic>> get(String action, {String? cabang}) async {
    try {
      final uri = Uri.parse(AppConfig.baseUrl).replace(queryParameters: {
        'action': action,
        'cabang': cabang ?? AppConfig.defaultCabang,
      });
      final response = await http.get(uri);
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Gagal memuat data: $e'};
    }
  }
}
