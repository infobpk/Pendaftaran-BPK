-- =====================================================================
-- PENDAFTARAN & PRESENSI (proyek Supabase tersendiri)
--   Form pendaftaran (umum, tanpa login) : <alamat situs>/
--   Presensi (panitia, wajib login)      : <alamat situs>/presensi/
-- Jalankan SEKALI di Supabase proyek baru: SQL Editor > New query > tempel > Run. Aman dijalankan ulang.
--
-- Panitia = akun di Authentication > Users yang juga tercatat di tabel "panitia"
-- (lihat tambah-panitia.sql). Kolom admin = boleh mengatur acara.
-- =====================================================================

create table if not exists public.panitia (
  user_id uuid primary key references auth.users(id) on delete cascade,
  email   text,
  nama    text,
  admin   boolean not null default false,
  dibuat  timestamptz not null default now()
);
alter table public.panitia enable row level security;
revoke all on public.panitia from anon, authenticated;

create table if not exists public.pengaturan (kunci text primary key, nilai text not null, keterangan text);
alter table public.pengaturan enable row level security;
revoke all on public.pengaturan from anon, authenticated;
insert into public.pengaturan (kunci, nilai, keterangan) values
  ('acara_nama', 'Pertemuan Koordinator & BPK Harian/Inti', 'Nama acara yang sedang dibuka'),
  ('acara_tanggal', '', 'Tanggal/waktu acara (teks bebas, mis. Sabtu, 9 Januari 2027)'),
  ('pendaftaran_buka', 'ya', 'ya = form pendaftaran menerima isian; tidak = ditutup')
on conflict (kunci) do nothing;

create table if not exists public.pendaftaran (
  id          bigint generated always as identity primary key,
  acara       text not null,
  nama        text not null,
  unit        text not null,              -- Nama PD/Komkat/Perduki
  tugas       text not null,              -- Koordinator / BPK Harian/Inti
  sumber      text not null default 'daftar',   -- daftar / go show
  hadir       boolean not null default false,
  hadir_pada  timestamptz,
  dicatat     text,                       -- email/ID yang mencentang atau mencatat go show
  dibuat      timestamptz not null default now()
);
create unique index if not exists pendaftaran_unik on public.pendaftaran (acara, lower(nama), lower(unit));
alter table public.pendaftaran enable row level security;
revoke all on public.pendaftaran from anon, authenticated;   -- hanya lewat fungsi di bawah

-- ---------- pembantu ----------
create or replace function public.boleh_presensi()
returns boolean language sql stable security definer set search_path = '' as $$
  select exists (select 1 from public.panitia p where p.user_id = auth.uid())
$$;

create or replace function public.acara_aktif()
returns text language sql stable security definer set search_path = '' as $$
  select coalesce((select nilai from public.pengaturan where kunci = 'acara_nama'), 'Acara')
$$;

-- ---------- untuk form pendaftaran (tanpa login) ----------
create or replace function public.info_acara()
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'nama',    public.acara_aktif(),
    'tanggal', coalesce((select nilai from public.pengaturan where kunci = 'acara_tanggal'), ''),
    'buka',    coalesce((select nilai from public.pengaturan where kunci = 'pendaftaran_buka'), 'ya') = 'ya')
$$;

create or replace function public.daftar_hadir(p_nama text, p_unit text, p_tugas text)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare n text := btrim(regexp_replace(coalesce(p_nama, ''), '\s+', ' ', 'g'));
        u text := btrim(regexp_replace(coalesce(p_unit, ''), '\s+', ' ', 'g'));
        a text := public.acara_aktif();
begin
  if coalesce((select nilai from public.pengaturan where kunci = 'pendaftaran_buka'), 'ya') <> 'ya' then
    return jsonb_build_object('ok', false, 'alasan', 'tutup');
  end if;
  if length(n) < 2 or length(n) > 100 or length(u) < 2 or length(u) > 120
     or p_tugas not in ('Koordinator', 'BPK Harian/Inti') then
    return jsonb_build_object('ok', false, 'alasan', 'isian');
  end if;
  insert into public.pendaftaran (acara, nama, unit, tugas) values (a, n, u, p_tugas)
  on conflict (acara, lower(nama), lower(unit)) do nothing;
  if not found then return jsonb_build_object('ok', false, 'alasan', 'sudah'); end if;
  return jsonb_build_object('ok', true, 'acara', a);
