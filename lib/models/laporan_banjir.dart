import 'package:latlong2/latlong.dart';

class LaporanBanjir {
  const LaporanBanjir({
    required this.id,
    required this.judul,
    required this.deskripsi,
    required this.kedalaman,
    required this.lokasi,
    required this.createdAt,
  });

  final String id;
  final String judul;
  final String deskripsi;
  final String kedalaman;
  final LatLng lokasi;
  final DateTime createdAt;

  Map<String, dynamic> toJson() => {
    'id': id,
    'judul': judul,
    'deskripsi': deskripsi,
    'kedalaman': kedalaman,
    'latitude': lokasi.latitude,
    'longitude': lokasi.longitude,
    'createdAt': createdAt.toIso8601String(),
  };

  factory LaporanBanjir.fromJson(Map<String, dynamic> json) => LaporanBanjir(
    id: json['id'] as String,
    judul: json['judul'] as String,
    deskripsi: json['deskripsi'] as String,
    kedalaman: json['kedalaman'] as String,
    lokasi: LatLng(
      (json['latitude'] as num).toDouble(),
      (json['longitude'] as num).toDouble(),
    ),
    createdAt: DateTime.parse(json['createdAt'] as String),
  );
}
