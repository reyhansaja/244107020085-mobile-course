import '../../../../core/failures.dart';
import '../domain/repositories/ai_repository.dart';
import 'ai_api_client.dart';
import 'api_key_store.dart';

/// Ambil key, lalu streaming jawaban. Key tidak pernah diteruskan ke layer
/// atas, sehingga tidak mungkin ikut tercetak di log UI.
class AiRepositoryImpl implements AiRepository {
  AiRepositoryImpl({required this.keyStore, required this.client});

  final ApiKeyStore keyStore;
  final AiApiClient client;

  @override
  Stream<String> ask(String question) async* {
    final key = await keyStore.read();
    if (key == null || key.isEmpty) {
      throw const AuthFailure(
        'API key belum diatur. Buka ikon kunci dan simpan API key Gemini.',
      );
    }
    yield* client.streamAnswer(question: question, apiKey: key);
  }
}
