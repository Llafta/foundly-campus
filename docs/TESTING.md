# Hasil pengujian TEMU

Terakhir dijalankan: 4 Desember 2026.

## Lolos

| Pemeriksaan | Hasil |
|---|---|
| `flutter test --no-pub` | 23 tes lulus: matching, ekstraksi draf suara, label foto, GPS/jarak, JSON cache, dan alur klaim + QR demo. |
| Firestore/Auth emulator | Lulus dengan `node tool/firestore_rules_smoke_test.mjs` pada project demo lokal. Memeriksa laporan, privasi jawaban, akses klaim, skor buatan klien, transisi status, QR privat, penyelesaian, dan pencegahan replay. |
| `flutter build apk --debug --no-pub` | APK debug berhasil dibuat. |

## Perlu perhatian

`flutter analyze --no-pub` tidak menemukan error, tetapi keluar dengan kode 1 karena 30 temuan level `info` (`curly_braces_in_flow_control_structures`). Ini lint style, tersebar di layar dan repository.

## Belum bisa dibuktikan lewat tes otomatis lokal

Fitur ini bergantung pada perangkat atau layanan eksternal, sehingga perlu uji manual pada ponsel: izin dan hasil mikrofon Speech-to-Text, kamera/galeri dan pemindai QR, lokasi GPS aktual, Bluetooth/Wi-Fi Direct Nearby, TTS melalui speaker, notifikasi waktu nyata dua akun, serta sign-in dan sinkronisasi Firebase proyek aktif. Pengujian emulator Firestore di atas memakai `demo-temu`, bukan proyek Firebase aktif.

`test/widget_test.dart` masih berupa placeholder; belum ada tes interaksi UI end-to-end.
