# SPEC — Upgrade Design & Fitur Dashboard Pasien

> Status: **Draft — menunggu persetujuan**
> Tech stack: Flutter + Supabase (Provider/MVVM, feature-first structure)
> Platform utama: **Android** (dipakai staf resepsionis klinik)

---

## 1. Objektif

Meningkatkan kualitas aplikasi Dashboard Pasien menjadi aplikasi antrian klinik yang
**modern secara visual** dan **lebih lengkap fungsional** untuk dipakai staf resepsionis
di tablet/HP Android.

**Target user:** Staf klinik (resepsionis) yang mendaftarkan pasien, memanggil pasien,
mengubah status, dan melihat rekap antrian.

**Ukuran sukses:**
- Aplikasi tampil profesional dengan identitas visual teal/biru + dark mode.
- Semua aktivitas harian staf (daftar, panggil, layani, cari, edit, hapus) cepat (<2 langkah).
- Data langsung sinkron antar perangkat staf (realtime).
- Staf bisa meng-exports rekap antrian ke CSV untuk pelaporan.

---

## 2. Fitur & Acceptance Criteria

### F1 — Identitas visual baru (Teal/Biru) + Layout modern
- [ ] `AppColors` dirombak: palet teal (`#0D9488`/`#00695C`) sebagai primary, biru sebagai secondary; termasuk varian dark.
- [ ] `AppTextStyles` dipakai konsisten di semua layar.
- [ ] Komponen konsisten: card membulat (radius 16), spacing 16/24, tombol dengan ikon, touch target ≥ 48dp (Android).
- [ ] Navigasi pindah ke **Bottom Navigation**: `Antrian`, `Riwayat`, `Pengaturan` (bukan push dari AppBar).

### F2 — Dark mode manual
- [ ] Toggle tema **light/dark manual** tersimpan permanen (local storage `shared_preferences`).
- [ ] Tema otomatis diterapkan ke semua layar (Material 3 `darkTheme` + `themeMode`).
- [ ] Halaman **Pengaturan** berisi toggle tema.

### F3 — Statistik di Home
- [ ] Header ringkasan hari ini: total pasien, menunggu, dilayani, batal.
- [ ] Grafik batang **7 hari terakhir** (jumlah pasien per hari) tanpa dependensi chart baru (widget custom).
- [ ] Data statistik dari query Supabase (counts + agregasi per tanggal).

### F4 — Pencarian & filter
- [ ] Kolom pencarian di Home: cari berdasarkan **nama, no HP, nomor antrian**.
- [ ] Filter status: Semua / Menunggu / Dipanggil / Dilayani / Batal (chip).
- [ ] Filter dilakukan client-side pada antrian hari yang sedang aktif.

### F5 — Edit & hapus pasien
- [ ] Halaman detail pasien: tombol **Edit** (nama, umur, keluhan, no HP) via Supabase `.update()`.
- [ ] Tombol **Hapus** dengan dialog konfirmasi → hapus permanen (`DELETE`).
- [ ] Setelah edit/hapus, state lokal + realtime diperbarui.

### F6 — Export CSV (rentang tanggal)
- [ ] Di halaman **Riwayat**: tombol "Export CSV" → dialog pilih rentang tanggal.
- [ ] CSV berisi kolom: nomor antrian, nama, umur, keluhan, no HP, status, tanggal daftar.
- [ ] File dibuat di folder temp, dibagikan via **share sheet Android** (`share_plus`).
- [ ] Escaping nilai CSV yang mengandung koma/kutip/baris baru.

### F7 — Antrian realtime
- [ ] Subscribe Supabase Realtime (`postgres_changes`) pada tabel `patients` (perlu `ALTER PUBLICATION` di migration).
- [ ] Perubahan (insert/update/delete) memicu **silent refresh** antrian hari aktif.
- [ ] `migration.sql` diperbarui: `ALTER PUBLICATION supabase_realtime ADD TABLE patients;` + catatan UI Realtime di README.

### F8 — Halaman Pengaturan
- [ ] Toggle tema (F2).
- [ ] Info aplikasi & versi.
- [ ] Struktur siap untuk pengaturan tambahan (mis. nama klinik) di masa depan.

---

## 3. Tech Stack & Constraints

**Tetap (tidak diubah):**
- Flutter + Provider (MVVM), struktur feature-first (`core/models/screens/services/viewmodels/widgets`).
- Backend Supabase (PostgREST), tanpa auth (policy terbuka), model `Patient`/`DailyQueue`.

**Ditambah (dependensi):**
- `shared_preferences` — persistensi tema (dipindah jadi dependensi langsung).
- `share_plus` — share sheet untuk CSV di Android.
- `path_provider` — lokasi file temp CSV.
- `csv` — pembuatan & escaping CSV yang aman.
- `http` — dipakai transitif Supabase; tetap bukan dependensi langsung kecuali dibutuhkan.

