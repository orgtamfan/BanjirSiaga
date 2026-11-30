import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/riwayat_item.dart';
import '../services/gemini_service.dart';

/// Halaman Fitur 1: Cek Risiko & Checklist Kesiapsiagaan (Single-Turn Prompt).
class CekSiagaPage extends StatefulWidget {
  final GeminiService? geminiService;
  final VoidCallback? onRiwayatSaved;

  const CekSiagaPage({
    super.key,
    this.geminiService,
    this.onRiwayatSaved,
  });

  @override
  State<CekSiagaPage> createState() => _CekSiagaPageState();
}

class _CekSiagaPageState extends State<CekSiagaPage> {
  static const String _riwayatPrefsKey = 'banjirsiaga_riwayat';

  static const List<String> _lokasiOptions = [
    'Rajabasa',
    'Kedaton',
    'Way Halim',
    'Tanjung Karang',
    'Sukarame',
    'Teluk Betung',
    'Kemiling',
    'Panjang',
  ];

  static const List<String> _lingkunganOptions = [
    'Dekat sungai/kali',
    'Selokan sempit/tersumbat',
    'Rumah/kos lantai 1',
    'Halaman beton minim resapan',
    'Area langganan genangan',
  ];

  static const List<String> _cuacaOptions = [
    'Mendung pekat & angin kencang',
    'Hujan ringan berjam-jam',
    'Hujan deras disertai petir',
    'Pasca hujan / air mulai naik',
  ];

  late final GeminiService _geminiService;
  String? _selectedLokasi;
  final Set<String> _selectedLingkungan = {};
  String? _selectedCuaca;

  bool _isLoading = false;
  String? _errorMessage;
  String? _markdownResult;
  bool _isSaved = false;

  @override
  void initState() {
    super.initState();
    _geminiService = widget.geminiService ?? GeminiService();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Theme.of(context).colorScheme.error : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _analisisRisiko() async {
    if (_selectedLokasi == null ||
        _selectedLingkungan.isEmpty ||
        _selectedCuaca == null) {
      _showSnackBar(
        'Pilih lokasi, minimal 1 kondisi lingkungan, dan kondisi cuaca terlebih dahulu.',
        isError: true,
      );
      return;
    }

    // Cek apakah analisis dengan kombinasi input yang sama persis sudah pernah ada di riwayat
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_riwayatPrefsKey);
    if (raw != null && raw.isNotEmpty) {
      final items = RiwayatItem.decodeList(raw);
      final existingIndex = items.indexWhere((item) {
        final sameLokasi = item.lokasi.toLowerCase() == _selectedLokasi!.toLowerCase();
        final sameCuaca = item.cuaca.toLowerCase() == _selectedCuaca!.toLowerCase();
        final envA = item.lingkungan.map((e) => e.trim().toLowerCase()).toSet();
        final envB = _selectedLingkungan.map((e) => e.trim().toLowerCase()).toSet();
        return sameLokasi && sameCuaca && envA.containsAll(envB) && envB.containsAll(envA);
      });

      if (existingIndex != -1) {
        final existingItem = items[existingIndex];
        if (!mounted) return;
        setState(() {
          _markdownResult = existingItem.hasilMarkdown;
          _isLoading = false;
          _isSaved = true;
          _errorMessage = null;
        });
        _showSnackBar(
          'Analisis untuk kondisi ini sudah ada di Riwayat. Membuka hasil tersimpan.',
        );
        return;
      }
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _markdownResult = null;
      _isSaved = false;
    });

