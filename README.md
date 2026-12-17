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

## Link berbeda untuk setiap acara
Link form selalu berisi **kode acara**, misalnya
`https://infobpk.github.io/Pendaftaran-BPK/?acara=pertemuan-awal-tahun-bpk-pkk-kaj-2027`.
- Kode dibuat otomatis dari nama acara saat admin menyimpan **Pengaturan acara** di halaman Presensi.
- Link yang benar selalu ada di halaman Presensi (tombol **Salin link**). Bagikan link itu.
- Link acara yang sudah lewat menampilkan "Link ini untuk acara yang sudah lewat" dan tidak menerima pendaftaran.
- Link lama tanpa kode (`…/Pendaftaran-BPK/`) hanya berlaku untuk **Pertemuan Awal Tahun BPK PKK KAJ 2027**.

## Buka / tutup pendaftaran
Buka halaman **Presensi** (`presensi/`), masuk sebagai **admin panitia**, lalu klik tombol
**Tutup pendaftaran** / **Buka pendaftaran** di sebelah status (di bawah link form). Berlaku langsung.

## Banyak acara bergantian
Hanya satu acara yang dibuka dalam satu waktu. Untuk memulai acara baru, buka halaman Presensi, bagian
**Pengaturan acara (admin)**, ganti nama acara, lalu klik Simpan. Daftar acara sebelumnya tetap tersimpan
dan bisa dilihat lagi lewat pilihan acara di halaman Presensi.

## Keamanan
- Data peserta hanya bisa dibaca panitia yang sudah login. Pengunjung form tidak bisa melihat daftar.
- Jangan menaruh **secret / service_role key** di file mana pun. Yang dipakai hanya kunci publishable.

## Banner form
- File: `banner.jpg` di halaman utama repo. Ganti gambar = unggah file baru dengan nama yang sama.
- **Ukuran standar: 1280 × 720 piksel (16:9)**, format JPG, idealnya di bawah 300 KB.
- Logo dan objek penting diberi jarak sekitar 5% (±60 piksel) dari tepi.
- **Judul dan sub judul acara ditulis di gambar banner.** Di form, keduanya tidak tampil sebagai teks
  (hanya dibaca pembaca layar dan dipakai sebagai judul tab browser).
- Keterangan (tanggal, waktu, tempat) tetap tampil sebagai teks di bawah banner.
- Nama acara tetap diisi di halaman Presensi (Pengaturan acara), karena dipakai untuk memisahkan daftar tiap acara.
