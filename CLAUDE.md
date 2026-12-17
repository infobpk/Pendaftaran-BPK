# CLAUDE.md – Pendaftaran & Presensi BPK PKK KAJ

Baca file ini dan `README.md` sebelum mengubah apa pun. Balas pengguna dalam **Bahasa Indonesia**, langkah jelas
dan bertahap (pengguna memakai Mac, GitHub Desktop, dashboard Supabase).

Kondisi per **17 Des 2026**.

## Ringkasan

- Form: `index.html` → https://infobpk.github.io/Pendaftaran-BPK/
- Presensi panitia: `presensi/index.html` → https://infobpk.github.io/Pendaftaran-BPK/presensi/ (login panitia)
- Supabase proyek **Pendaftaran BPK** (ref `jryqiolpuaaujwrgddjk`), **terpisah** dari InfoBPKPKKKAJ.
  `config.js` berisi URL & publishable key proyek ini (`window.BPK_PRESENSI`).
- Satu form dipakai **bergantian** untuk banyak acara; hanya satu acara aktif dalam satu waktu.
  Ganti acara = admin mengganti nama di "Pengaturan acara (admin)" di halaman Presensi. Riwayat acara lama tetap tersimpan
  (tabel `pendaftaran` kolom `acara`) dan bisa dipilih di kotak pilihan acara.

## Aturan

1. Repo publik: jangan taruh data peserta di repo. Jangan pakai/minta secret/service_role key.
2. Jangan minta atau menuliskan kata sandi di chat. Akun dibuat pengguna sendiri di dashboard
   (Authentication → Users → Add user, centang Auto Confirm), lalu didaftarkan ke tabel `panitia`.
3. Uji perubahan dengan Playwright (mock fetch ke `*.supabase.co`), konfirmasi ke pengguna untuk perubahan tampilan, lalu push ke `main`.

## Link berbeda per acara (penting)

- Link form berisi kode: `…/Pendaftaran-BPK/?acara=<kode>`. Kode = `slug_acara(nama acara)`, disimpan di
  `pengaturan.acara_kode`, diperbarui otomatis oleh `atur_acara`. Halaman Presensi menampilkan link berkode (tombol Salin link).
- Link lama **tanpa kode** hanya berlaku untuk acara di `pengaturan.acara_tanpa_kode`
  = "Pertemuan Awal Tahun BPK PKK KAJ 2027" (link itu sudah terlanjur dibagikan). Setelah acara berganti, link tanpa kode ditolak.
- Link yang tidak cocok menampilkan "Link ini untuk acara yang sudah lewat…" dan banner disembunyikan.
- Fungsi: `info_form(p_kode)` (anon), `daftar_acara(p_nama,p_unit,p_tugas,p_kelompok,p_kode)` (anon),
  `kode_cocok`, `daftar_hadir_inti` (tidak bisa dipanggil anon), `daftar_hadir` (lama, hanya untuk link tanpa kode).
  Nama acara harus unik; nama sama = kode sama.

## Buka / tutup pendaftaran

- Tombol **Tutup pendaftaran / Buka pendaftaran** di halaman Presensi (khusus admin panitia), memanggil
  `atur_pendaftaran_buka(p_buka)`. Alternatif: centang di Pengaturan acara, atau `pengaturan.pendaftaran_buka` (`ya`/`tidak`).
- Halaman admin Info-BPK (`member/admin/`) punya kartu status "Formulir Pendaftaran Acara" (baca `info_acara` via anon)
  dengan tombol pintas ke halaman Presensi. Tombolnya tidak bisa langsung mengubah, karena akun panitia terpisah.

## Panitia

- Tabel `public.panitia (user_id, email, nama, admin)`. Login dengan ID: ID `budi` = email `info.bpkpkk.kaj+budi@gmail.com`
  (halaman membuang karakter selain huruf/angka). Email lengkap juga bisa diketik.
- Daftar admin/panitia: baca langsung dari tabel `panitia` (jangan ditulis di repo publik ini).
- Mendaftarkan: lihat `tambah-panitia.sql` (insert dari `auth.users` berdasarkan email).

## Banner

`banner.jpg` 1280×720, judul & sub judul acara ditulis di gambar (teks judul di halaman disembunyikan `.sr`).
