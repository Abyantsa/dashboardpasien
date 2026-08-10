# Plan — Upgrade Design & Fitur Dashboard Pasien

> Source: `SPEC.md` | Mode: **planning (read-only)** — tidak ada perubahan kode
> Target: Android (staf resepsionis klinik), Flutter + Supabase, feature-first MVVM

---

## 1. Ringkasan Scope

Berdasarkan SPEC, ada 8 fitur: identitas visual teal/biru + layout modern, dark mode
manual, statistik di Home, pencarian & filter, edit & hapus pasien, export CSV rentang
tanggal, antrian realtime, dan halaman Pengaturan.

---

## 2. Dependency Graph

```
pubspec.yaml (deps baru: shared_preferences, share_plus, path_provider, csv)
   │
   ├── core/theme/theme_mode_store.dart ──▶ settings_viewmodel.dart
   │                                              │
   ├── core/theme/app_colors.dart (palet baru)    ▼
   │        │                               screens/features/settings/
   ├── core/theme/app_theme.dart (darkTheme) ──▶ main.dart (themeMode)
   │
   ├── migration.sql (realtime publication)
   │
   ├── services/queue_service.dart (fetchDailyCounts)
   │        │                 └──▶ stats_viewmodel.dart ──▶ widgets/bar_chart.dart
   │        │                              │                     + stat_card.dart
   │        ▼                              ▼
   │   viewmodels/queue_viewmodel.dart (search/filter + realtime hook) ◀── services/realtime_service.dart
   │        │
   │        ▼
   │   screens/main/home_screen.dart (stats header + search + filter chips)
   │
   ├── services/patient_service.dart (updatePatient, deletePatient)
   │        │
   │        ▼
   │   viewmodels/patient_viewmodel.dart ──▶ screens/features/patient_detail (edit/hapus)
   │                                    └──▶ screens/features/edit_patient (baru)
   │
   ├── services/export_service.dart (CSV builder) ──▶ screens/features/queue_history (export dialog)
   │
   └── screens/main/main_navigation_screen.dart (Bottom Nav: Antrian/Riwayat/Pengaturan)
              │
              └──▶ main.dart (home: MainNavigationScreen)
```

**Arah implementasi:** bottom-up — fondasi (deps + tema) → navigasi → fitur per layar →
export → realtime → polish. Setiap fitur dipotong **vertikal** (service → viewmodel →
UI → test) dalam satu tugas.

---

## 3. Pemotongan Vertikal & Urutan Tugas

### Fase A — Fondasi Design & Navigasi

| ID | Tugas | Hasil vertikal |
|----|-------|----------------|
| T1 | Tambah dependensi baru di `pubspec.yaml` | `pub get` sukses, `analyze` bersih |
| T2 | Design tokens: palet teal/biru + varian dark, `darkTheme` | Tema punya light+dark; semua tes lama tetap hijau |
| T3 | `ThemeModeStore` + `SettingsViewModel` + halaman Pengaturan + wire `themeMode` | **Toggle tema manual end-to-end** (ditekan → aplikasi ganti tema, tersimpan) |
| T4 | `MainNavigationScreen` (Bottom Nav) + pindah Antrian/Riwayat/Pengaturan + update `main.dart` & `widget_test` | **Navigasi 3 tab end-to-end** |

**Checkpoint A** — review + `flutter analyze` + `flutter test` hijau; toggle tema & tab jalan manual.

### Fase B — Home: Statistik + Pencarian & Filter

| ID | Tugas | Hasil vertikal |
|----|-------|----------------|
| T5 | `QueueService.fetchDailyCounts(from,to)` + `StatsViewModel` + unit test | **Data agregasi 7 hari siap** |
| T6 | UI statistik Home: ringkasan status hari ini (dari queue yang dimuat) + `WeeklyBarChart` + `StatCard` + wire `StatsViewModel` + widget test | **Statistik tampil end-to-end** |
| T7 | Pencarian & filter: state filter di `QueueViewModel` + input cari + filter chips status + unit/widget test | **Filter+cari antrian end-to-end** |

**Checkpoint B** — review; grafik & filter berfungsi; tes hijau.

### Fase C — Kelola Pasien (Edit & Hapus)

| ID | Tugas | Hasil vertikal |
|----|-------|----------------|
| T8 | `PatientService.updatePatient(id,data)` + `deletePatient(id)` + `PatientViewModel.editPatient/deletePatient` + unit test | **Operasi edit/hapus siap di layer data** |
| T9 | `EditPatientScreen` (form nama/umur/keluhan/no HP) + tombol Edit di detail + update queue lokal + widget test | **Edit pasien end-to-end** |
| T10 | Aksi Hapus di detail (dialog konfirmasi) → `deletePatient` → update queue + widget test | **Hapus pasien end-to-end** |

**Checkpoint C** — review; edit & hapus berfungsi; tes hijau.

### Fase D — Export CSV

| ID | Tugas | Hasil vertikal |
|----|-------|----------------|
| T11 | `ExportService`: bangun CSV (escaping aman) + tulis file temp + unit test | **File CSV benar end-to-end di layer logic** |
| T12 | Dialog pilih rentang tanggal di Riwayat + share sheet Android + wire + widget test | **Export CSV end-to-end** |

**Checkpoint D** — review; export menghasilkan file CSV yang benar & bisa dishare.

### Fase E — Realtime

| ID | Tugas | Hasil vertikal |
|----|-------|----------------|
| T13 | `RealtimeService` (postgres_changes pada `patients`) + hook ke `QueueViewModel` (silent refresh) + update `migration.sql` + README | **Antrian tersinkron realtime end-to-end** (2 perangkat) |

**Checkpoint E** — review; perubahan di satu perangkat muncul di perangkat lain.

### Fase F — Polish & Verifikasi Akhir

| ID | Tugas | Hasil vertikal |
|----|-------|----------------|
| T14 | QA empty/loading/error states semua layar + dark mode QA | **Semua state & tema konsisten** |
| T15 | Gate akhir: `flutter analyze` 0 issue, `flutter test` hijau, `flutter build apk` sukses | **Release siap** |

**Checkpoint F (final)** — human review sebelum ship.

---

## 4. Risiko & Unknowns

| Risiko | Mitigasi |
|--------|----------|
| Realtime Android butuh toggle "Realtime" di dashboard Supabase + `ALTER PUBLICATION` | Tercantum jelas di `migration.sql` + README; verifikasi manual 2 perangkat |
| `share_plus` di Android butuh konfigurasi FileProvider | `share_plus` menangani internal; fallback: buka dengan `intent` |
| Kontras warna dark mode di semua layar | QA per layar di T14 |
| `pubspec.yaml` sudah ada dependensi transitive (supabase) — pastikan tidak bentrok versi | T1 verifikasi `flutter pub get` |
| `widget_test` & helper test bergantung pada signature `DashboardPasienApp` | T4 update test bersamaan |

---

## 5. Catatan Arsitektur Penting

- **Statistik ringkasan hari ini** dihitung client-side dari `DailyQueue` yang sudah dimuat (tanpa fetch ganda); **grafik 7 hari** via `fetchDailyCounts`.
- **Filter & pencarian** client-side (data per hari kecil) — `QueueViewModel` menyimpan `searchQuery` + `statusFilter` + getter `filteredPatients`.
- **Realtime** memicu *silent refresh* (jangan loader) supaya tidak mengganggu staf yang sedang input.
- **Export** memakai package `csv` (escaping otomatis) + `path_provider` untuk temp file + `share_plus` untuk share sheet.
- Semua layanan tetap *injectable* (interface) agar mudah di-fake di test.