    try {
      final result = await _geminiService.generateChecklist(
        lokasi: _selectedLokasi!,
        lingkungan: _selectedLingkungan.toList(),
        cuaca: _selectedCuaca!,
      );
      if (!mounted) return;
      setState(() {
        _markdownResult = result;
        _isLoading = false;
      });
      // Simpan otomatis ke riwayat lokal offline
      await _simpanKeRiwayat(otomatis: true);
    } on GeminiException catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = e.message;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Terjadi kesalahan tidak terduga. Silakan coba lagi.';
        _isLoading = false;
      });
    }
  }

  Future<void> _simpanKeRiwayat({bool otomatis = false}) async {
    if (_markdownResult == null || (_isSaved && !otomatis)) return;

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_riwayatPrefsKey);
    final items = raw != null && raw.isNotEmpty
        ? RiwayatItem.decodeList(raw)
        : <RiwayatItem>[];

    final newItem = RiwayatItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      lokasi: _selectedLokasi!,
      lingkungan: _selectedLingkungan.toList(),
      cuaca: _selectedCuaca!,
      hasilMarkdown: _markdownResult!,
      createdAt: DateTime.now(),
    );

    items.insert(0, newItem);
    await prefs.setString(_riwayatPrefsKey, RiwayatItem.encodeList(items));

    if (!mounted) return;
    setState(() => _isSaved = true);
    widget.onRiwayatSaved?.call();
    if (!otomatis) {
      _showSnackBar('Checklist berhasil disimpan ke Riwayat lokal.');
    }
  }

  Future<void> _bagikanChecklist() async {
    if (_markdownResult == null) return;
    final shareText =
        'BanjirSiaga Lampung — Panduan Siaga $_selectedLokasi\n'
        'Cuaca: $_selectedCuaca\n\n'
        '$_markdownResult';
    await SharePlus.instance.share(ShareParams(text: shareText));
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Banner edukasi dengan styling modern
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  colorScheme.primary.withValues(alpha: 0.12),
                  colorScheme.secondary.withValues(alpha: 0.08),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colorScheme.primary.withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.water_drop, color: colorScheme.primary, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Deteksi Dini & Mitigasi Banjir',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: colorScheme.primary,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Pilih kondisi lingkungan dan cuaca tempat tinggal Anda di Bandar Lampung untuk mendapatkan panduan kesiapsiagaan dari Gemini AI.',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade700,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Card Form Input
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Formulir Kondisi Wilayah',
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.2,
                        ),
                  ),
                  const SizedBox(height: 16),

                  // Dropdown Lokasi
                  DropdownButtonFormField<String>(
                    initialValue: _selectedLokasi,
                    decoration: const InputDecoration(
                      labelText: 'Lokasi / Kecamatan',
                      prefixIcon: Icon(Icons.location_on_outlined),
                      helperText: 'Pilih kecamatan tempat tinggal Anda',
                    ),
                    items: _lokasiOptions
                        .map((loc) => DropdownMenuItem(value: loc, child: Text(loc)))
                        .toList(),
                    onChanged: _isLoading
                        ? null
                        : (val) => setState(() => _selectedLokasi = val),
                  ),
                  const SizedBox(height: 20),

                  // Chips Kondisi Lingkungan
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Kondisi Lingkungan',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      Text(
                        'Bisa pilih > 1',
                        style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _lingkunganOptions.map((item) {
                      final selected = _selectedLingkungan.contains(item);
                      return FilterChip(
                        label: Text(item),
                        selected: selected,
                        showCheckmark: true,
                        selectedColor: colorScheme.primary.withValues(alpha: 0.18),
                        checkmarkColor: colorScheme.primary,
                        labelStyle: TextStyle(
                          color: selected ? colorScheme.primary : Colors.grey.shade800,
                          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                          fontSize: 12,
                        ),
                        side: BorderSide(
                          color: selected ? colorScheme.primary : const Color(0xFFCBD5E1),
                          width: selected ? 1.4 : 1,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        onSelected: _isLoading
                            ? null
                            : (val) {
                                setState(() {
                                  if (val) {
                                    _selectedLingkungan.add(item);
                                  } else {
                                    _selectedLingkungan.remove(item);
                                  }
                                });
                              },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  // Dropdown Cuaca
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCuaca,
                    decoration: const InputDecoration(
                      labelText: 'Kondisi Cuaca Saat Ini',
                      prefixIcon: Icon(Icons.cloud_outlined),
                      helperText: 'Pilih situasi hujan di lokasi',
                    ),
                    items: _cuacaOptions
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: _isLoading
                        ? null
                        : (val) => setState(() => _selectedCuaca = val),
                  ),
                  const SizedBox(height: 22),

                  FilledButton.icon(
                    onPressed: _isLoading ? null : _analisisRisiko,
                    icon: _isLoading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(Icons.auto_awesome),
                    label: Text(
                      _isLoading ? 'Menganalisis Risiko...' : 'Analisis Risiko & Buat Checklist',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_errorMessage != null) ...[
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFFCA5A5)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.error_outline, color: Color(0xFFDC2626), size: 22),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Gagal Memuat Analisis',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF991B1B),
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _errorMessage!,
                          style: const TextStyle(
                            color: Color(0xFFB91C1C),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (_markdownResult != null) ...[
            const SizedBox(height: 22),
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE2E8F0)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.08),
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(16),
                        topRight: Radius.circular(16),
                      ),
                      border: const Border(
                        bottom: BorderSide(color: Color(0xFFE2E8F0)),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.task_alt, color: colorScheme.primary, size: 20),
                            const SizedBox(width: 8),
                            Text(
                              'Hasil Analisis Kesiapsiagaan',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        Row(
                          children: [
                            IconButton.filledTonal(
                              visualDensity: VisualDensity.compact,
                              tooltip: _isSaved ? 'Tersimpan' : 'Simpan ke Riwayat',
                              onPressed: _isSaved ? null : _simpanKeRiwayat,
                              icon: Icon(_isSaved ? Icons.check : Icons.bookmark_add_outlined, size: 18),
                            ),
                            const SizedBox(width: 6),
                            IconButton.filled(
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Bagikan Checklist',
                              onPressed: _bagikanChecklist,
                              icon: const Icon(Icons.share_outlined, size: 18),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: MarkdownBody(
                      data: _markdownResult!,
                      selectable: true,
                      styleSheet: MarkdownStyleSheet.fromTheme(Theme.of(context)).copyWith(
                        h1: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: colorScheme.primary),
                        h2: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: colorScheme.primary),
                        h3: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
                        p: const TextStyle(fontSize: 13, height: 1.5),
                        listBullet: TextStyle(color: colorScheme.primary),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
