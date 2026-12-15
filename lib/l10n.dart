// Lightweight bilingual string system for TEMU.
//
// Supported locales: 'en' (English, default) and 'id' (Indonesian).
// Device locale is used as the initial default; falls back to English.
// Users can override via the language toggle in Profile > Preferences.
// The selected locale is persisted in SharedPreferences ('app_locale').
//
// Usage:
//   final s = AppStrings.of(context);
//   Text(s.signIn)
//
// Never translate user-generated content (report titles, descriptions,
// verification questions/answers, names, or location strings the user typed).

import 'package:flutter/material.dart';

import 'services/local_store.dart';

// ---------------------------------------------------------------------------
// InheritedWidget that holds the current locale.
// ---------------------------------------------------------------------------

class AppLocale extends InheritedWidget {
  final String locale; // 'en' or 'id'

  const AppLocale({
    super.key,
    required this.locale,
    required super.child,
  });

  static AppLocale? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppLocale>();

  @override
  bool updateShouldNotify(AppLocale old) => locale != old.locale;
}

// ---------------------------------------------------------------------------
// AppStrings — the full bilingual string catalogue.
// ---------------------------------------------------------------------------

class AppStrings {
  final String locale;
  const AppStrings._(this.locale);

  factory AppStrings.of(BuildContext context) {
    final l = AppLocale.maybeOf(context)?.locale ?? 'en';
    return AppStrings._(l);
  }

  bool get _id => locale == 'id';

  // ── Auth ──────────────────────────────────────────────────────────────────
  String get signIn => _id ? 'Masuk' : 'Sign in';
  String get signOut => _id ? 'Keluar' : 'Sign out';
  String get createAccount => _id ? 'Buat Akun' : 'Create account';
  String get campusEmail => _id ? 'Email Kampus' : 'Campus Email';
  String get password => _id ? 'Kata Sandi' : 'Password';
  String get fullName => _id ? 'Nama Lengkap' : 'Full Name';
  String get forgotPassword => _id ? 'Lupa Kata Sandi?' : 'Forgot Password?';
  String get passwordResetTitle => _id ? 'Reset Akun' : 'Reset account access';
  String get passwordResetBody =>
      _id ? 'Kami akan mengirim tautan reset jika akun ada.' : 'We\'ll email a reset link if the account exists.';
  String get sendResetLink => _id ? 'Kirim tautan reset' : 'Send reset link';
  String get alreadyHaveAccount => _id ? 'Sudah punya akun? ' : 'Already have an account? ';
  String get newToTemu => _id ? 'Baru di TEMU? ' : 'New to TEMU? ';
  String get accountType => _id ? 'Jenis akun' : 'Account type';
  String get student => _id ? 'Mahasiswa' : 'Student';
  String get staff => _id ? 'Staf' : 'Staff';
  String get continueAsGuest => _id ? 'Lanjutkan sebagai Tamu' : 'Continue as guest';
  String get enterHome => _id ? 'Masuk ke Beranda' : 'Enter Home';
  String get demoMode => _id ? 'MODE DEMO' : 'DEMO MODE';
  String get demoBody =>
      _id ? 'Tanpa Firebase. Data hanya di perangkat ini.' : 'No Firebase connection. Data stays on this device only.';
  String get invalidEmail => _id ? 'Masukkan email yang valid' : 'Enter a valid email';
  String get passwordTooShort => _id ? 'Minimal 6 karakter' : 'At least 6 characters';
  String get enterName => _id ? 'Masukkan nama Anda' : 'Enter your name';

  // ── Home ──────────────────────────────────────────────────────────────────
  String get search => _id ? 'Cari' : 'Search';
  String get searchHint => _id ? 'Cari laporan…' : 'Search reports…';
  String get allItems => _id ? 'Semua' : 'All';
  String get nearby => _id ? 'Terdekat' : 'Nearby';
  String get noReportsFound => _id ? 'Tidak ada laporan ditemukan.' : 'No reports found.';
  String get noReportsYet =>
      _id ? 'Belum ada laporan. Jadilah yang pertama!' : 'No reports yet. Be the first to post one!';
  String get reportLost => _id ? 'Lapor Hilang' : 'Report Lost';
  String get reportFound => _id ? 'Lapor Temuan' : 'Report Found';

  // ── Lost tab ──────────────────────────────────────────────────────────────
  String get lostItems => _id ? 'Barang hilang' : 'Lost items';
  String get activeReports => _id ? 'laporan aktif' : 'active reports';

  // ── Report card ───────────────────────────────────────────────────────────
  String get statusOpen => _id ? 'Aktif' : 'Open';
  String get statusMatched => _id ? 'Cocok' : 'Matched';
  String get statusResolved => _id ? 'Selesai' : 'Resolved';
  String get matchScore => _id ? 'Skor Cocok' : 'Match score';

