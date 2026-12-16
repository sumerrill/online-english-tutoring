-- TutorMatch database. Run ONCE in Supabase SQL Editor in a fresh project.
-- Never run a service-role secret in frontend JavaScript.
create extension if not exists pgcrypto;

create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  role text not null check(role in ('student','tutor')),
  full_name text not null default '',
  bio text not null default '',
  experience text not null default '',
  subjects text not null default 'English conversation',
  hourly_rate numeric(8,2) not null default 15 check(hourly_rate>=0),
  avatar_path text,
  created_at timestamptz not null default now(),
  constraint tutor_avatar_path_format check (
    avatar_path is null
    or (
      role = 'tutor'
      and avatar_path ~ ('^' || id::text || '/[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}\.(jpg|jpeg|png|webp)$')
    )
  )
);

create table public.availability (
  id uuid primary key default gen_random_uuid(),
  tutor_id uuid not null references public.profiles(id) on delete cascade,
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  created_at timestamptz not null default now(),
  constraint valid_slot check(ends_at>starts_at),
  unique(tutor_id, starts_at)
);

create table public.bookings (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  tutor_id uuid not null references public.profiles(id) on delete cascade,
  availability_id uuid not null references public.availability(id) on delete cascade,
  status text not null default 'pending' check(status in ('pending','confirmed','declined','completed')),
  created_at timestamptz not null default now(),
  constraint different_people check(student_id<>tutor_id)
);
create unique index only_one_active_booking_per_slot on public.bookings(availability_id) where status in ('pending','confirmed','completed');

create table public.reviews (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null unique references public.bookings(id) on delete cascade,
  student_id uuid not null references public.profiles(id) on delete cascade,
  tutor_id uuid not null references public.profiles(id) on delete cascade,
  rating integer not null check(rating between 1 and 5),
  comment text not null default '',
  created_at timestamptz not null default now()
);

-- On registration, the role/name are assigned by the database, not trusted from a later client update.
create or replace function public.on_auth_user_created() returns trigger language plpgsql security definer set search_path='' as $$
begin
 insert into public.profiles(id,role,full_name)
 values(new.id, case when new.raw_user_meta_data->>'role'='tutor' then 'tutor' else 'student' end,
 left(coalesce(new.raw_user_meta_data->>'full_name',''),120));
 return new;
end; $$;
create trigger create_profile_after_signup after insert on auth.users for each row execute function public.on_auth_user_created();

-- Helpers used for read/write access without recursion.
create or replace function public.is_tutor(p_id uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.profiles where id=p_id and role='tutor');
$$;
create or replace function public.is_student(p_id uuid) returns boolean language sql stable security definer set search_path='' as $$
 select exists(select 1 from public.profiles where id=p_id and role='student');
$$;

create or replace function public.protect_profile_fields() returns trigger language plpgsql as $$
begin
 if new.id<>old.id or new.role<>old.role or new.created_at<>old.created_at then
   raise exception 'Protected account fields cannot be changed';
 end if;
 return new;
end; $$;
create trigger protect_profile before update on public.profiles for each row execute function public.protect_profile_fields();

-- Validate foreign-key relationships and restrict booking-status transitions.
create or replace function public.check_booking() returns trigger language plpgsql security definer set search_path='' as $$
declare slot public.availability%rowtype;
begin
 select * into slot from public.availability where id=new.availability_id;
 if not found or slot.tutor_id<>new.tutor_id then raise exception 'Invalid tutor/lesson slot'; end if;
 if not public.is_tutor(new.tutor_id) or not public.is_student(new.student_id) then raise exception 'Incorrect roles'; end if;
 if tg_op='INSERT' then
   if new.student_id<>auth.uid() or new.status<>'pending' then raise exception 'Invalid booking request'; end if;
   if slot.starts_at<=now() then raise exception 'Lesson must be in the future'; end if;
 else
   if new.student_id<>old.student_id or new.tutor_id<>old.tutor_id or new.availability_id<>old.availability_id or new.created_at<>old.created_at then
     raise exception 'Cannot change booking participants or times';
   end if;
   if auth.uid()<>old.tutor_id then raise exception 'Only tutor can update status'; end if;
   if old.status='pending' and new.status in ('confirmed','declined') then return new; end if;
   if old.status='confirmed' and new.status='completed' and slot.ends_at<=now() then return new; end if;
   raise exception 'Invalid booking-status transition';
 end if;
 return new;
end; $$;
create trigger validate_booking before insert or update on public.bookings for each row execute function public.check_booking();

create or replace function public.check_review() returns trigger language plpgsql security definer set search_path='' as $$
declare b public.bookings%rowtype;
begin
 select * into b from public.bookings where id=new.booking_id;
 if not found or b.student_id<>auth.uid() or b.student_id<>new.student_id or b.tutor_id<>new.tutor_id or b.status<>'completed' then
   raise exception 'Reviews require your completed lesson';
 end if;
 return new;
end; $$;
create trigger validate_review before insert on public.reviews for each row execute function public.check_review();

alter table public.profiles enable row level security;
alter table public.availability enable row level security;
alter table public.bookings enable row level security;
alter table public.reviews enable row level security;

create policy "Public tutor cards, own profile" on public.profiles for select to anon, authenticated using (role='tutor' or id=auth.uid());
create policy "Update own profile" on public.profiles for update to authenticated using(id=auth.uid()) with check(id=auth.uid());

create policy "Everyone sees slots" on public.availability for select to anon, authenticated using(true);
create policy "Tutors add own slots" on public.availability for insert to authenticated with check(tutor_id=auth.uid() and public.is_tutor(auth.uid()) and starts_at>now() and ends_at<=starts_at+interval '4 hours');
create policy "Tutors remove unused slots" on public.availability for delete to authenticated using(tutor_id=auth.uid() and not exists(select 1 from public.bookings where availability_id=availability.id and status in ('pending','confirmed','completed')));

create policy "Participants see bookings" on public.bookings for select to authenticated using(student_id=auth.uid() or tutor_id=auth.uid());
create policy "Students request lessons" on public.bookings for insert to authenticated with check(student_id=auth.uid() and public.is_student(auth.uid()) and status='pending');
create policy "Tutors change status" on public.bookings for update to authenticated using(tutor_id=auth.uid()) with check(tutor_id=auth.uid());

create policy "Everyone reads reviews" on public.reviews for select to anon, authenticated using(true);
create policy "Students review completed lessons" on public.reviews for insert to authenticated with check(student_id=auth.uid() and public.is_student(auth.uid()));

create index availability_tutor_time on public.availability(tutor_id,starts_at);
create index bookings_student on public.bookings(student_id);
create index bookings_tutor on public.bookings(tutor_id);
create index reviews_tutor on public.reviews(tutor_id);

-- Profile photos use the existing tutor-avatars bucket.
-- schema.sql does not change Storage. Review and run sr-02-tutor-profile-photo.sql
-- in the SQL Editor for the column (existing projects) and storage policies.