end $$;

-- ---------- untuk halaman Presensi (login, admin/presensi) ----------
drop function if exists public.presensi_data();
create or replace function public.presensi_data(p_acara text default null)
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare a text := coalesce(nullif(btrim(p_acara), ''), public.acara_aktif());
begin
  if not public.boleh_presensi() then raise exception 'tidak punya akses presensi'; end if;
  return jsonb_build_object(
    'acara', public.info_acara(),
    'dilihat', a,
    'aktif', a = public.acara_aktif(),
    'admin', coalesce((select p.admin from public.panitia p where p.user_id = auth.uid()), false),
    'daftar_acara', coalesce((select jsonb_agg(x.acara order by x.terakhir desc) from
                      (select acara, max(dibuat) terakhir from public.pendaftaran group by acara
                       union all select public.acara_aktif(), now()
                       where not exists (select 1 from public.pendaftaran where acara = public.acara_aktif())) x), '[]'::jsonb),
    'baris', coalesce((select jsonb_agg(to_jsonb(p) order by lower(p.unit), lower(p.nama))
                       from public.pendaftaran p where p.acara = a), '[]'::jsonb));
end $$;

create or replace function public.presensi_centang(p_id bigint, p_hadir boolean)
returns void language plpgsql volatile security definer set search_path = '' as $$
begin
  if not public.boleh_presensi() then raise exception 'tidak punya akses presensi'; end if;
  update public.pendaftaran
     set hadir = p_hadir,
         hadir_pada = case when p_hadir then now() else null end,
         dicatat = (select email from auth.users where id = auth.uid())
   where id = p_id;
end $$;

drop function if exists public.presensi_go_show(text, text, text);
create or replace function public.presensi_go_show(p_nama text, p_unit text, p_tugas text, p_acara text default null)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare n text := btrim(regexp_replace(coalesce(p_nama, ''), '\s+', ' ', 'g'));
        u text := btrim(regexp_replace(coalesce(p_unit, ''), '\s+', ' ', 'g'));
        a text := coalesce(nullif(btrim(p_acara), ''), public.acara_aktif());
        e text := (select email from auth.users where id = auth.uid());
begin
  if not public.boleh_presensi() then raise exception 'tidak punya akses presensi'; end if;
  if length(n) < 2 or length(u) < 2 or p_tugas not in ('Koordinator', 'BPK Harian/Inti') then
    return jsonb_build_object('ok', false, 'alasan', 'isian');
  end if;
  insert into public.pendaftaran (acara, nama, unit, tugas, sumber, hadir, hadir_pada, dicatat)
  values (a, n, u, p_tugas, 'go show', true, now(), e)
  on conflict (acara, lower(nama), lower(unit))
  do update set hadir = true, hadir_pada = coalesce(public.pendaftaran.hadir_pada, now()), dicatat = e;
  return jsonb_build_object('ok', true);
end $$;

create or replace function public.presensi_hapus(p_id bigint)
returns void language plpgsql volatile security definer set search_path = '' as $$
begin
  if not public.boleh_presensi() then raise exception 'tidak punya akses presensi'; end if;
  delete from public.pendaftaran where id = p_id;
end $$;

create or replace function public.atur_acara(p_nama text, p_tanggal text, p_buka boolean)
returns void language plpgsql volatile security definer set search_path = '' as $$
begin
  if not coalesce((select p.admin from public.panitia p where p.user_id = auth.uid()), false) then
    raise exception 'khusus admin';
  end if;
  if length(btrim(coalesce(p_nama, ''))) < 3 then raise exception 'nama acara terlalu pendek'; end if;
  insert into public.pengaturan (kunci, nilai) values
    ('acara_nama', btrim(p_nama)), ('acara_tanggal', btrim(coalesce(p_tanggal, ''))),
    ('pendaftaran_buka', case when p_buka then 'ya' else 'tidak' end)
  on conflict (kunci) do update set nilai = excluded.nilai;
