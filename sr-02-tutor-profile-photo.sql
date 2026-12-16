-- SR-02: Tutor profile photos
-- Review this script, then run it yourself in the Supabase SQL Editor.
-- Do not run schema.sql again on a database that already has the tables.
-- This script does not use a service-role key. Never put a service-role key in frontend code.
--
-- Requires the existing Storage bucket named tutor-avatars.
-- It is safe to run again: new objects are created only when they are missing,
-- and the storage policies are replaced with the same rules.

alter table public.profiles add column if not exists avatar_path text;

alter table public.profiles drop constraint if exists tutor_avatar_path_format;
alter table public.profiles add constraint tutor_avatar_path_format check (
  avatar_path is null
  or (
    role = 'tutor'
    and avatar_path ~ ('^' || id::text || '/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\.(jpg|jpeg|png|webp)$')
  )
);

do $$
begin
  if not exists (select 1 from storage.buckets where id = 'tutor-avatars') then
    raise exception 'Storage bucket tutor-avatars was not found. Create that bucket first, then run this script again.';
  end if;
end $$;

-- Public read lets the tutor directory show photos to visitors who are not logged in.
-- Uploads are still limited to tutors writing inside their own user-id folder.
update storage.buckets
set
  public = true,
  file_size_limit = 2097152,
  allowed_mime_types = array['image/jpeg', 'image/png', 'image/webp']
where id = 'tutor-avatars';

do $$
declare
  bucket storage.buckets%rowtype;
begin
  select * into bucket from storage.buckets where id = 'tutor-avatars';
  if bucket.file_size_limit is distinct from 2097152 or bucket.public is not true then
    raise exception 'tutor-avatars must be public and limited to 2 MB before this script can finish.';
  end if;
  if bucket.allowed_mime_types is distinct from array['image/jpeg', 'image/png', 'image/webp']::text[] then
    raise exception 'tutor-avatars must allow only JPEG, PNG, and WebP.';
  end if;
end $$;

drop policy if exists "Tutors upload own avatars 8e0tgx_0" on storage.objects;
drop policy if exists "Tutors update own avatars 8e0tgx_0" on storage.objects;
drop policy if exists "Tutors update own avatars 8e0tgx_1" on storage.objects;
drop policy if exists "Anyone can view tutor avatars" on storage.objects;
drop policy if exists "Tutors upload their own avatar" on storage.objects;
drop policy if exists "Tutors replace their own avatar" on storage.objects;
drop policy if exists "Tutors delete their own avatar" on storage.objects;
drop policy if exists "Tutors read own avatars" on storage.objects;

create policy "Tutors read own avatars"
on storage.objects for select
to authenticated
using (
  bucket_id = 'tutor-avatars'
  and public.is_tutor(auth.uid())
  and (storage.foldername(name))[1] = auth.uid()::text
);

create policy "Tutors upload their own avatar"
on storage.objects for insert
to authenticated
with check (
  bucket_id = 'tutor-avatars'
  and public.is_tutor(auth.uid())
  and array_length(storage.foldername(name), 1) = 1
  and (storage.foldername(name))[1] = auth.uid()::text
  and lower(storage.extension(name)) in ('jpg', 'jpeg', 'png', 'webp')
);

create policy "Tutors replace their own avatar"
on storage.objects for update
to authenticated
using (
  bucket_id = 'tutor-avatars'
  and public.is_tutor(auth.uid())
  and (storage.foldername(name))[1] = auth.uid()::text
)
with check (
  bucket_id = 'tutor-avatars'
  and public.is_tutor(auth.uid())
  and array_length(storage.foldername(name), 1) = 1
  and (storage.foldername(name))[1] = auth.uid()::text
  and lower(storage.extension(name)) in ('jpg', 'jpeg', 'png', 'webp')
);

create policy "Tutors delete their own avatar"
on storage.objects for delete
to authenticated
using (
  bucket_id = 'tutor-avatars'
  and public.is_tutor(auth.uid())
  and (storage.foldername(name))[1] = auth.uid()::text
);
