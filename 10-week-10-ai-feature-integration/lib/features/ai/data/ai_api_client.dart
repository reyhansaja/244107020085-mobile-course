import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/failures.dart';
import '../domain/usecases/prompt.dart';

/// Client Gemini dengan streaming SSE. `http.Client` disuntik supaya test
/// bisa memakai `MockClient` tanpa menyentuh jaringan.
class AiApiClient {
  AiApiClient({http.Client? client, this.model = 'gemini-2.5-flash'})
    : _client = client ?? http.Client();

  final http.Client _client;
  final String model;

  Stream<String> streamAnswer({
    required String question,
    required String apiKey,
  }) async* {
    final uri = Uri.https(
      'generativelanguage.googleapis.com',
      '/v1beta/models/$model:streamGenerateContent',
      {'alt': 'sse', 'key': apiKey},
    );

    final request = http.Request('POST', uri)
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode({
        'systemInstruction': {
          'parts': [
            {'text': systemPrompt},
          ],
        },
        'contents': [
          {
            'role': 'user',
            'parts': [
              {'text': question},
            ],
          },
        ],
        'generationConfig': {'maxOutputTokens': 512, 'temperature': 0.3},
      });

    final http.StreamedResponse response;
    try {
      response = await _client.send(request);
    } catch (e) {
      throw NetworkFailure('Tidak bisa menghubungi layanan AI: $e');
    }

    if (response.statusCode != 200) {
      final body = await response.stream.bytesToString();
      throw NetworkFailure(
        'Layanan AI menolak permintaan (${response.statusCode}). '
        '${_short(body)}',
      );
    }

    final lines = response.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    await for (final line in lines) {
      final chunk = parseSseLine(line);
      if (chunk != null) yield chunk;
    }
  }

  static String _short(String body) =>
      body.length <= 120 ? body : '${body.substring(0, 120)}…';
}

/// Ambil teks dari satu baris SSE Gemini. Baris yang bukan `data:` atau
/// payload rusak diabaikan, bukan melempar — stream tetap jalan.
String? parseSseLine(String line) {
  if (!line.startsWith('data:')) return null;
  final payload = line.substring(5).trim();
  if (payload.isEmpty || payload == '[DONE]') return null;
  try {
    final data = jsonDecode(payload) as Map<String, dynamic>;
    final candidates = data['candidates'] as List?;
    if (candidates == null || candidates.isEmpty) return null;
    final parts = (candidates.first as Map)['content']?['parts'] as List?;
    if (parts == null || parts.isEmpty) return null;
    final text = (parts.first as Map)['text'] as String?;
    return (text == null || text.isEmpty) ? null : text;
  } catch (_) {
    return null;
  }
}
