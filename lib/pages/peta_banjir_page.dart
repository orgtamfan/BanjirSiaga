import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/laporan_banjir.dart';
import '../services/location_service.dart';

class PetaBanjirPage extends StatefulWidget {
  const PetaBanjirPage({super.key});

  @override
  State<PetaBanjirPage> createState() => _PetaBanjirPageState();
}

class _PetaBanjirPageState extends State<PetaBanjirPage> {
  static const _pusatBandarLampung = LatLng(-5.4295, 105.2625);
  static const _prefsKey = 'banjirsiaga_laporan_banjir_peta';
  final _mapController = MapController();
  final List<LaporanBanjir> _laporan = [];
  StreamSubscription<LatLng>? _langgananLokasi;
  LatLng? _posisiSaya;
  bool _memuat = true;
  bool _mengambilLokasi = false;
  bool _melacak = false;

  @override
  void initState() {
    super.initState();
    LocationService.posisiTerakhir.addListener(_posisiBerubah);
    _muatLaporan();
  }

  @override
  void dispose() {
    LocationService.posisiTerakhir.removeListener(_posisiBerubah);
    _langgananLokasi?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  void _posisiBerubah() {
    if (mounted) {
      setState(() => _posisiSaya = LocationService.posisiTerakhir.value);
    }
  }

  Future<void> _muatLaporan() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (!mounted) return;
    if (raw != null) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _laporan
          ..clear()
          ..addAll(
            decoded.map(
              (item) => LaporanBanjir.fromJson(
                Map<String, dynamic>.from(item as Map),
              ),
            ),
          );
      } catch (_) {
        _pesan('Data laporan lokal tidak dapat dibaca.');
      }
    }
    setState(() => _memuat = false);
  }

  Future<void> _simpanLaporan() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode(_laporan.map((laporan) => laporan.toJson()).toList()),
    );
  }

  void _pesan(String teks, {bool pengaturan = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(teks),
          action: pengaturan
              ? SnackBarAction(
                  label: 'PENGATURAN',
                  onPressed: LocationService.bukaPengaturanAplikasi,
                )
              : null,
        ),
      );
  }

  Future<void> _keLokasiSaya() async {
    setState(() => _mengambilLokasi = true);
    try {
      final posisi = await LocationService.ambilPosisiSekarang();
      if (mounted) _mapController.move(posisi, 16);
    } on LokasiException catch (e) {
      _pesan(e.pesan, pengaturan: e.bisaBukaPengaturan);
    } catch (_) {
      _pesan(
        'Lokasi tidak dapat diambil. Pastikan GPS dan koneksi lokasi aktif.',
      );
    } finally {
      if (mounted) setState(() => _mengambilLokasi = false);
    }
  }

  Future<void> _togglePelacakan() async {
    if (_melacak) {
      await _langgananLokasi?.cancel();
      _langgananLokasi = null;
      if (mounted) setState(() => _melacak = false);
      return;
    }
    setState(() => _melacak = true);
    _langgananLokasi = LocationService.pantauPosisi().listen(
      (posisi) => _mapController.move(posisi, _mapController.camera.zoom),
      onError: (Object error) {
        _pesan(
          error is LokasiException ? error.pesan : 'Pelacakan lokasi gagal.',
        );
        _langgananLokasi?.cancel();
        _langgananLokasi = null;
        if (mounted) setState(() => _melacak = false);
      },
    );
  }

  Future<void> _buatLaporan(LatLng titik) async {
    final judul = TextEditingController();
    final deskripsi = TextEditingController();
    var kedalaman = 'Mata kaki';
    final hasil = await showModalBottomSheet<LaporanBanjir>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            4,
            20,
            MediaQuery.viewInsetsOf(context).bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Laporkan Genangan',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 6),
                Text(
                  'Lokasi: ${titik.latitude.toStringAsFixed(5)}, ${titik.longitude.toStringAsFixed(5)}',
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: judul,
                  maxLength: 60,
                  decoration: const InputDecoration(
                    labelText: 'Judul laporan',
                    hintText: 'Contoh: Genangan di depan sekolah',
                  ),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: kedalaman,
                  decoration: const InputDecoration(
                    labelText: 'Perkiraan kedalaman',
                  ),
                  items:
                      const [
                            'Mata kaki',
                            'Betis',
                            'Lutut',
                            'Di atas lutut',
                            'Belum diketahui',
                          ]
                          .map(
                            (value) => DropdownMenuItem(
                              value: value,
                              child: Text(value),
                            ),
                          )
                          .toList(),
                  onChanged: (value) => setSheetState(() => kedalaman = value!),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: deskripsi,
                  maxLines: 3,
                  maxLength: 240,
                  decoration: const InputDecoration(
                    labelText: 'Keterangan',
                    hintText: 'Kondisi jalan atau arus air',
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    final nama = judul.text.trim();
                    if (nama.isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Judul laporan wajib diisi.'),
                        ),
                      );
                      return;
                    }
                    Navigator.pop(
                      sheetContext,
                      LaporanBanjir(
                        id: DateTime.now().microsecondsSinceEpoch.toString(),
                        judul: nama,
                        deskripsi: deskripsi.text.trim(),
                        kedalaman: kedalaman,
                        lokasi: titik,
                        createdAt: DateTime.now(),
                      ),
                    );
                  },
                  icon: const Icon(Icons.water_damage_outlined),
                  label: const Text('Simpan laporan'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    judul.dispose();
    deskripsi.dispose();
    if (hasil == null || !mounted) return;
    setState(() => _laporan.insert(0, hasil));
    await _simpanLaporan();
    _pesan('Laporan genangan berhasil disimpan di perangkat ini.');
  }

  void _detailLaporan(LaporanBanjir laporan) {
    final posisi = _posisiSaya;
    final jarak = posisi == null
        ? null
        : LocationService.jarakMeter(posisi, laporan.lokasi);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(laporan.judul, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            _detailBaris(Icons.water, 'Kedalaman: ${laporan.kedalaman}'),
            if (laporan.deskripsi.isNotEmpty)
              _detailBaris(Icons.notes, laporan.deskripsi),
            _detailBaris(
              Icons.place_outlined,
              '${laporan.lokasi.latitude.toStringAsFixed(5)}, ${laporan.lokasi.longitude.toStringAsFixed(5)}',
            ),
            if (jarak != null)
              _detailBaris(
                Icons.near_me_outlined,
                'Sekitar ${_formatJarak(jarak)} dari lokasi Anda (garis lurus)',
              ),
            _detailBaris(Icons.schedule, _formatWaktu(laporan.createdAt)),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () async {
                  Navigator.pop(sheetContext);
                  setState(
                    () => _laporan.removeWhere((item) => item.id == laporan.id),
                  );
                  await _simpanLaporan();
                },
                icon: const Icon(Icons.delete_outline),
                label: const Text('Hapus laporan'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _detailBaris(IconData icon, String text) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Row(
      children: [
        Icon(icon, size: 18, color: Colors.blueGrey),
        const SizedBox(width: 10),
        Expanded(child: Text(text)),
      ],
    ),
  );

  String _formatJarak(double meter) => meter < 1000
      ? '${meter.round()} m'
      : '${(meter / 1000).toStringAsFixed(1)} km';
  String _formatWaktu(DateTime waktu) =>
      '${waktu.day.toString().padLeft(2, '0')}/${waktu.month.toString().padLeft(2, '0')}/${waktu.year} ${waktu.hour.toString().padLeft(2, '0')}:${waktu.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme.primary;
    return Stack(
      children: [
        FlutterMap(
          mapController: _mapController,
          options: MapOptions(
            initialCenter: _pusatBandarLampung,
            initialZoom: 13,
            onTap: (_, titik) => _buatLaporan(titik),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'com.banjirsiaga.app',
            ),
            if (_laporan.isNotEmpty)
              CircleLayer(
                circles: _laporan
                    .map(
                      (laporan) => CircleMarker(
                        point: laporan.lokasi,
                        radius: 250,
                        useRadiusInMeter: true,
                        color: Colors.blue.withAlpha(28),
                        borderColor: Colors.blue.withAlpha(130),
                        borderStrokeWidth: 1.2,
                      ),
                    )
                    .toList(),
              ),
            MarkerLayer(
              markers: _laporan
                  .map(
                    (laporan) => Marker(
                      point: laporan.lokasi,
                      width: 48,
                      height: 54,
                      child: GestureDetector(
                        onTap: () => _detailLaporan(laporan),
                        child: Column(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.blue.shade700,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white,
                                  width: 2,
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black26,
                                    blurRadius: 5,
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.water,
                                color: Colors.white,
                                size: 21,
                              ),
                            ),
                            Icon(
                              Icons.arrow_drop_down,
                              color: Colors.blue.shade700,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            if (_posisiSaya != null)
              MarkerLayer(
                markers: [
                  Marker(
                    point: _posisiSaya!,
                    width: 26,
                    height: 26,
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.blue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: const [
                          BoxShadow(color: Colors.black38, blurRadius: 5),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            const RichAttributionWidget(
              alignment: AttributionAlignment.bottomLeft,
              attributions: [
                TextSourceAttribution('OpenStreetMap contributors'),
              ],
            ),
          ],
        ),
        Positioned(
          top: 14,
          left: 14,
          right: 14,
          child: Material(
            color: Colors.white,
            elevation: 2,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Icon(Icons.touch_app_outlined, color: warna),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Ketuk peta untuk melaporkan genangan',
                      style: TextStyle(
                        color: Colors.blueGrey.shade800,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (_memuat || _laporan.isNotEmpty)
                    Text(
                      _memuat ? '…' : '${_laporan.length}',
                      style: TextStyle(
                        color: warna,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        Positioned(
          right: 16,
          bottom: 24,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FloatingActionButton.small(
                heroTag: 'banjirsiaga_lacak_lokasi',
                onPressed: _togglePelacakan,
                backgroundColor: _melacak ? Colors.blue : Colors.white,
                foregroundColor: _melacak ? Colors.white : Colors.blue,
                tooltip: _melacak ? 'Hentikan pelacakan' : 'Ikuti lokasi saya',
                child: const Icon(Icons.navigation_outlined),
              ),
              const SizedBox(height: 10),
              FloatingActionButton(
                heroTag: 'banjirsiaga_lokasi_saya',
                onPressed: _mengambilLokasi ? null : _keLokasiSaya,
                tooltip: 'Lokasi saya',
                child: _mengambilLokasi
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