  // ── Report form ───────────────────────────────────────────────────────────
  String get newReport => _id ? 'Laporan baru' : 'New report';
  String get reportLostItem => _id ? 'Laporkan barang hilang' : 'Report a lost item';
  String get reportFoundItem => _id ? 'Laporkan barang temuan' : 'Report a found item';
  String get describeByVoice => _id ? 'Deskripsikan dengan suara' : 'Describe it by voice';
  String get voiceHint =>
      _id ? 'Suara mengisi deskripsi. Periksa sebelum posting.' : 'Speech fills the description. Review and edit before posting.';
  String get speak => _id ? 'Bicara' : 'Speak';
  String get stop => _id ? 'Berhenti' : 'Stop';
  String get speechLanguage => _id ? 'Bahasa ucapan' : 'Speech language';
  String get itemEvidence => _id ? 'Bukti barang' : 'Item evidence';
  String get itemInfo => _id ? 'Informasi barang' : 'Item information';
  String get category => _id ? 'Kategori' : 'Category';
  String get chooseCategory => _id ? 'Pilih kategori' : 'Choose a category';
  String get location => _id ? 'Lokasi' : 'Location';
  String get chooseLocation => _id ? 'Pilih lokasi' : 'Choose a location';
  String get titleLabel => _id ? 'Judul' : 'Title';
  String get description => _id ? 'Deskripsi' : 'Description';
  String get privateDetail => _id ? 'Catatan Pribadi' : 'Private Note';
  String get ownershipCheck => _id ? 'Verifikasi Kepemilikan' : 'Ownership check';
  String get ownershipHint =>
      _id ? 'Hanya pemilik yang bisa baca jawaban ini.' : 'Only the owner can read these answers.';
  String get question => _id ? 'Pertanyaan' : 'Question';
  String get privateAnswer => _id ? 'Jawaban Pribadi' : 'Private answer';
  String get postLostReport => _id ? 'Kirim Laporan Hilang' : 'Post Lost Report';
  String get postFoundReport => _id ? 'Kirim Laporan Temuan' : 'Post Found Report';
  String get takePhoto => _id ? 'Ambil Foto' : 'Take Photo';
  String get gallery => _id ? 'Galeri' : 'Gallery';
  String get useGps => _id ? 'Gunakan GPS' : 'Use GPS';
  String get locating => _id ? 'Mencari…' : 'Locating';
  String get incompleteQA =>
      _id ? 'Lengkapi tiga pertanyaan dan jawaban kepemilikan.' : 'Complete all three private ownership questions and answers.';

  // ── Report detail ─────────────────────────────────────────────────────────
  String get reportDetail => _id ? 'Detail Laporan' : 'Report detail';
  String get handoverNote => _id ? 'Catatan Serah Terima' : 'Handover note';
  String get matchFound => _id ? 'Cocok Ditemukan' : 'Match Found';
  String get claimItem => _id ? 'Klaim Barang Ini' : 'Claim this item';
  String get editReport => _id ? 'Edit Laporan' : 'Edit report';
  String get shareReport => _id ? 'Bagikan' : 'Share';

  // ── Ownership claims ──────────────────────────────────────────────────────
  String get ownershipClaims => _id ? 'Klaim Kepemilikan' : 'Ownership claims';
  String get yourClaim => _id ? 'Klaim Anda' : 'Your claim';
  String get noClaims => _id ? 'Belum ada klaim.' : 'No claims yet.';
  String get claimStatus => _id ? 'Status klaim' : 'Claim status';
  String get safePoint => _id ? 'Titik serah terima' : 'Safe point';
  String get verifyClaim => _id ? 'Verifikasi Klaim' : 'Verify claim';
  String get reject => _id ? 'Tolak' : 'Reject';
  String get showHandoverQr => _id ? 'Tampilkan QR Serah Terima' : 'Show handover QR';
  String get showQrAgain => _id ? 'Tampilkan QR lagi' : 'Show QR again';
  String get scanHolderQr => _id ? 'Pindai QR Pemegang' : 'Scan holder\'s QR';
  String get confirmHandover => _id ? 'Konfirmasi Serah Terima' : 'Confirm handover';
  String get handoverCompleted => _id ? 'Serah terima selesai.' : 'Handover completed.';
  String get oneTimeHandoverQr => _id ? 'QR Serah Terima Sekali Pakai' : 'One time handover QR';
  String get meetAt => _id ? 'Bertemu di' : 'Meet at';
  String get scanHandoverQr => _id ? 'Pindai QR serah terima' : 'Scan handover QR';
  String get fewAnswersMatch =>
      _id ? 'Kurang dari 2 jawaban cocok. Periksa sebelum menerima.' : 'Fewer than 2 answers match. Review carefully before accepting.';

  // ── Handover form (modal) ─────────────────────────────────────────────────
  String get claimThisItem => _id ? 'Klaim Barang Ini' : 'Claim this item';
  String get yourAnswers => _id ? 'Jawaban Anda' : 'Your answers';
  String get dropPoint => _id ? 'Titik Pengambilan' : 'Drop-off point';
  String get submitClaim => _id ? 'Kirim Klaim' : 'Submit claim';

