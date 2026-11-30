/// Konfigurasi terpusat untuk aplikasi BanjirSiaga Lampung.
class AppConfig {
  AppConfig._();

  /// Model Gemini Flash stabil yang aktif dan mendukung free tier.
  static const String geminiModel = 'gemini-flash-lite-latest';

  /// Base URL untuk Google Gemini REST API.
  static const String geminiBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta/models';

  /// API Key dibaca dari `--dart-define=GEMINI_API_KEY=...` atau placeholder aman.
  static const String geminiApiKey = String.fromEnvironment(
    'GEMINI_API_KEY',
    defaultValue: 'GANTI-DENGAN-API-KEY',
  );

  /// Endpoint lengkap generateContent.
  static Uri get generateContentUri => Uri.parse(
        '$geminiBaseUrl/$geminiModel:generateContent?key=$geminiApiKey',
      );

  /// System Instruction resmi BanjirSiaga Lampung.
  static const String systemInstruction =
      'Kamu adalah BanjirSiaga, asisten ahli mitigasi banjir perkotaan dan '
      'pengelolaan drainase lingkungan khusus untuk wilayah Bandar Lampung. '
      'Tugasmu adalah memberikan langkah kesiapsiagaan banjir yang praktis, '
      'aman, dan ramah lingkungan (seperti biopori, pembersihan selokan, dan '
      'manajemen sampah agar tidak menyumbat aliran air). Gunakan bahasa '
      'Indonesia yang jelas, tegas, dan terstruktur menggunakan format '
      'Markdown. Jika pengguna bertanya di luar topik banjir, cuaca ekstrem, '
      'drainase, atau lingkungan hidup, tolak dengan sopan dan arahkan kembali '
      'ke topik kesiapsiagaan lingkungan.';
}