**Tidak pakai:** `fl_chart` (grafik dibuat custom agar ringan), PDF/print, auth, fitur layar antrian pasien.

---

## 4. Commands

```bash
# install dependensi
flutter pub get

# cek kode
flutter analyze

# test
flutter test

# run (perlu creds Supabase)
flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...

# build APK Android
flutter build apk --release --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

Catatan: aktifkan Realtime → jalankan ulang bagian `ALTER PUBLICATION` di `migration.sql` di SQL Editor.

---

## 5. Project Structure

```
lib/
├── core/
│   ├── config/supabase_config.dart
│   ├── constants/app_constants.dart        # + key localStorage tema, label status
│   ├── theme/
│   │   ├── app_colors.dart                 # + palet dark, dirombak teal/biru
│   │   ├── app_text_styles.dart
│   │   ├── app_theme.dart                  # + darkTheme, themeMode helper
│   │   └── theme_mode_store.dart           # baca/simpan toggle tema (baru)
│   └── utils/date_utils.dart
├── models/
│   ├── patient.dart
│   └── queue.dart
├── screens/
│   ├── main/
│   │   ├── main_navigation_screen.dart     # Bottom Navigation (baru)
│   │   └── home_screen.dart                # + statistik, pencarian, filter
│   └── features/
│       ├── add_patient/add_patient_screen.dart
│       ├── patient_detail/patient_detail_screen.dart   # + edit & hapus
│       ├── edit_patient/edit_patient_screen.dart       # (baru)
│       ├── queue_history/queue_history_screen.dart     # + export CSV
│       ├── queue_history/export_dialog.dart            # pilih rentang tanggal (baru)
│       └── settings/settings_screen.dart               # (baru)
├── services/
│   ├── patient_service.dart                # + update patient data, delete
│   ├── queue_service.dart                  # + fetchStats/agregasi
│   ├── export_service.dart                 # CSV builder + writer (baru)
│   ├── realtime_service.dart               # subscribe postgres_changes (baru)
│   └── template_parser.dart
├── viewmodels/
│   ├── patient_viewmodel.dart              # + editPatient, deletePatient
│   ├── queue_viewmodel.dart                # + search/filter state, realtime hook
│   ├── settings_viewmodel.dart             # tema (baru)
│   └── stats_viewmodel.dart                # ringkasan hari ini + 7 hari (baru)
└── widgets/
    ├── common/…                            # + stat_card, bar_chart, filter_chips
    └── patients/patient_card.dart
```

---

## 6. Code Style

- Patuhi `flutter_lints` (analyze bersih), Material 3, komponen reusable di `widgets/`.
- UI text berbahasa Indonesia; kode & identifier bahasa Inggris.
- JSON tetap snake_case untuk PostgREST; model PODO tanpa logika bisnis.
- ViewModel murni (tanpa widget); layar hanya render + delegate ke ViewModel.
- Tanpa komentar berlebihan; ikuti pola layanan *injectable* yang sudah ada agar mudah di-test.

---

## 7. Testing Strategy

- **Unit test:** model & `DailyQueue.fromPatients`; `AppDateUtils`; `TemplateParser`;
  `ExportService` (isi & escaping CSV); agregasi statistik (StatsViewModel); filter/pencarian (QueueViewModel).
- **Widget test:** Home (statistik + pencarian + filter), Edit/Hapus pasien, Riwayat + Export dialog,
  Pengaturan toggle tema, Bottom Navigation.
- **Helper:** perluas `FakeQueueService`/`FakePatientService`; tambah fake untuk export/stats/realtime.
- **Gate:** `flutter analyze` bersih + `flutter test` hijau sebelum commit.

---

## 8. Boundaries (di luar scope)

- ❌ Autentikasi/login — tetap tanpa auth.
- ❌ Layar antrian publik untuk pasien.
- ❌ Export PDF / print / email otomatis.
- ❌ Migrasi data dari backend Apps Script lama.
- ❌ Optimasi performa massal (data per hari kecil).
- ⚠️ Platform Android sebagai target utama; platform lain tetap build, tidak diutamakan pengujian manual.

---

## 9. Rencana Kerja (Fase)

1. **Fase A — Fondasi design:** palet baru, dark mode + `themeMode`, `ThemeModeStore`, navigasi bottom bar, halaman Pengaturan.
2. **Fase B — Home kaya:** statistik header + grafik 7 hari, pencarian & filter.
3. **Fase C — Kelola pasien:** edit & hapus (service + UI + konfirmasi).
4. **Fase D — Export:** `ExportService` (CSV), dialog rentang tanggal, share sheet.
5. **Fase E — Realtime:** `RealtimeService`, hook ke QueueViewModel, update `migration.sql`.
6. **Fase F — Polish & verifikasi:** empty/loading/error states, dark mode QA, `analyze` + `test` hijau.
