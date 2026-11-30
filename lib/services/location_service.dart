import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class LokasiException implements Exception {
  const LokasiException(this.pesan, {this.bisaBukaPengaturan = false});
  final String pesan;
  final bool bisaBukaPengaturan;
  @override
  String toString() => pesan;
}

class LocationService {
  static final ValueNotifier<LatLng?> posisiTerakhir = ValueNotifier(null);

  static Future<void> _pastikanIzin() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const LokasiException(
        'GPS belum aktif. Aktifkan lokasi lalu coba lagi.',
      );
    }
    var izin = await Geolocator.checkPermission();
    if (izin == LocationPermission.denied) {
      izin = await Geolocator.requestPermission();
    }
    if (izin == LocationPermission.denied) {
      throw const LokasiException(
        'Izin lokasi ditolak. Izinkan akses lokasi untuk memakai fitur ini.',
      );
    }
    if (izin == LocationPermission.deniedForever) {
      throw const LokasiException(
        'Izin lokasi ditolak permanen. Ubah izin melalui Pengaturan aplikasi.',
        bisaBukaPengaturan: true,
      );
    }
  }

  static Future<LatLng> ambilPosisiSekarang() async {
    await _pastikanIzin();
    final posisi = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
    );
    final titik = LatLng(posisi.latitude, posisi.longitude);
    posisiTerakhir.value = titik;
    return titik;
  }

  static Stream<LatLng> pantauPosisi() async* {
    await _pastikanIzin();
    yield* Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).map((posisi) {
      final titik = LatLng(posisi.latitude, posisi.longitude);
      posisiTerakhir.value = titik;
      return titik;
    });
  }

  static double jarakMeter(LatLng a, LatLng b) => Geolocator.distanceBetween(
    a.latitude,
    a.longitude,
    b.latitude,
    b.longitude,
  );

  static Future<bool> bukaPengaturanAplikasi() => Geolocator.openAppSettings();
}