end $$;

revoke all on function public.boleh_presensi(), public.acara_aktif(), public.info_acara(),
  public.daftar_hadir(text, text, text), public.presensi_data(text), public.presensi_centang(bigint, boolean),
  public.presensi_go_show(text, text, text, text), public.presensi_hapus(bigint), public.atur_acara(text, text, boolean)
  from public;
grant execute on function public.info_acara(), public.daftar_hadir(text, text, text) to anon, authenticated;
grant execute on function public.boleh_presensi(), public.presensi_data(text), public.presensi_centang(bigint, boolean),
  public.presensi_go_show(text, text, text, text), public.presensi_hapus(bigint), public.atur_acara(text, text, boolean)
  to authenticated;

-- ---------- sub judul acara + keterangan beberapa baris ----------
insert into public.pengaturan (kunci, nilai, keterangan)
values ('acara_subjudul', '', 'Sub judul acara di form pendaftaran (boleh kosong)')
on conflict (kunci) do nothing;

create or replace function public.info_acara()
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object(
    'nama',     public.acara_aktif(),
    'subjudul', coalesce((select nilai from public.pengaturan where kunci = 'acara_subjudul'), ''),
    'tanggal',  coalesce((select nilai from public.pengaturan where kunci = 'acara_tanggal'), ''),
    'buka',     coalesce((select nilai from public.pengaturan where kunci = 'pendaftaran_buka'), 'ya') = 'ya')
$$;

drop function if exists public.atur_acara(text, text, boolean);
create or replace function public.atur_acara(p_nama text, p_tanggal text, p_buka boolean, p_subjudul text default null)
returns void language plpgsql volatile security definer set search_path = '' as $$
begin
  if not coalesce((select p.admin from public.panitia p where p.user_id = auth.uid()), false) then
    raise exception 'khusus admin';
  end if;
  if length(btrim(coalesce(p_nama, ''))) < 3 then raise exception 'nama acara terlalu pendek'; end if;
  insert into public.pengaturan (kunci, nilai) values
    ('acara_nama', btrim(p_nama)), ('acara_tanggal', btrim(coalesce(p_tanggal, ''))),
    ('pendaftaran_buka', case when p_buka then 'ya' else 'tidak' end)
  on conflict (kunci) do update set nilai = excluded.nilai;
  if p_subjudul is not null then
    insert into public.pengaturan (kunci, nilai) values ('acara_subjudul', btrim(p_subjudul))
    on conflict (kunci) do update set nilai = excluded.nilai;
  end if;
end $$;
revoke all on function public.atur_acara(text, text, boolean, text) from public;
grant execute on function public.atur_acara(text, text, boolean, text) to authenticated;
grant execute on function public.info_acara() to anon, authenticated;


-- ---------- pertanyaan Dekenat/Komunitas/Kategorial/Perduki ----------
alter table public.pendaftaran add column if not exists kelompok text;

drop function if exists public.daftar_hadir(text, text, text);
create or replace function public.daftar_hadir(p_nama text, p_unit text, p_tugas text, p_kelompok text default null)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare n text := btrim(regexp_replace(coalesce(p_nama, ''), '\s+', ' ', 'g'));
        u text := btrim(regexp_replace(coalesce(p_unit, ''), '\s+', ' ', 'g'));
        k text := nullif(btrim(coalesce(p_kelompok, '')), '');
        a text := public.acara_aktif();
begin
  if coalesce((select nilai from public.pengaturan where kunci = 'pendaftaran_buka'), 'ya') <> 'ya' then
    return jsonb_build_object('ok', false, 'alasan', 'tutup');
  end if;
  if length(n) < 2 or length(n) > 100 or length(u) < 2 or length(u) > 120 or length(coalesce(k, '')) > 60
     or p_tugas not in ('Koordinator', 'BPK Harian/Inti') then
    return jsonb_build_object('ok', false, 'alasan', 'isian');
  end if;
  insert into public.pendaftaran (acara, nama, unit, tugas, kelompok) values (a, n, u, p_tugas, k)
  on conflict (acara, lower(nama), lower(unit)) do nothing;
  if not found then return jsonb_build_object('ok', false, 'alasan', 'sudah'); end if;
  return jsonb_build_object('ok', true, 'acara', a);
