# TODO — Upgrade Design & Fitur Dashboard Pasien

> Source: `SPEC.md` + `tasks/plan.md` | Urutan kerja dari plan (bottom-up, vertikal).
> Setiap tugas harus lolos acceptance criteria + verifikasi sebelum dianggap selesai.

---

## Fase A — Fondasi Design & Navigasi

### [x] T1 — Tambah dependensi baru
- **Files:** `pubspec.yaml`
- **AC:** `shared_preferences`, `share_plus`, `path_provider`, `csv` terdaftar sebagai dependensi langsung.
- **Verifikasi:** `flutter pub get` sukses; `flutter analyze` bersih.
- **Commit:** `5b8175d`

### [x] T2 — Design tokens (palet teal/biru + dark)
- **Files:** `core/theme/app_colors.dart`, `core/theme/app_text_styles.dart`, `core/theme/app_theme.dart`
- **AC:** Palet primary teal (`#0D9488`/`#00695C`) + secondary biru; varian `darkColors`; `app_theme.dart` mengekspos `lightTheme` + `darkTheme`.
- **Verifikasi:** `flutter analyze` bersih; `flutter test` (semua tes lama) tetap hijau.
- **Commit:** `2782983`

### [x] T3 — Dark mode manual end-to-end
- **Files (baru):** `core/theme/theme_mode_store.dart`, `viewmodels/settings_viewmodel.dart`, `screens/features/settings/settings_screen.dart`
- **Files (ubah):** `main.dart`, `core/constants/app_constants.dart`
- **AC:**
  - Toggle light/dark di halaman Pengaturan mengganti tema aplikasi langsung.
  - Pilihan tema tersimpan permanen (di-baca ulang saat app start).
  - `SettingsViewModel` menyediakan `themeMode` + `setThemeMode`.
- **Verifikasi:** unit test `SettingsViewModel` (persist & restore); widget test toggle mengubah `MaterialApp.themeMode`; cek manual di Android.
- **Commit:** `9f231a1`

### [x] T4 — Bottom Navigation (Antrian / Riwayat / Pengaturan)
- **Files (baru):** `screens/main/main_navigation_screen.dart`
- **Files (ubah):** `main.dart`, `screens/main/home_screen.dart` (hapus aksi history dari AppBar), `test/widget_test.dart`
- **AC:** App start langsung ke tab Antrian; tab Riwayat & Pengaturan bisa dibuka; `home_screen` tidak lagi menavigasi History via AppBar.
- **Verifikasi:** widget test navigasi antar tab; `flutter analyze` + `flutter test` hijau.
- **Commit:** `62f507b`

### [x] T5 — Data agregasi 7 hari
- **Files:** `services/queue_service.dart`, `viewmodels/stats_viewmodel.dart`, `models/` (tambah `DailyCount`)
- **AC:** `fetchDailyCounts(from,to)` mengembalikan jumlah pasien per tanggal (desc); `StatsViewModel` menyimpan `dailyCounts`, `isLoading`, `error`; ada unit test (termasuk hari kosong).
- **Verifikasi:** unit test StatsViewModel + fake service; `flutter test` hijau.
- **Commit:** `3751671`

**✔ CHECKPOINT A** — review manusia + manual QA (toggle tema, 3 tab).

---

## Fase B — Home: Statistik + Pencarian & Filter

### [x] T6 — UI statistik Home
- **Files (baru):** `widgets/common/stat_card.dart`, `widgets/common/weekly_bar_chart.dart`
- **Files (ubah):** `screens/main/home_screen.dart`, `test/home_screen_test.dart`
- **AC:**
  - Header ringkasan hari ini: total, menunggu, dilayani, batal (dari `DailyQueue` yang dimuat).
  - Grafik batang 7 hari dari `StatsViewModel`.
  - Grafik & ringkasan menampilkan state loading/error/kosong.
- **Verifikasi:** widget test: ringkasan angka benar, grafik menampilkan 7 batang; manual QA.
- **Commit:** `90b0a3f`

**✔ CHECKPOINT B** — review manusia + manual QA.

### [x] T7 — Pencarian & filter
- **Files:** `viewmodels/queue_viewmodel.dart`, `screens/main/home_screen.dart`, `widgets/common/filter_chips.dart` (baru), `test/queue_viewmodel_test.dart`, `test/home_screen_test.dart`
- **AC:**
  - `QueueViewModel` punya `searchQuery`, `statusFilter`, `filteredPatients` (filter nama/no HP/nomor antrian + status).
  - Input pencarian + chip filter status di Home; hasil list ter-filter.
- **Verifikasi:** unit test filter (kombinasi cari+status, tanpa match); widget test interaksi.
- **Commit:** `e30fc5a`

**✔ CHECKPOINT B** — review manusia + manual QA.

---

## Fase C — Kelola Pasien (Edit & Hapus)

