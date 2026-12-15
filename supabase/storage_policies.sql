-- Налаштування Supabase Storage для фото застосунку.
-- Виконати в Supabase Dashboard: SQL Editor → New query → Run.

-- Публічний бакет media: лише зображення розміром до 5 МБ.
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('media', 'media', true, 5242880,
        array['image/jpeg', 'image/png', 'image/webp'])
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

-- Дозволено лише додавати файли в теки avatars/ та tasks/. Політик на
-- оновлення й видалення немає, тому чужий файл перезаписати неможливо.
-- Роль anon: користувачі входять через Firebase, а не через Supabase.
drop policy if exists "media: upload images" on storage.objects;
create policy "media: upload images"
on storage.objects for insert to anon
with check (
  bucket_id = 'media'
  and (storage.foldername(name))[1] in ('avatars', 'tasks')
  and lower(storage.extension(name)) in ('jpg', 'jpeg', 'png', 'webp')
);
