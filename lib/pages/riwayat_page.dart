import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/laporan_banjir.dart';
import '../models/riwayat_item.dart';

/// Halaman Riwayat: menampilkan hasil analisis Cek Siaga dan Laporan Peta Genangan secara offline.
class RiwayatPage extends StatefulWidget {
  const RiwayatPage({super.key});

  @override
  State<RiwayatPage> createState() => RiwayatPageState();
}

class RiwayatPageState extends State<RiwayatPage> with SingleTickerProviderStateMixin {
  static const String _riwayatCekPrefsKey = 'banjirsiaga_riwayat';
  static const String _laporanPetaPrefsKey = 'banjirsiaga_laporan_banjir_peta';

  late final TabController _tabController;
  List<RiwayatItem> _cekItems = [];
  List<LaporanBanjir> _petaItems = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    loadRiwayat();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  /// Memuat ulang daftar riwayat Cek Siaga dan Laporan Peta dari penyimpanan lokal.
  Future<void> loadRiwayat() async {
    final prefs = await SharedPreferences.getInstance();

    // 1. Muat Riwayat Cek Siaga
    final rawCek = prefs.getString(_riwayatCekPrefsKey);
    final loadedCek = rawCek != null && rawCek.isNotEmpty
        ? RiwayatItem.decodeList(rawCek)
        : <RiwayatItem>[];

    // 2. Muat Laporan Genangan Peta
    final rawPeta = prefs.getString(_laporanPetaPrefsKey);
    final loadedPeta = <LaporanBanjir>[];
    if (rawPeta != null && rawPeta.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawPeta) as List<dynamic>;
        loadedPeta.addAll(
          decoded.map(
            (item) => LaporanBanjir.fromJson(
              Map<String, dynamic>.from(item as Map),
            ),
          ),
        );
      } catch (_) {}
    }

    if (!mounted) return;
    setState(() {
      _cekItems = loadedCek;
      _petaItems = loadedPeta;
      _isLoading = false;
    });
  }

  Future<void> _deleteCekItem(String id) async {
    final updated = _cekItems.where((e) => e.id != id).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_riwayatCekPrefsKey, RiwayatItem.encodeList(updated));
    if (!mounted) return;
    setState(() => _cekItems = updated);
  }

  Future<void> _deletePetaItem(String id) async {
    final updated = _petaItems.where((e) => e.id != id).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _laporanPetaPrefsKey,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
    if (!mounted) return;
    setState(() => _petaItems = updated);
  }

  Future<void> _shareCekItem(RiwayatItem item) async {
    final text =
        'BanjirSiaga Lampung — Panduan Siaga ${item.lokasi}\n'
        'Cuaca: ${item.cuaca}\n\n'
        '${item.hasilMarkdown}';
    await SharePlus.instance.share(ShareParams(text: text));
  }

  Future<void> _sharePetaItem(LaporanBanjir item) async {
    final text =
        'Laporan Genangan Banjir: ${item.judul}\n'
        'Kedalaman: ${item.kedalaman}\n'
        'Keterangan: ${item.deskripsi.isEmpty ? "-" : item.deskripsi}\n'
        'Koordinat: ${item.lokasi.latitude.toStringAsFixed(5)}, ${item.lokasi.longitude.toStringAsFixed(5)}\n'
        'Waktu: ${_formatDate(item.createdAt)}';
    await SharePlus.instance.share(ShareParams(text: text));
  }

  String _formatDate(DateTime dt) {
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$day/$month/${dt.year} $hour:$minute';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Column(
      children: [
        Container(
          color: Colors.white,
          child: TabBar(
            controller: _tabController,
            labelColor: colorScheme.primary,
            unselectedLabelColor: Colors.grey.shade600,
            indicatorColor: colorScheme.primary,
            indicatorWeight: 3,
            tabs: [
              Tab(
                icon: const Icon(Icons.shield_outlined, size: 20),
                text: 'Checklist Siaga (${_cekItems.length})',
              ),
              Tab(
                icon: const Icon(Icons.pin_drop_outlined, size: 20),
                text: 'Laporan Peta (${_petaItems.length})',
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildCekTab(context),
              _buildPetaTab(context),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCekTab(BuildContext context) {
    if (_cekItems.isEmpty) {
      return _buildEmptyState(
        icon: Icons.assignment_outlined,
        title: 'Belum Ada Riwayat Cek Siaga',
        desc: 'Hasil analisis yang Anda jalankan di tab Cek Siaga akan tersimpan otomatis di sini.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _cekItems.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = _cekItems[index];
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          child: ExpansionTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
              child: Icon(Icons.shield, color: Theme.of(context).colorScheme.primary, size: 20),
            ),
            title: Text(
              item.lokasi,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            subtitle: Text(
              '${item.cuaca} • ${_formatDate(item.createdAt)}',
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
            ),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: item.lingkungan
                      .map((e) => Chip(
                            label: Text(e, style: const TextStyle(fontSize: 11)),
                            visualDensity: VisualDensity.compact,
                          ))
                      .toList(),
                ),
              ),
              const SizedBox(height: 10),
              MarkdownBody(
                data: item.hasilMarkdown,
                selectable: true,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => _deleteCekItem(item.id),
                    icon: const Icon(Icons.delete_outline, size: 18),
                    label: const Text('Hapus'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: () => _shareCekItem(item),
                    icon: const Icon(Icons.share_outlined, size: 18),
                    label: const Text('Bagikan'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPetaTab(BuildContext context) {
    if (_petaItems.isEmpty) {
      return _buildEmptyState(
        icon: Icons.map_outlined,
        title: 'Belum Ada Laporan Genangan Peta',
        desc: 'Ketuk lokasi genangan di tab Peta Banjir untuk menambahkan laporan baru.',
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _petaItems.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = _petaItems[index];
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    CircleAvatar(
                      backgroundColor: Colors.blue.withValues(alpha: 0.12),
                      child: const Icon(Icons.water_damage, color: Colors.blue, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.judul,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _formatDate(item.createdAt),
                            style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.blue.shade50,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        item.kedalaman,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade800,
                        ),
                      ),
                    ),
                  ],
                ),
                if (item.deskripsi.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    item.deskripsi,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(Icons.place_outlined, size: 14, color: Colors.grey.shade600),
                    const SizedBox(width: 4),
                    Text(
                      '${item.lokasi.latitude.toStringAsFixed(5)}, ${item.lokasi.longitude.toStringAsFixed(5)}',
                      style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: () => _deletePetaItem(item.id),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('Hapus'),
                    ),
                    const SizedBox(width: 8),
                    FilledButton.tonalIcon(
                      onPressed: () => _sharePetaItem(item),
                      icon: const Icon(Icons.share_outlined, size: 18),
                      label: const Text('Bagikan'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String desc,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: Colors.grey.shade400),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 6),
            Text(
              desc,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }
}