  // ── Notifications ─────────────────────────────────────────────────────────
  String get notifications => _id ? 'Notifikasi' : 'Notifications';
  String get all => _id ? 'Semua' : 'All';
  String get unread => _id ? 'Belum Dibaca' : 'Unread';
  String get markAllRead => _id ? 'Tandai semua dibaca' : 'Mark all as read';
  String get noNotifications => _id ? 'Tidak ada notifikasi.' : 'No notifications.';

  // ── Profile ───────────────────────────────────────────────────────────────
  String get profile => _id ? 'Profil' : 'Profile';
  String get preferences => _id ? 'Preferensi' : 'Preferences';
  String get voiceAlerts => _id ? 'Peringatan suara' : 'Voice alerts';
  String get voiceAlertsSubtitle => _id ? 'Baca cocok baru dengan suara' : 'Read new matches aloud';
  String get language => _id ? 'Bahasa' : 'Language';
  String get languageSubtitle => _id ? 'Indonesia / English' : 'Indonesian / English';
  String get support => _id ? 'Dukungan' : 'Support';
  String get myReports => _id ? 'Laporan Saya' : 'My reports';
  String get noReportsHistory => _id ? 'Laporan Anda akan muncul di sini.' : 'Your reports will appear here.';
  String get lost => _id ? 'Hilang' : 'Lost';
  String get found => _id ? 'Temuan' : 'Found';
  String get resolved => _id ? 'Selesai' : 'Resolved';
  String get demo => _id ? 'DEMO' : 'DEMO';
  String get live => _id ? 'LIVE' : 'LIVE';

  // ── Guest profile ─────────────────────────────────────────────────────────
  String get guest => _id ? 'Tamu' : 'Guest';
  String get guestSubtitle => _id ? 'Masuk untuk klaim dan sinkronisasi laporan' : 'Sign in to claim items and sync reports';
  String get noSavedReports => _id ? 'Belum ada laporan tersimpan' : 'No saved reports yet';
  String get noSavedReportsHint =>
      _id ? 'Masuk atau buat akun untuk menyimpan laporan.' : 'Sign in or create an account to save reports and track handovers.';
  String get campusGuidelines => _id ? 'Panduan Lost & Found Kampus' : 'Campus Lost & Found Guidelines';
  String get guidePublicPlace => _id ? 'Bertemu di tempat umum di kampus.' : 'Meet in a public campus place.';
  String get guideAskDetails => _id ? 'Minta detail yang hanya diketahui pemilik.' : 'Ask for details only the owner knows.';
  String get guideNoSerial => _id ? 'Jangan posting nomor seri secara publik.' : 'Never post serial or ID numbers publicly.';
  String get contactSupport => _id ? 'Hubungi Meja Dukungan Kampus' : 'Contact Campus Support Desk';

  // ── Offline / Nearby ──────────────────────────────────────────────────────
  String get offlineMode => _id ? 'Mode Offline' : 'Offline mode';
  String get nearbyTools => _id ? 'Alat Terdekat' : 'Nearby tools';

  // ── Common states ─────────────────────────────────────────────────────────
  String get loading => _id ? 'Memuat…' : 'Loading…';
  String get error => _id ? 'Terjadi kesalahan.' : 'Something went wrong.';
  String get close => _id ? 'Tutup' : 'Close';
  String get cancel => _id ? 'Batal' : 'Cancel';
  String get sending => _id ? 'Mengirim…' : 'Sending…';
  String get back => _id ? 'Kembali' : 'Back';
  String get couldNotLoadHistory => _id ? 'Tidak dapat memuat riwayat.' : 'Could not load history.';
  String get couldNotLoadClaims => _id ? 'Tidak dapat memuat klaim.' : 'Could not load claims.';
  String get noClaimsYet => _id ? 'Belum ada klaim.' : 'No claims yet.';
}

// ---------------------------------------------------------------------------
// AppLocaleScope — wraps the app and provides the locale.
// ---------------------------------------------------------------------------

class AppLocaleScope extends StatefulWidget {
  final Widget child;
  const AppLocaleScope({super.key, required this.child});

  @override
  State<AppLocaleScope> createState() => AppLocaleScopeState();

  static AppLocaleScopeState? of(BuildContext context) =>
      context.findAncestorStateOfType<AppLocaleScopeState>();
}

class AppLocaleScopeState extends State<AppLocaleScope> {
  late String _locale;

  @override
  void initState() {
    super.initState();
    _locale = LocalStore.instance.appLocale ?? _deviceLocale();
  }

  String _deviceLocale() {
    final lang = WidgetsBinding.instance.platformDispatcher.locale.languageCode;
    return lang == 'id' ? 'id' : 'en';
  }

  String get locale => _locale;

  Future<void> setLocale(String locale) async {
    await LocalStore.instance.setAppLocale(locale);
    if (mounted) setState(() => _locale = locale);
  }

  @override
  Widget build(BuildContext context) => AppLocale(
        locale: _locale,
        child: widget.child,
      );
}
