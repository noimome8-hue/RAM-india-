-- Supabase > SQL Editor में पूरा पेस्ट करके Run करें (एक बार)
create table public.posts (
  id bigint generated always as identity primary key,
  name text not null check (char_length(name) <= 30),
  text text check (char_length(text) <= 500),
  link text, url text, path text,
  kind text not null check (kind in ('photo','video','apk','link','text'))
);
alter table public.posts enable row level security;

-- सिर्फ़ 2000 से पुराने वीडियो हटाए जा सकते हैं
create function public.is_old(pid bigint) returns boolean
language sql security definer set search_path = public as $$
  select pid in (select id from posts where kind = 'video' order by id desc offset 2000)
$$;

create policy "read" on public.posts for select using (true);
create policy "add" on public.posts for insert with check (true);
create policy "trim" on public.posts for delete using (public.is_old(id));
grant select, insert, delete on public.posts to anon;

insert into storage.buckets (id, name, public, file_size_limit)
values ('files', 'files', true, 52428800);

create policy "files read" on storage.objects for select using (bucket_id = 'files');
create policy "files add" on storage.objects for insert with check (bucket_id = 'files');
create policy "files trim" on storage.objects for delete using (
  bucket_id = 'files' and not exists (select 1 from public.posts p where p.path = storage.objects.name));
