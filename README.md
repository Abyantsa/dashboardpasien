# Dashboard Pasien

Aplikasi Flutter untuk manajemen antrian pasien klinik, mengikuti **Feature-First Architecture** + **MVVM** (seperti struktur [tekberkyunkyun-critain](https://github.com/azharpratama/tekberkyunkyun-critain)) dengan backend **Supabase**.

Fitur:
- **Home** — daftar antrian harian, pindah tanggal, muat ulang.
- **Tambah Pasien** — form manual atau parsing template teks.
- **Detail Pasien** — ubah status (Panggil / Layani / Batal).
- **Riwayat** — rekap antrian 7 hari terakhir.
- **Realtime** — perubahan antrian dari perangkat lain muncul otomatis (tanpa reload manual).

---

## Tech Stack

- **Frontend**: Flutter (Dart)
- **State Management**: Provider (MVVM — `viewmodels/`)
- **Backend**: Supabase (PostgreSQL + PostgREST)

## Struktur Folder

```
lib/
├── core/               # Konfigurasi, konstanta, tema, dan utilitas
│   ├── config/         # Supabase URL & anon key
│   ├── constants/      # String, dimensi, peta field template
│   ├── theme/          # Warna, text styles, tema aplikasi
│   └── utils/          # Helper & ekstensi (date utils)
│
├── models/             # Model data (PODO) yang memetakan tabel database
│   ├── patient.dart
│   └── queue.dart
│
├── screens/            # Halaman UI diorganisir per fitur
│   ├── main/           # Home (halaman utama)
│   └── features/
│       ├── add_patient/       # Form tambah pasien
│       ├── patient_detail/    # Detail & ubah status pasien
│       └── queue_history/     # Riwayat antrian
│
├── services/           # Interaksi backend (Supabase)
│   ├── patient_service.dart
│   ├── queue_service.dart
│   └── template_parser.dart
│
├── viewmodels/         # State management (Provider)
│   ├── patient_viewmodel.dart
│   └── queue_viewmodel.dart
│
├── widgets/            # Komponen UI reusable
│   ├── common/         # Button, chip, message view
│   └── patients/       # Kartu pasien
│
└── main.dart           # Entry point aplikasi
```

## Prasyarat

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.0.0 atau lebih tinggi)
- Sebuah project [Supabase](https://supabase.com)

## Setup Database (Supabase)

1. Buat project baru di [Supabase Dashboard](https://supabase.com/dashboard).
2. Buka tab **SQL Editor**.
3. Salin isi `migration.sql` dari repositori ini dan klik **Run**.
4. Catat nilai **Project URL** dan **anon public key** (di Settings → API).

### Realtime

Aplikasi menyinkronkan antrian antar perangkat via Supabase Realtime (`postgres_changes` pada tabel `patients`). Jika Anda **sudah** menjalankan `migration.sql` versi lama (sebelum fitur ini), aktifkan secara manual:

1. Buka **Supabase Dashboard** → **Database** → **Replication**.
2. Di bagian **Postgres Changes**, klik tombol **Add new publication** (jika belum ada) atau pilih publication yang ada.
3. Centang tabel `patients`, lalu **Enable** (untuk `insert`, `update`, `delete`).
4. Alternatifnya, jalankan sekali di SQL Editor:
   ```sql
   ALTER PUBLICATION supabase_realtime ADD TABLE patients;
   ```

Tanpa langkah ini, aplikasi tetap berjalan normal — hanya saja perubahan antar perangkat tidak tersinkron otomatis.

## Menjalankan Aplikasi

```bash
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=your_supabase_url \
  --dart-define=SUPABASE_ANON_KEY=your_supabase_anon_key
```

Tanpa kedua `--dart-define` di atas, aplikasi menolak untuk berjalan (via `assert`) agar kredensial tidak dikomit ke repositori.