### [x] T8 — Layer data edit/hapus
- **Files:** `services/patient_service.dart`, `viewmodels/patient_viewmodel.dart`, `test/patient_viewmodel_test.dart`
- **AC:** `updatePatient(id, data)` (nama/umur/keluhan/no HP) dan `deletePatient(id)` (hapus permanen) via Supabase; viewmodel delegasi + rethrow error.
- **Verifikasi:** unit test success + failure (fake service).
- **Commit:** `585da11`

### [x] T9 — Edit pasien end-to-end
- **Files:** `screens/features/add_patient/add_patient_screen.dart` (reuse sebagai form edit), `screens/features/patient_detail/patient_detail_screen.dart`, `viewmodels/queue_viewmodel.dart` (tambah `updatePatientInQueue`)
- **AC:**
  - Tombol Edit di detail → form praisi → simpan via `patientViewModel.editPatient`.
  - Data ter-update di queue lokal; tombol simpan menampilkan loading & error.
- **Verifikasi:** widget test alur edit (prefill, simpan, sync queue, error snackbar); `flutter test` hijau.
- **Commit:** `e14ffff`

### [x] T10 — Hapus pasien end-to-end
- **Files:** `screens/features/patient_detail/patient_detail_screen.dart`, `viewmodels/queue_viewmodel.dart` (tambah `removePatientFromQueue`), `test/patient_detail_screen_test.dart`
- **AC:** Aksi Hapus → dialog konfirmasi → `deletePatient` → pasien hilang dari queue (dan riwayat).
- **Verifikasi:** widget test konfirmasi (setuju & batal); pastikan pasien tidak muncul lagi.
- **Commit:** `56fea28`

**✔ CHECKPOINT C** — review manusia + manual QA.

---

## Fase D — Export CSV

### [x] T11 — ExportService (logic)
- **Files (baru):** `services/export_service.dart`, `test/export_service_test.dart`
- **AC:**
  - Bangun CSV (header + baris pasien; escaping koma/kutip/baris baru) dari daftar `DailyQueue`.
  - Tulis ke file temp (`path_provider`) dengan nama `antrian_YYYYMMDD.csv`.
- **Verifikasi:** unit test isi CSV (escaping benar, kolom benar); file benar-benar terbentuk.
- **Commit:** `3b716b1`

### [x] T12 — Export CSV end-to-end di Riwayat
- **Files (baru):** `screens/features/queue_history/export_dialog.dart`
- **Files (ubah):** `screens/features/queue_history/queue_history_screen.dart`, `test/queue_history_screen_test.dart`
- **AC:** Tombol "Export CSV" → dialog pilih rentang tanggal → file di-share via share sheet Android; empty state jika rentang kosong.
- **Verifikasi:** widget test dialog & aksi share (fake); manual QA di Android (file terbuka di aplikasi lain).
- **Commit:** `4d14f6b`

**✔ CHECKPOINT D** — review manusia + manual QA.

---

## Fase E — Realtime

### [x] T13 — Antrian realtime
- **Files (baru):** `services/realtime_service.dart`
- **Files (ubah):** `viewmodels/queue_viewmodel.dart`, `migration.sql`, `README.md`, `test/queue_viewmodel_test.dart`
- **AC:**
  - `RealtimeService` subscribe `postgres_changes` (insert/update/delete) pada tabel `patients`.
  - `QueueViewModel` memanggil silent refresh saat ada perubahan.
  - `migration.sql`: `ALTER PUBLICATION supabase_realtime ADD TABLE patients;` + catatan toggle Realtime di dashboard Supabase di README.
- **Verifikasi:** unit test bahwa perubahan memicu refresh (fake stream); manual QA 2 perangkat.
- **Commit:** `58ceab3`

**✔ CHECKPOINT E** — review manusia + manual QA 2 perangkat.

---

## Fase F — Polish & Verifikasi Akhir

### [x] T14 — QA states & dark mode
- **Files:** semua layar (empty/loading/error), `core/theme/`
- **AC:** Semua state (kosong/loading/error) tampil konsisten di light & dark; touch target ≥ 48dp; teks kontras baik.
- **Verifikasi:** manual QA tiap layar light+dark; `flutter analyze` bersih.
- **Commit:** `c47366c`

### [x] T15 — Gate akhir & build
- **AC:** `flutter analyze` 0 issue; `flutter test` semua hijau; `flutter build apk --release --dart-define=...` sukses.
- **Verifikasi:** jalankan ketiga perintah; simpan hasil.
- **Hasil:** `flutter analyze` → 0 issues ✅; `flutter test` → 132 passed ✅; `flutter build apk --debug` → sukses ✅. Release build **ditunda** karena butuh `SUPABASE_URL`/`SUPABASE_ANON_KEY` (tidak dikomit; isi saat ship via `--dart-define`).
- **Commit:** `3c56127` (checklist)

**✔ CHECKPOINT F (FINAL)** — review manusia sebelum ship.

---

## Aturan Pengerjaan

- Selesaikan **satu tugas per sesi**; mulai tugas berikut hanya setelah AC & verifikasi lolos.
- Tambah/ubah test **bersamaan** dengan kode (tidak terpisah).
- Jangan ubah scope di luar SPEC; ide baru masuk ke SPEC dulu.
