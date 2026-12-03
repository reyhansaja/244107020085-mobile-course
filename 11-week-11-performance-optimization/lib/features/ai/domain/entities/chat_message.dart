enum ChatRole { user, assistant }

/// Satu gelembung percakapan. `isOffline` menandai jawaban fallback lokal,
/// bukan keluaran model — UI menampilkannya berbeda supaya user tidak
/// mengira model benar-benar menjawab.
class ChatMessage {
  const ChatMessage({
    required this.role,
    required this.text,
    this.isOffline = false,
  });

  final ChatRole role;
  final String text;
  final bool isOffline;

  ChatMessage copyWith({String? text, bool? isOffline}) => ChatMessage(
    role: role,
    text: text ?? this.text,
    isOffline: isOffline ?? this.isOffline,
  );
}