end $$;

drop function if exists public.presensi_go_show(text, text, text, text);
create or replace function public.presensi_go_show(p_nama text, p_unit text, p_tugas text, p_acara text default null, p_kelompok text default null)
returns jsonb language plpgsql volatile security definer set search_path = '' as $$
declare n text := btrim(regexp_replace(coalesce(p_nama, ''), '\s+', ' ', 'g'));
        u text := btrim(regexp_replace(coalesce(p_unit, ''), '\s+', ' ', 'g'));
        k text := nullif(btrim(coalesce(p_kelompok, '')), '');
        a text := coalesce(nullif(btrim(p_acara), ''), public.acara_aktif());
        e text := (select email from auth.users where id = auth.uid());
begin
  if not public.boleh_presensi() then raise exception 'tidak punya akses presensi'; end if;
  if length(n) < 2 or length(u) < 2 or p_tugas not in ('Koordinator', 'BPK Harian/Inti') then
    return jsonb_build_object('ok', false, 'alasan', 'isian');
  end if;
  insert into public.pendaftaran (acara, nama, unit, tugas, kelompok, sumber, hadir, hadir_pada, dicatat)
  values (a, n, u, p_tugas, k, 'go show', true, now(), e)
  on conflict (acara, lower(nama), lower(unit))
  do update set hadir = true, hadir_pada = coalesce(public.pendaftaran.hadir_pada, now()), dicatat = e,
                kelompok = coalesce(public.pendaftaran.kelompok, excluded.kelompok);
  return jsonb_build_object('ok', true);
end $$;

revoke all on function public.daftar_hadir(text, text, text, text), public.presensi_go_show(text, text, text, text, text) from public;
grant execute on function public.daftar_hadir(text, text, text, text) to anon, authenticated;
grant execute on function public.presensi_go_show(text, text, text, text, text) to authenticated;

-- Menghapus baris pendaftar: khusus admin
create or replace function public.presensi_hapus(p_id bigint)
returns void language plpgsql volatile security definer set search_path = '' as $$
begin
  if not coalesce((select p.admin from public.panitia p where p.user_id = auth.uid()), false) then
    raise exception 'khusus admin';
  end if;
  delete from public.pendaftaran where id = p_id;
end $$;

-- ---------------------------------------------------------------------------
-- Tombol buka/tutup pendaftaran di halaman Presensi (17 Des 2026). Sudah dijalankan.
create or replace function public.atur_pendaftaran_buka(p_buka boolean)
returns boolean language plpgsql volatile security definer set search_path = '' as $$
begin
  if not coalesce((select p.admin from public.panitia p where p.user_id = auth.uid()), false) then
    raise exception 'khusus admin' using errcode = '42501';
  end if;
  insert into public.pengaturan (kunci, nilai) values ('pendaftaran_buka', case when p_buka then 'ya' else 'tidak' end)
  on conflict (kunci) do update set nilai = excluded.nilai;
  return p_buka;
end $$;
revoke all on function public.atur_pendaftaran_buka(boolean) from public, anon;
grant execute on function public.atur_pendaftaran_buka(boolean) to authenticated;

-- ---------------------------------------------------------------------------
-- Link berbeda per acara (17 Des 2026). Sudah dijalankan, tidak perlu diulang.
-- Link form: https://infobpk.github.io/Pendaftaran-BPK/?acara=<kode>
-- <kode> dibuat otomatis dari nama acara saat admin menyimpan Pengaturan acara.
-- Link lama tanpa kode hanya berlaku untuk acara di pengaturan 'acara_tanpa_kode'
-- (Pertemuan Awal Tahun BPK PKK KAJ 2027). Fungsi: slug_acara, kode_cocok, info_form,
-- daftar_acara, daftar_hadir_inti; daftar_hadir/atur_acara/presensi_data diperbarui.
-- Definisi lengkap: lihat riwayat migrasi Supabase "link_per_acara".
