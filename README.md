# BanjirSiaga Lampung

Asisten cerdas berbasis **Flutter** dan **Google Gemini REST API** (`http` package) untuk kesiapsiagaan banjir, pengelolaan drainase, dan solusi resapan ramah lingkungan di wilayah Kota Bandar Lampung.

## Fitur Utama
1. **Cek Risiko & Checklist Kesiapsiagaan (Single-Turn, `temperature: 0.3`)**  
   Menghasilkan checklist tindakan sebelum, saat, dan sesudah hujan sesuai kecamatan, kondisi lingkungan, dan cuaca.
2. **Konsultan Resapan & Drainase (Multi-Turn Chat, `temperature: 0.6`)**  
   Percakapan interaktif berkelanjutan seputar lubang biopori, pembersihan selokan, dan manajemen sampah.
3. **Nilai Tambah**
   - Render respons terstruktur dengan `flutter_markdown`
   - Penyimpanan riwayat analisis offline dengan `shared_preferences`
   - Auto-retry otomatis maksimal 2 kali untuk status HTTP `429` & `503`
   - Berbagi checklist ke aplikasi pesan instan dengan `share_plus`

## Konfigurasi API Key
Demi keamanan (**Zero Hardcoded Key**), API Key tidak disimpan secara permanen di kode sumber. Gunakan `--dart-define` saat menjalankan aplikasi:

```bash
flutter run --dart-define=GEMINI_API_KEY=MASUKKAN_API_KEY_ANDA
```

Atau ubah nilai default di `lib/config/app_config.dart` hanya saat pengujian lokal, dan kembalikan ke `"GANTI-DENGAN-API-KEY"` sebelum mengarsipkan proyek.

## Platform yang Didukung

Proyek ini hanya menyediakan target Android dan Web. Jalankan aplikasi di perangkat Android atau di Chrome:

```bash
flutter devices
flutter run -d <android-device-id> --dart-define=GEMINI_API_KEY=MASUKKAN_API_KEY_ANDA
flutter run -d chrome --dart-define=GEMINI_API_KEY=MASUKKAN_API_KEY_ANDA
```

Folder platform iOS dan desktop tidak disertakan.

## Pengujian

Perintah berikut menjalankan analisis dan unit/widget test:

```bash
flutter analyze
flutter test
```
