# Pendaftaran & Presensi BPK PKK KAJ

Situs terpisah dari situs Info BPK, dengan proyek Supabase sendiri.

| Halaman | Alamat (contoh repo bernama `Pendaftaran`) | Siapa |
|---|---|---|
| Form pendaftaran | https://infobpk.github.io/Pendaftaran/ | semua orang, tanpa login |
| Presensi | https://infobpk.github.io/Pendaftaran/presensi/ | panitia (login email + kata sandi) |

## File
- `index.html`: form pendaftaran (Nama, Nama PD/Komkat/Perduki, Penugasan)
- `presensi/index.html`: daftar pendaftar dengan kotak centang Hadir, baris go show, cetak, unduh CSV, pengaturan acara (admin)
- `config.js`: alamat dan kunci **publishable** Supabase. Wajib diisi.
- `setup.sql`: menyiapkan tabel dan aturan di Supabase. Jalankan sekali.
- `tambah-panitia.sql`: mendaftarkan akun panitia atau admin.

## Banyak acara bergantian
Hanya satu acara yang dibuka dalam satu waktu. Untuk memulai acara baru, buka halaman Presensi, bagian
**Pengaturan acara (admin)**, ganti nama acara, lalu klik Simpan. Daftar acara sebelumnya tetap tersimpan
dan bisa dilihat lagi lewat pilihan acara di halaman Presensi.

## Keamanan
- Data peserta hanya bisa dibaca panitia yang sudah login. Pengunjung form tidak bisa melihat daftar.
- Jangan menaruh **secret / service_role key** di file mana pun. Yang dipakai hanya kunci publishable.
