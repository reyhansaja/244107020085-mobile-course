/// Kontrak fitur AI di domain. Presentation tidak tahu Gemini, http, atau
/// API key — hanya stream teks jawaban.
abstract class AiRepository {
  Stream<String> ask(String question);
}
