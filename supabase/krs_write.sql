-- Jalankan setelah tabel public.krs dan kebijakan SELECT dibuat.
begin;

alter table public.krs enable row level security;
grant insert, delete on public.krs to authenticated;

drop policy if exists "Mahasiswa dapat menambah KRS sendiri" on public.krs;
create policy "Mahasiswa dapat menambah KRS sendiri"
on public.krs for insert to authenticated
with check ((select auth.uid()) = mahasiswa_id);

drop policy if exists "Mahasiswa dapat menghapus KRS sendiri" on public.krs;
create policy "Mahasiswa dapat menghapus KRS sendiri"
on public.krs for delete to authenticated
using ((select auth.uid()) = mahasiswa_id);

commit;
