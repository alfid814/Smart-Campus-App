-- Jalankan sekali di SQL Editor proyek Supabase yang dipakai aplikasi.
begin;

create table public.krs (
  mahasiswa_id uuid not null references auth.users(id) on delete cascade,
  kode_mk text not null,
  nama_mk text not null,
  sks integer not null check (sks > 0),
  primary key (mahasiswa_id, kode_mk)
);

alter table public.krs enable row level security;

grant select on public.krs to authenticated;

create policy "Mahasiswa dapat membaca KRS sendiri"
on public.krs for select
to authenticated
using ((select auth.uid()) = mahasiswa_id);

commit;

-- Contoh pengisian oleh admin. Ambil UUID mahasiswa dari Authentication > Users.
-- insert into public.krs (mahasiswa_id, kode_mk, nama_mk, sks)
-- values ('UUID-MAHASISWA', 'IF301', 'Mobile Programming', 3);
