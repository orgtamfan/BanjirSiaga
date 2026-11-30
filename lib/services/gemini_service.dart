import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../models/chat_message.dart';

/// Eksepsi khusus untuk kegagalan layanan Gemini API dengan pesan ramah pengguna.
class GeminiException implements Exception {
  final String message;
  final int? statusCode;

  const GeminiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Layanan HTTP REST API langsung ke Google Gemini (tanpa SDK) dengan auto-retry.
class GeminiService {
  static const int maxRetries = 2;

  final http.Client _client;
  final Duration retryDelay;
  final String _apiKey;

  GeminiService({
    http.Client? client,
    this.retryDelay = const Duration(seconds: 2),
    String? apiKey,
  })  : _client = client ?? http.Client(),
        _apiKey = apiKey ?? AppConfig.geminiApiKey;

  /// Fitur 1: Cek Risiko & Checklist Kesiapsiagaan (Single-Turn, temperature: 0.3).
  Future<String> generateChecklist({
    required String lokasi,
    required List<String> lingkungan,
    required String cuaca,
  }) async {
    final prompt = '''
Tolong buatkan analisis risiko dan checklist kesiapsiagaan banjir untuk kondisi berikut di Kota Bandar Lampung:
- Lokasi / Kecamatan: $lokasi
- Kondisi Lingkungan: ${lingkungan.join(', ')}
- Kondisi Cuaca Saat Ini: $cuaca

Format jawaban dalam Markdown yang rapi dengan bagian:
1. **Tingkat Kewaspadaan & Analisis Singkat**
2. **Checklist Sebelum Hujan**
3. **Checklist Saat Hujan**
4. **Checklist Sesudah Hujan**
5. **Langkah Cepat Cegah Penyumbatan Drainase**
''';

    return _sendRequest(
      contents: [
        {
          'role': 'user',
          'parts': [
            {'text': prompt},
          ],
        },
      ],
      temperature: 0.3,
    );
  }

  /// Fitur 2: Konsultan Resapan & Drainase (Multi-Turn Chat, temperature: 0.6).
  Future<String> sendChatMessage(List<ChatMessage> history) async {
    final contents = history.map((msg) => msg.toGeminiContent()).toList();
    return _sendRequest(
      contents: contents,
      temperature: 0.6,
    );
  }

  Future<String> _sendRequest({
    required List<Map<String, dynamic>> contents,
    required double temperature,
  }) async {
    if (_apiKey.trim().isEmpty || _apiKey == 'GANTI-DENGAN-API-KEY') {
      throw const GeminiException(
        'Konfigurasi API Key tidak valid atau akses ditolak. '
        'Silakan periksa kembali kunci API Anda.',
        statusCode: 403,
      );
    }

    final uri = Uri.parse(
      '${AppConfig.geminiBaseUrl}/${AppConfig.geminiModel}:generateContent?key=$_apiKey',
    );

    final body = jsonEncode({
      'system_instruction': {
        'parts': [
          {'text': AppConfig.systemInstruction},
        ],
      },
      'contents': contents,
      'generationConfig': {
        'temperature': temperature,
      },
    });

    int attempt = 0;
    while (true) {
      try {
        final response = await _client
            .post(
              uri,
              headers: {'Content-Type': 'application/json'},
              body: body,
            )
            .timeout(const Duration(seconds: 30));

        if (response.statusCode == 200) {
          return _extractText(response.body);
        }

        if (response.statusCode == 400 || response.statusCode == 403) {
          throw GeminiException(
            'Konfigurasi API Key tidak valid atau akses ditolak. '
            'Silakan periksa kembali kunci API Anda.',
            statusCode: response.statusCode,
          );
        }

        final isRetryable =
            response.statusCode == 429 ||
            response.statusCode == 500 ||
            response.statusCode == 503;

        if (isRetryable && attempt < maxRetries) {
          attempt++;
          await Future.delayed(retryDelay * attempt);
          continue;
        }

        if (response.statusCode == 429) {
          throw const GeminiException(
            'Batas penggunaan harian atau per menit tercapai (Error 429). '
            'Coba lagi beberapa saat lagi.',
            statusCode: 429,
          );
        }

        if (response.statusCode == 500 || response.statusCode == 503) {
          throw GeminiException(
            'Layanan AI sedang sibuk (Error ${response.statusCode}). '
            'Silakan ulangi permintaan.',
            statusCode: response.statusCode,
          );
        }

        throw GeminiException(
          'Terjadi kesalahan layanan AI (HTTP ${response.statusCode}).',
          statusCode: response.statusCode,
        );
      } on SocketException {
        throw const GeminiException(
          'Tidak ada koneksi internet. Periksa jaringan Wi-Fi atau data seluler Anda.',
        );
      } on http.ClientException {
        throw const GeminiException(
          'Tidak ada koneksi internet. Periksa jaringan Wi-Fi atau data seluler Anda.',
        );
      } on TimeoutException {
        throw const GeminiException(
          'Koneksi ke server AI habis waktu (timeout). Silakan coba lagi.',
        );
      }
    }
  }

  String _extractText(String responseBody) {
    final decoded = jsonDecode(responseBody) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>?;
    if (candidates == null || candidates.isEmpty) {
      throw const GeminiException(
        'Respons AI kosong atau diblokir oleh filter keamanan.',
      );
    }

    final firstCandidate = candidates.first as Map<String, dynamic>;
    final content = firstCandidate['content'] as Map<String, dynamic>?;
    final parts = content?['parts'] as List<dynamic>?;
    if (parts == null || parts.isEmpty) {
      throw const GeminiException('Format respons AI tidak berisi teks.');
    }

    final textBuffer = StringBuffer();
    for (final part in parts) {
      if (part is Map<String, dynamic> && part['text'] is String) {
        textBuffer.write(part['text'] as String);
      }
    }

    final result = textBuffer.toString().trim();
    if (result.isEmpty) {
      throw const GeminiException('Respons AI kosong.');
    }
    return result;
  }
}
