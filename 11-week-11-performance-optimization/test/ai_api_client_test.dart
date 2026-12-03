import 'dart:convert';

import 'package:campus_notify/core/failures.dart';
import 'package:campus_notify/features/ai/data/ai_api_client.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

String _sse(String text) =>
    'data: ${jsonEncode({
      'candidates': [
        {
          'content': {
            'parts': [
              {'text': text},
            ],
          },
        },
      ],
    })}\n\n';

void main() {
  test('stream SSE dipecah menjadi potongan teks berurutan', () async {
    final client = MockClient(
      (request) async => http.Response(
        '${_sse('Jadwal ')}${_sse('kuliah ada di Pengumuman.')}data: [DONE]\n\n',
        200,
      ),
    );

    final chunks = await AiApiClient(
      client: client,
    ).streamAnswer(question: 'jadwal?', apiKey: 'key-uji').toList();

    expect(chunks, ['Jadwal ', 'kuliah ada di Pengumuman.']);
  });

  test('request membawa system prompt, model, dan key di query', () async {
    late http.Request captured;
    final client = MockClient((request) async {
      captured = request;
      return http.Response(_sse('ok'), 200);
    });

    await AiApiClient(
      client: client,
    ).streamAnswer(question: 'halo', apiKey: 'key-uji').drain<void>();

    expect(captured.url.queryParameters['key'], 'key-uji');
    expect(captured.url.queryParameters['alt'], 'sse');
    expect(
      captured.url.path,
      contains('gemini-2.5-flash:streamGenerateContent'),
    );
    final body = jsonDecode(captured.body) as Map<String, dynamic>;
    expect(
      body['systemInstruction']['parts'][0]['text'],
      contains('asisten informasi kampus'),
    );
    expect(body['generationConfig']['maxOutputTokens'], isNotNull);
  });

  test(
    'status non-200 menjadi NetworkFailure, bukan exception mentah',
    () async {
      final client = MockClient(
        (request) async => http.Response('quota exceeded', 429),
      );

      expect(
        AiApiClient(
          client: client,
        ).streamAnswer(question: 'halo', apiKey: 'key-uji').drain<void>(),
        throwsA(
          isA<NetworkFailure>().having(
            (failure) => failure.message,
            'message',
            contains('429'),
          ),
        ),
      );
    },
  );

  test('baris rusak diabaikan tanpa menghentikan stream', () {
    expect(parseSseLine('event: ping'), isNull);
    expect(parseSseLine('data: {rusak'), isNull);
    expect(parseSseLine('data: [DONE]'), isNull);
    expect(parseSseLine(_sse('aman').trim()), 'aman');
  });
}
