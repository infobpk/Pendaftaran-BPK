-- =====================================================================
-- TAMBAH PANITIA
-- 1) Buat akunnya dulu: Authentication > Users > Add user > Create new user
--    (isi email & password, centang "Auto Confirm User").
-- 2) Ganti email di bawah, ubah admin (true = boleh mengatur acara), lalu Run.
--    Aman dijalankan ulang (memperbarui nama/admin bila sudah terdaftar).
-- =====================================================================
insert into public.panitia (user_id, email, nama, admin)
select u.id, u.email, 'Nama Panitia', true          -- <-- ganti nama & admin
from auth.users u
where lower(u.email) = lower('email.panitia@gmail.com')   -- <-- ganti email
on conflict (user_id) do update set nama = excluded.nama, admin = excluded.admin
returning email, nama, admin;

-- Melihat semua panitia:
-- select email, nama, admin from public.panitia order by email;
-- Mencabut panitia:
-- delete from public.panitia where lower(email) = lower('email.panitia@gmail.com');
