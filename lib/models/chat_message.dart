/// Model struktur pesan untuk percakapan Multi-Turn Chat.
class ChatMessage {
  final String role; // 'user' atau 'model'
  final String text;
  final DateTime timestamp;

  const ChatMessage({
    required this.role,
    required this.text,
    required this.timestamp,
  });

  /// Mengonversi pesan ke format `contents` Gemini REST API.
  Map<String, dynamic> toGeminiContent() {
    return {
      'role': role,
      'parts': [
        {'text': text},
      ],
    };
  }
}
