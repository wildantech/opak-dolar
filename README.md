# Opak Dolar Mobile App (Dark Emerald + Ekspor + Notifikasi Aktivitas)

## 1. Apakah Harus Pakai Firebase?
Tidak wajib untuk mulai jalan. Aplikasi ini sudah menyertakan **Notifikasi Lokal & Pemantauan Aktivitas Otomatis** (`flutter_local_notifications` + pengecekan berkala dari Google Apps Script) sehingga:
- **Bos** mendapat notifikasi saat ada pengambilan bahan (`createBatch` / `addMaterial`) maupun saat batch selesai (`completeBatch`).
- **Karyawan lain** juga mendapat notifikasi saat rekan kerja mengambil bahan atau menyelesaikan batch, agar saling tahu status stok/proses tanpa notifikasi duplikat untuk pelaku aksi itu sendiri.

## 2. File yang Tidak Boleh Di-upload ke GitHub (Jika Pakai Firebase / Keystore)
Jika suatu saat kamu menambahkan Firebase atau signing key Android, **jangan upload** file sensitif berikut ke repository GitHub publik/umum:
- `android/app/google-services.json`
- `android/key.properties`
- `android/app/*.keystore` atau `*.jks`

File-file tersebut sudah dimasukkan ke `.gitignore`. Jika ingin menyuntikkan `google-services.json` saat build di GitHub Actions, simpan isi filenya dalam bentuk Base64 di **GitHub Repository Secrets** (`GOOGLE_SERVICES_JSON_B64`), karena workflow `build_apk.yml` sudah mendukungnya secara opsional.
