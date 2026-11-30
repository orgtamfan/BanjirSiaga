import 'dart:convert';
import 'dart:io';

import 'package:banjirsiaga/main.dart';
import 'package:banjirsiaga/models/chat_message.dart';
import 'package:banjirsiaga/models/riwayat_item.dart';
import 'package:banjirsiaga/services/gemini_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('UI Navigasi & Validasi', () {
    testWidgets('Menampilkan 3 tab BottomNavigationBar dan dapat berpindah tab',
        (tester) async {
      await tester.pumpWidget(const BanjirSiagaApp());
      await tester.pump();

      expect(find.text('Cek Siaga'), findsOneWidget);
      expect(find.text('Konsultan'), findsOneWidget);
      expect(find.text('Riwayat'), findsOneWidget);
      expect(find.text('Cek Siaga Banjir'), findsOneWidget);

      await tester.tap(find.text('Konsultan'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Konsultan Drainase'), findsOneWidget);

      await tester.tap(find.text('Riwayat'));
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Riwayat Analisis'), findsOneWidget);
    });

    testWidgets('Validasi input kosong di Cek Siaga menampilkan SnackBar',
        (tester) async {
      await tester.pumpWidget(const BanjirSiagaApp());
      await tester.pump();

      final buttonFinder = find.text('Analisis Risiko & Buat Checklist');
      await tester.ensureVisible(buttonFinder);
      await tester.tap(buttonFinder);
      await tester.pump();

      expect(
        find.text(
          'Pilih lokasi, minimal 1 kondisi lingkungan, dan kondisi cuaca terlebih dahulu.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('Validasi input kosong di Konsultan Chat menampilkan SnackBar',
        (tester) async {
      await tester.pumpWidget(const BanjirSiagaApp());
      await tester.pump();

      await tester.tap(find.text('Konsultan'));
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.byIcon(Icons.send));
      await tester.pump();

      expect(
        find.text('Tulis pertanyaan terlebih dahulu sebelum mengirim.'),
        findsOneWidget,
      );
    });
  });

  group('GeminiService REST API & Error Handling', () {
    test('Berhasil mengembalikan teks Markdown pada HTTP 200', () async {
      final client = MockClient((request) async {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        expect(body['generationConfig']['temperature'], 0.3);
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': '### Checklist Siaga\n- Bersihkan selokan'},
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      final service = GeminiService(
        client: client,
        apiKey: 'TEST-KEY',
        retryDelay: Duration.zero,
      );

      final result = await service.generateChecklist(
        lokasi: 'Rajabasa',
        lingkungan: ['Selokan sempit/tersumbat'],
        cuaca: 'Hujan deras',
      );
      expect(result, contains('Checklist Siaga'));
    });

    test('Melempar GeminiException pada HTTP 403', () async {
      final client = MockClient((_) async => http.Response('Forbidden', 403));
      final service = GeminiService(
        client: client,
        apiKey: 'INVALID-KEY',
        retryDelay: Duration.zero,
      );

      expect(
        () => service.sendChatMessage([
          ChatMessage(
            role: 'user',
            text: 'Cara buat biopori?',
            timestamp: DateTime.now(),
          ),
        ]),
        throwsA(
          isA<GeminiException>().having(
            (e) => e.message,
            'message',
            contains('API Key tidak valid'),
          ),
        ),
      );
    });

    test('Auto-retry 2 kali pada HTTP 429 lalu gagal dengan pesan kuota',
        () async {
      int attempts = 0;
      final client = MockClient((_) async {
        attempts++;
        return http.Response('Too Many Requests', 429);
      });

      final service = GeminiService(
        client: client,
        apiKey: 'TEST-KEY',
        retryDelay: Duration.zero,
      );

      await expectLater(
        service.generateChecklist(
          lokasi: 'Kedaton',
          lingkungan: ['Dekat sungai/kali'],
          cuaca: 'Hujan deras',
        ),
        throwsA(
          isA<GeminiException>().having(
            (e) => e.message,
            'message',
            contains('Error 429'),
          ),
        ),
      );
      expect(attempts, 3); // 1 request awal + 2 auto-retry
    });

    test('Auto-retry pada HTTP 503 berhasil jika percobaan berikutnya 200',
        () async {
      int attempts = 0;
      final client = MockClient((_) async {
        attempts++;
        if (attempts == 1) {
          return http.Response('Service Unavailable', 503);
        }
        return http.Response(
          jsonEncode({
            'candidates': [
              {
                'content': {
                  'parts': [
                    {'text': 'Gunakan lubang biopori berdiameter 10 cm.'},
                  ],
                },
              },
            ],
          }),
          200,
        );
      });

      final service = GeminiService(
        client: client,
        apiKey: 'TEST-KEY',
        retryDelay: Duration.zero,
      );

      final result = await service.sendChatMessage([
        ChatMessage(
          role: 'user',
          text: 'Cara buat biopori?',
          timestamp: DateTime.now(),
        ),
      ]);
      expect(attempts, 2);
      expect(result, contains('biopori'));
    });

    test('Menangani SocketException tanpa crash', () async {
      final client = MockClient((_) async {
        throw const SocketException('No internet');
      });

      final service = GeminiService(
        client: client,
        apiKey: 'TEST-KEY',
        retryDelay: Duration.zero,
      );

      expect(
        () => service.generateChecklist(
          lokasi: 'Way Halim',
          lingkungan: ['Rumah/kos lantai 1'],
          cuaca: 'Mendung pekat',
        ),
        throwsA(
          isA<GeminiException>().having(
            (e) => e.message,
            'message',
            contains('Tidak ada koneksi internet'),
          ),
        ),
      );
    });
  });

  group('RiwayatItem JSON Serialization', () {
    test('Encode dan decode daftar RiwayatItem menjaga seluruh field', () {
      final original = [
        RiwayatItem(
          id: '1',
          lokasi: 'Rajabasa',
          lingkungan: ['Selokan sempit/tersumbat'],
          cuaca: 'Hujan deras',
          hasilMarkdown: '**Siaga 1**',
          createdAt: DateTime(2026, 11, 30, 10, 0),
        ),
      ];

      final encoded = RiwayatItem.encodeList(original);
      final decoded = RiwayatItem.decodeList(encoded);

      expect(decoded, hasLength(1));
      expect(decoded.first.lokasi, 'Rajabasa');
      expect(decoded.first.hasilMarkdown, '**Siaga 1**');
    });
  });
}
