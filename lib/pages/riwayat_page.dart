import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/riwayat_item.dart';

/// Halaman Riwayat: menampilkan hasil analisis Cek Siaga yang tersimpan lokal (offline).
class RiwayatPage extends StatefulWidget {
  const RiwayatPage({super.key});

  @override
  State<RiwayatPage> createState() => RiwayatPageState();
}

class RiwayatPageState extends State<RiwayatPage> {
  static const String _riwayatPrefsKey = 'banjirsiaga_riwayat';

  List<RiwayatItem> _items = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    loadRiwayat();
  }

  /// Memuat ulang daftar riwayat dari penyimpanan lokal.
  Future<void> loadRiwayat() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_riwayatPrefsKey);
    final loaded = raw != null && raw.isNotEmpty
        ? RiwayatItem.decodeList(raw)
        : <RiwayatItem>[];

    if (!mounted) return;
    setState(() {
      _items = loaded;
      _isLoading = false;
    });
  }

  Future<void> _deleteItem(String id) async {
    final updated = _items.where((e) => e.id != id).toList();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_riwayatPrefsKey, RiwayatItem.encodeList(updated));
    if (!mounted) return;
    setState(() => _items = updated);
  }

  Future<void> _shareItem(RiwayatItem item) async {
    final text =
        'BanjirSiaga Lampung — Panduan Siaga ${item.lokasi}\n'
        'Cuaca: ${item.cuaca}\n\n'
        '${item.hasilMarkdown}';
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
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.history_toggle_off,
                size: 56,
                color: Theme.of(context).colorScheme.outline,
              ),
              const SizedBox(height: 12),
              Text(
                'Belum ada riwayat tersimpan',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Hasil analisis di tab Cek Siaga yang Anda simpan akan muncul di sini dan dapat diakses secara offline.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: _items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final item = _items[index];
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: ExpansionTile(
            title: Text(
              item.lokasi,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text('${item.cuaca} • ${_formatDate(item.createdAt)}'),
            childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: item.lingkungan
                      .map((e) => Chip(label: Text(e)))
                      .toList(),
                ),
              ),
              const SizedBox(height: 8),
              MarkdownBody(
                data: item.hasilMarkdown,
                selectable: true,
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () => _deleteItem(item.id),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Hapus'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.tonalIcon(
                    onPressed: () => _shareItem(item),
                    icon: const Icon(Icons.share_outlined),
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
}
