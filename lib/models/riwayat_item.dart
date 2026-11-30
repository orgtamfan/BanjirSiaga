import 'dart:convert';

/// Model serialisasi JSON untuk menyimpan hasil analisis Cek Siaga secara lokal.
class RiwayatItem {
  final String id;
  final String lokasi;
  final List<String> lingkungan;
  final String cuaca;
  final String hasilMarkdown;
  final DateTime createdAt;

  const RiwayatItem({
    required this.id,
    required this.lokasi,
    required this.lingkungan,
    required this.cuaca,
    required this.hasilMarkdown,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'lokasi': lokasi,
      'lingkungan': lingkungan,
      'cuaca': cuaca,
      'hasilMarkdown': hasilMarkdown,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory RiwayatItem.fromJson(Map<String, dynamic> json) {
    return RiwayatItem(
      id: json['id'] as String? ?? '',
      lokasi: json['lokasi'] as String? ?? '',
      lingkungan: (json['lingkungan'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      cuaca: json['cuaca'] as String? ?? '',
      hasilMarkdown: json['hasilMarkdown'] as String? ?? '',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  static String encodeList(List<RiwayatItem> items) {
    return jsonEncode(items.map((e) => e.toJson()).toList());
  }

  static List<RiwayatItem> decodeList(String raw) {
    final decoded = jsonDecode(raw) as List<dynamic>;
    return decoded
        .map((e) => RiwayatItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}
