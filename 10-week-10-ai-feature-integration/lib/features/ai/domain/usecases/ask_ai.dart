import '../../../../core/failures.dart';
import '../repositories/ai_repository.dart';
import 'prompt.dart';

/// Satu pintu masuk pertanyaan: bersihkan dulu, baru kirim. Lapisan
/// presentation tidak pernah memanggil repository dengan teks mentah.
class AskAi {
  const AskAi(this._repository);

  final AiRepository _repository;

  Stream<String> call(String question) async* {
    final clean = sanitizeQuestion(question);
    if (clean.isEmpty) throw const LocalFailure('Pertanyaan masih kosong.');
    yield* _repository.ask(clean);
  }
}
