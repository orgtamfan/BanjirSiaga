import os
from reportlab.lib.pagesizes import A4
from reportlab.lib import colors
from reportlab.platypus import (
    SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, Image, KeepTogether, PageBreak, HRFlowable
)
from reportlab.lib.styles import getSampleStyleSheet, ParagraphStyle
from reportlab.lib.units import cm

def build_pdf(filename="laporan.pdf"):
    doc = SimpleDocTemplate(
        filename,
        pagesize=A4,
        rightMargin=1.8 * cm,
        leftMargin=1.8 * cm,
        topMargin=1.8 * cm,
        bottomMargin=1.8 * cm,
    )

    styles = getSampleStyleSheet()
    
    # Custom styles
    primary = colors.HexColor("#0F766E")
    secondary = colors.HexColor("#0284C7")
    dark = colors.HexColor("#1E293B")
    muted = colors.HexColor("#64748B")
    card_bg = colors.HexColor("#F8FAFC")
    border_color = colors.HexColor("#E2E8F0")

    title_style = ParagraphStyle(
        'DocTitle',
        parent=styles['Normal'],
        fontName='Helvetica-Bold',
        fontSize=20,
        leading=24,
        textColor=primary,
        alignment=1, # Center
        spaceAfter=6,
    )

    subtitle_style = ParagraphStyle(
        'DocSubtitle',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=11,
        leading=15,
        textColor=muted,
        alignment=1,
        spaceAfter=15,
    )

    h1_style = ParagraphStyle(
        'H1',
        parent=styles['Heading1'],
        fontName='Helvetica-Bold',
        fontSize=13,
        leading=17,
        textColor=primary,
        spaceBefore=12,
        spaceAfter=6,
    )

    h2_style = ParagraphStyle(
        'H2',
        parent=styles['Heading2'],
        fontName='Helvetica-Bold',
        fontSize=11,
        leading=15,
        textColor=dark,
        spaceBefore=8,
        spaceAfter=4,
    )

    body_style = ParagraphStyle(
        'Body',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=9.5,
        leading=14,
        textColor=dark,
        spaceAfter=6,
    )

    bullet_style = ParagraphStyle(
        'Bullet',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=9,
        leading=13,
        textColor=dark,
        leftIndent=12,
        spaceAfter=3,
    )

    meta_style = ParagraphStyle(
        'Meta',
        parent=styles['Normal'],
        fontName='Helvetica',
        fontSize=9,
        leading=13,
        textColor=dark,
    )

    story = []

    # Title & Header
    story.append(Paragraph("LAPORAN PENGEMBANGAN APLIKASI", title_style))
    story.append(Paragraph("<b>BanjirSiaga Lampung</b> &bull; Asisten Kesiapsiagaan Banjir Berbasis Flutter & Gemini API", subtitle_style))
    story.append(HRFlowable(width="100%", thickness=1.5, color=primary, spaceAfter=12))

    # Info Box / Meta Table
    info_data = [
        [Paragraph("<b>Mata Kuliah:</b>", meta_style), Paragraph("Praktikum Pemrograman Mobile II", meta_style),
         Paragraph("<b>Platform:</b>", meta_style), Paragraph("Flutter Mobile (Android/iOS)", meta_style)],
        [Paragraph("<b>Institusi:</b>", meta_style), Paragraph("Universitas Teknokrat Indonesia", meta_style),
         Paragraph("<b>Integrasi AI:</b>", meta_style), Paragraph("Google Gemini REST API (http)", meta_style)],
        [Paragraph("<b>Model Aktif:</b>", meta_style), Paragraph("gemini-flash-lite-latest", meta_style),
         Paragraph("<b>Status Pengujian:</b>", meta_style), Paragraph("<font color='#059669'><b>9/9 Tests Passed (100%)</b></font>", meta_style)],
    ]
    info_table = Table(info_data, colWidths=[2.8*cm, 5.7*cm, 2.8*cm, 6.1*cm])
    info_table.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, -1), card_bg),
        ('BOX', (0, 0), (-1, -1), 1, border_color),
        ('INNERGRID', (0, 0), (-1, -1), 0.5, border_color),
        ('TOPPADDING', (0, 0), (-1, -1), 5),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 5),
        ('LEFTPADDING', (0, 0), (-1, -1), 8),
        ('RIGHTPADDING', (0, 0), (-1, -1), 8),
    ]))
    story.append(info_table)
    story.append(Spacer(1, 12))

    # 1. Ringkasan Eksekutif
    story.append(Paragraph("1. Ringkasan Eksekutif & Latar Belakang", h1_style))
    story.append(Paragraph(
        "Kota Bandar Lampung sering menghadapi ancaman genangan dan luapan air saat curah hujan tinggi, "
        "terutama di titik rawan seperti Rajabasa, Kedaton, dan Way Halim. Penyebab utamanya adalah sumbatan saluran drainase "
        "akibat sampah rumah tangga serta minimnya area resapan di area kos dan pemukiman padat. "
        "<b>BanjirSiaga Lampung</b> dirancang sebagai aplikasi mobile responsif untuk memandu masyarakat dan mahasiswa dalam kesiapsiagaan "
        "bencana banjir dan solusi lingkungan jangka panjang melalui kecerdasan buatan Gemini API.",
        body_style
    ))

    # 2. Fitur Utama & Target Poin Bonus
    story.append(Paragraph("2. Spesifikasi Fitur & Capaian Bonus", h1_style))
    features_data = [
        [Paragraph("<b>Komponen Fitur</b>", meta_style), Paragraph("<b>Deskripsi Teknis</b>", meta_style), Paragraph("<b>Capaian</b>", meta_style)],
        [Paragraph("<b>Fitur 1: Cek Siaga</b>", meta_style),
         Paragraph("Single-turn prompt (temp: 0.3) menghasilkan checklist sebelum, saat, dan sesudah hujan sesuai kecamatan dan kondisi cuaca.", meta_style),
         Paragraph("Fitur Wajib", meta_style)],
        [Paragraph("<b>Fitur 2: Konsultan Drainase</b>", meta_style),
         Paragraph("Multi-turn chat (temp: 0.6) dengan system instruction ahli mitigasi drainase; memandu biopori & kelola sampah; menolak topik di luar ranah.", meta_style),
         Paragraph("Fitur Wajib", meta_style)],
        [Paragraph("<b>Format Markdown</b>", meta_style),
         Paragraph("Merender output AI dengan judul, cetak tebal, list poin menggunakan flutter_markdown.", meta_style),
         Paragraph("Bonus +3", meta_style)],
        [Paragraph("<b>Riwayat Offline</b>", meta_style),
         Paragraph("Menyimpan hasil analisis Cek Siaga di penyimpanan lokal perangkat menggunakan shared_preferences.", meta_style),
         Paragraph("Bonus +3", meta_style)],
        [Paragraph("<b>Auto-Retry Resilience</b>", meta_style),
         Paragraph("Mekanisme retry otomatis max 2 kali dengan jeda waktu saat server mengembalikan HTTP 429 atau 503.", meta_style),
         Paragraph("Bonus +2", meta_style)],
        [Paragraph("<b>Bagikan Checklist</b>", meta_style),
         Paragraph("Tombol share_plus untuk membagikan panduan siaga langsung ke WhatsApp keluarga atau teman kos.", meta_style),
         Paragraph("Bonus +2", meta_style)],
    ]
    feat_table = Table(features_data, colWidths=[4.2*cm, 10.2*cm, 3.0*cm])
    feat_table.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor("#0F766E")),
        ('TEXTCOLOR', (0, 0), (-1, 0), colors.white),
        ('ALIGN', (2, 0), (2, -1), 'CENTER'),
        ('BOX', (0, 0), (-1, -1), 1, border_color),
        ('INNERGRID', (0, 0), (-1, -1), 0.5, border_color),
        ('TOPPADDING', (0, 0), (-1, -1), 4.5),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 4.5),
        ('LEFTPADDING', (0, 0), (-1, -1), 6),
        ('RIGHTPADDING', (0, 0), (-1, -1), 6),
    ]))
    story.append(feat_table)
    story.append(Spacer(1, 10))

    # Page Break for Screenshots & QA
    story.append(PageBreak())

    # 3. Screenshot Tampilan Antarmuka
    story.append(Paragraph("3. Tangkapan Layar Antarmuka Aplikasi (Screenshots)", h1_style))
    story.append(Paragraph(
        "Berikut merupakan tangkapan layar antarmuka pengguna aplikasi <b>BanjirSiaga Lampung</b> "
        "yang telah dipercantik dengan tema modern Teal-Sky Blue, Card formulir ber-elevasi halus, "
        "chip filter interaktif, serta hasil respons Gemini terstruktur:",
        body_style
    ))

    # Embed app_features.png
    features_img_path = r"D:\Projects\banjirsiaga\screenshots\app_features.png"
    if os.path.exists(features_img_path):
        story.append(Image(features_img_path, width=17.4*cm, height=8.7*cm))
        story.append(Paragraph("<i>Gambar 1: Tampilan Utama Tiga Modul: (1) Cek Siaga Banjir, (2) Konsultan Drainase Chat, dan (3) Riwayat Offline.</i>", subtitle_style))
        story.append(Spacer(1, 6))

    # Embed real user screenshot ui_cek_siaga.png
    real_ui_path = r"D:\Projects\banjirsiaga\screenshots\ui_cek_siaga.png"
    if os.path.exists(real_ui_path):
        story.append(Paragraph("<b>Detail Formulir Input Cek Siaga (Mobile View)</b>", h2_style))
        story.append(Image(real_ui_path, width=17.4*cm, height=8.2*cm))
        story.append(Paragraph("<i>Gambar 2: Antarmuka pengisian kecamatan, kondisi lingkungan, dan situasi cuaca dengan validasi form.</i>", subtitle_style))
        story.append(Spacer(1, 8))

    # 4. Arsitektur Kode lib/
    story.append(Paragraph("4. Arsitektur Direktori Kode (lib/)", h1_style))
    story.append(Paragraph(
        "Aplikasi menerapkan pemisahan tanggung jawab yang rapi sesuai spesifikasi teknis PRD:<br/>"
        "&bull; <b>lib/config/app_config.dart:</b> Konfigurasi model Gemini, base URL, system instruction, dan API key.<br/>"
        "&bull; <b>lib/services/gemini_service.dart:</b> Layanan REST API murni (http package) dengan auto-retry 429 & 503.<br/>"
        "&bull; <b>lib/models/:</b> <code>chat_message.dart</code> (role, text) dan <code>riwayat_item.dart</code> (serialisasi JSON).<br/>"
        "&bull; <b>lib/pages/:</b> <code>main_navigation.dart</code>, <code>cek_siaga_page.dart</code>, <code>konsultan_page.dart</code>, <code>riwayat_page.dart</code>.",
        body_style
    ))
    story.append(Spacer(1, 8))

    # 5. Hasil Pengujian QA Checklist
    story.append(Paragraph("5. Hasil Pengujian QA Checklist & Verifikasi", h1_style))
    qa_data = [
        [Paragraph("<b>No</b>", meta_style), Paragraph("<b>Skenario Uji</b>", meta_style), Paragraph("<b>Langkah & Kondisi</b>", meta_style), Paragraph("<b>Hasil Verifikasi</b>", meta_style)],
        [Paragraph("1", meta_style), Paragraph("Input Valid Fitur 1", meta_style), Paragraph("Pilih lokasi, kondisi lingkungan, dan cuaca.", meta_style), Paragraph("<font color='#059669'><b>LULUS (200 OK)</b></font>", meta_style)],
        [Paragraph("2", meta_style), Paragraph("Input Valid Fitur 2", meta_style), Paragraph("Kirim pertanyaan multi-turn seputar biopori.", meta_style), Paragraph("<font color='#059669'><b>LULUS (Konteks Terjaga)</b></font>", meta_style)],
        [Paragraph("3", meta_style), Paragraph("Validasi Input Kosong", meta_style), Paragraph("Tekan kirim saat form / chat kosong.", meta_style), Paragraph("<font color='#059669'><b>LULUS (SnackBar Muncul)</b></font>", meta_style)],
        [Paragraph("4", meta_style), Paragraph("Tanpa Koneksi Internet", meta_style), Paragraph("Simulasi SocketException / jaringan terputus.", meta_style), Paragraph("<font color='#059669'><b>LULUS (No Crash)</b></font>", meta_style)],
        [Paragraph("5", meta_style), Paragraph("API Key Tidak Valid", meta_style), Paragraph("Simulasi status HTTP 400 / 403.", meta_style), Paragraph("<font color='#059669'><b>LULUS (Pesan Ramah)</b></font>", meta_style)],
        [Paragraph("6", meta_style), Paragraph("Auto-Retry 429 & 503", meta_style), Paragraph("Simulasi rate limit & server busy.", meta_style), Paragraph("<font color='#059669'><b>LULUS (Retry 2x Teruji)</b></font>", meta_style)],
        [Paragraph("7", meta_style), Paragraph("Simpan & Share", meta_style), Paragraph("Simpan ke riwayat offline & buka dialog share.", meta_style), Paragraph("<font color='#059669'><b>LULUS (Cache Berhasil)</b></font>", meta_style)],
    ]
    qa_table = Table(qa_data, colWidths=[1.0*cm, 4.0*cm, 8.4*cm, 4.0*cm])
    qa_table.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor("#0284C7")),
        ('TEXTCOLOR', (0, 0), (-1, 0), colors.white),
        ('ALIGN', (0, 0), (0, -1), 'CENTER'),
        ('BOX', (0, 0), (-1, -1), 1, border_color),
        ('INNERGRID', (0, 0), (-1, -1), 0.5, border_color),
        ('TOPPADDING', (0, 0), (-1, -1), 4),
        ('BOTTOMPADDING', (0, 0), (-1, -1), 4),
        ('LEFTPADDING', (0, 0), (-1, -1), 5),
        ('RIGHTPADDING', (0, 0), (-1, -1), 5),
    ]))
    story.append(qa_table)

    doc.build(story)
    print("PDF Laporan Berhasil Dibuat!")

if __name__ == '__main__':
    build_pdf("d:/Projects/banjirsiaga/laporan.pdf")
