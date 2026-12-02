-- Archive dump made 2026-12-02 19:15 UTC
-- Your schemas, tables, functions, policies, triggers, grants and rows, plus storage bucket settings and policies.
-- No user accounts, no keys, no photo files. Email columns are replaced with placeholders.
begin;
set local check_function_bodies = off;
set local search_path = public, extensions;

create extension if not exists pgcrypto with schema extensions;
create extension if not exists "uuid-ossp" with schema extensions;

CREATE OR REPLACE FUNCTION public.is_reviewer()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO ''
AS $function$
  select exists (select 1 from public.reviewers where user_id = (select auth.uid()));
$function$
;

CREATE OR REPLACE FUNCTION public.review_entry(entry_id uuid, decision text)
 RETURNS boolean
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO ''
AS $function$
begin
  if not public.is_reviewer() then
    return false;
  end if;
  if decision not in ('published', 'returned') then
    return false;
  end if;
  update public.entries set status = decision
    where id = entry_id and status = 'pending';
  return found;
end;
$function$
;

create table public.entries (
  id uuid default gen_random_uuid() not null,
  created_at timestamp with time zone default now(),
  owner uuid not null,
  question text not null,
  answer_kh text not null,
  answer_en text not null,
  category text not null,
  hint text,
  explanation text,
  source text not null,
  image_url text,
  status text default 'pending'::text not null,
  constraint entries_pkey PRIMARY KEY (id)
);

create table public.reviewers (
  user_id uuid not null,
  constraint reviewers_pkey PRIMARY KEY (user_id)
);

insert into public.entries (id, created_at, owner, question, answer_kh, answer_en, category, hint, explanation, source, image_url, status) overriding system value select id, created_at, owner, question, answer_kh, answer_en, category, hint, explanation, source, image_url, status from json_populate_recordset(null::public.entries, E'[{"id":"8c8d8e8b-7502-40d6-a88f-2d3c132913c5","created_at":"2026-09-27T03:57:39.303616+00:00","owner":"fe4c8ac3-4031-4a3e-a788-23145240f053","question":"ពេលនៅក្មេងស្លៀកសំពត់ខៀវ ដល់ពេលវ័យកណ្តាលស្លៀកសំពត់ក្រហម ដល់ចាស់ស្លៀកសំពត់ខ្មៅ តើជាអ្វី?","answer_kh":"ផ្លែម្ទេស","answer_en":"Chili Pepper","category":"Plants & Fruits","hint":"Dressed in blue when young, red when mature, black when old — what am I?","explanation":"The riddle maps the color stages of a chili pepper as it ripens: green when young, red when ripe, and dark/black when dried and withered.","source":"Buddhist Institute of Cambodia, Collection of Ancient Khmer Riddles","image_url":null,"status":"published"},
 {"id":"09122ddf-7796-4f5a-a914-f5a4fb7bf7ec","created_at":"2026-09-27T03:57:39.303616+00:00","owner":"fe4c8ac3-4031-4a3e-a788-23145240f053","question":"ជើងបួនត្រដោក យំគោកៗ នៅតាមវាលស្រែ ដល់ពេលគេចាប់យកមកកែ ក្លាយជាម្ហូបឆ្ងាញ់?","answer_kh":"កង្កែប / គីង្គក់","answer_en":"Frog","category":"Nature & Animals","hint":"Four legs stomping, crying loudly across the rice fields — caught and turned into a delicacy?","explanation":"A frog leaping through flooded rice paddies during the rainy season — a common sound of rural Cambodian life, and a traditional dish (grilled or pounded).","source":"Khmer Folk Literature Heritage, Ministry of Culture and Fine Arts","image_url":null,"status":"published"},
 {"id":"7cd224f7-b29a-4e1b-95a1-67f00e54be3f","created_at":"2026-09-27T03:57:39.303616+00:00","owner":"fe4c8ac3-4031-4a3e-a788-23145240f053","question":"ទៅកប់ត្រឡាច មកកប់ត្រឡាច ដើរមួយថ្ងៃមិនចេះហត់?","answer_kh":"ស្នាមចែវ / ចែវទូក","answer_en":"Paddle strokes on water","category":"Tools & Farming","hint":"Buries going forward, buries coming back — walks all day without tiring?","explanation":"The motion of paddling a boat — the blade plunges into the water going and coming, yet leaves no lasting trace. A beautiful observation of impermanence from daily river life.","source":"Ancient Khmer Riddles, Buddhist Institute of Cambodia","image_url":null,"status":"published"},
 {"id":"ce22cde8-acea-4db7-85df-65cd8d693337","created_at":"2026-09-27T03:57:39.303616+00:00","owner":"fe4c8ac3-4031-4a3e-a788-23145240f053","question":"ដើរកាត់ព្រៃមិនបែក ធ្លាក់ក្នុងទឹកមិនលិច ត្រូវភ្លើងមិនឆេះ តើជាអ្វី?","answer_kh":"ស្រមោល","answer_en":"Shadow","category":"Body & Daily Life","hint":"Walks through the forest without breaking branches, falls in water without drowning, touches fire without burning?","explanation":"The shadow is an intangible companion that follows us everywhere — it cannot be destroyed by forest, water, or fire. A meditation on the formless things that are always with us.","source":"Collection of Khmer Folk Riddles, Buddhist Institute of Cambodia","image_url":null,"status":"published"},
 {"id":"77fd5bf0-8c10-4844-8417-5d679b5e4df6","created_at":"2026-09-27T03:57:39.303616+00:00","owner":"fe4c8ac3-4031-4a3e-a788-23145240f053","question":"ដើមមួយមានមែកបួន មែកនីមួយៗមានស្លឹកប្រាំ?","answer_kh":"ដៃ ជើង និងម្រាម","answer_en":"Human hands and feet (arms & legs with five fingers/toes each)","category":"Body & Daily Life","hint":"One tree with four branches, each branch bearing five leaves?","explanation":"The human body compared to a tree: the trunk is the torso, four branches are two arms and two legs, and five leaves on each branch are the five fingers or toes. Used to teach children anatomy through poetry.","source":"Khmer Folk Literature for Children, National Library of Cambodia","image_url":null,"status":"published"},
 {"id":"b1067da9-9cb2-488b-8c91-8a755f2aa881","created_at":"2026-09-27T03:57:39.303616+00:00","owner":"fe4c8ac3-4031-4a3e-a788-23145240f053","question":"មានខ្លួនគ្មានក្បាល មានពោះគ្មានពោះវៀន ចុកពោះម្ដងៗស្រែកទ្រហោយំ?","answer_kh":"ស្គរ","answer_en":"Traditional Khmer Drum (Skhor)","category":"Tools & Farming","hint":"Has a body but no head, has a belly but no intestines — poke its belly and it cries out loud?","explanation":"The traditional Khmer drum: a hollow body with no head, an empty resonant belly — and when struck, it produces a powerful sound that can carry across villages and temple grounds.","source":"Traditional Khmer Music & Arts Heritage, Ministry of Culture and Fine Arts","image_url":null,"status":"published"},
 {"id":"5ecc3f9f-0816-49b6-8a82-a19419aed6c4","created_at":"2026-09-27T03:57:39.303616+00:00","owner":"fe4c8ac3-4031-4a3e-a788-23145240f053","question":"កាប់មួយទឹះត្រូវថ្ម កាប់មួយទឹះត្រូវដីស កាប់មួយទឹះត្រូវទឹកសមុទ្រ តើជាអ្វី?","answer_kh":"ផ្លែដូង","answer_en":"Coconut","category":"Plants & Fruits","hint":"One strike hits stone, one strike hits chalk, one strike hits sea water — what am I?","explanation":"Opening a fresh coconut layer by layer: striking through the hard fibrous shell (stone), slicing into the white meat (chalk), and drinking the sweet water (sea).","source":"Buddhist Institute of Cambodia, Collection of Ancient Khmer Riddles","image_url":null,"status":"published"},
 {"id":"85f68a09-ba23-468d-9a6c-ee4c005c6ee7","created_at":"2026-09-27T03:57:39.303616+00:00","owner":"fe4c8ac3-4031-4a3e-a788-23145240f053","question":"កំប៉េងកំប៉ោះ កំប៉េងឥតដោះ ចិញ្ចឹមកូនរស់ តើជាអ្វី?","answer_kh":"មេមាន់","answer_en":"Mother Hen","category":"Nature & Animals","hint":"Bustling and clucking with no milk to give, yet raises all her young to thrive — what am I?","explanation":"Praising maternal diligence in traditional Cambodian villages: the hen has no milk to nurse her chicks, yet through tireless scratching and foraging, she nurtures her brood to adulthood.","source":"Buddhist Institute of Cambodia, Collection of Khmer Folk Riddles","image_url":null,"status":"published"},
 {"id":"e0e5a960-0a05-42ed-ae56-8ba293252682","created_at":"2026-09-27T03:57:39.303616+00:00","owner":"fe4c8ac3-4031-4a3e-a788-23145240f053","question":"កំប៉ុកក្រពុំ អង្គុយលើភ្នំ រំសាយសក់លេង តើជាអ្វី?","answer_kh":"ផ្លែពោត","answer_en":"Ear of Corn","category":"Plants & Fruits","hint":"Plump and budding, sitting atop a hill, letting her long hair flow in the wind — what am I?","explanation":"A poetic observation of an ear of corn growing on its stalk, with its golden silk tassels blowing freely in the breeze like long, flowing hair.","source":"Buddhist Institute of Cambodia, Collection of Ancient Khmer Riddles","image_url":null,"status":"published"},
 {"id":"01ac2782-9033-4154-a5e4-8d2dd3d85dfa","created_at":"2026-09-27T03:57:39.303616+00:00","owner":"fe4c8ac3-4031-4a3e-a788-23145240f053","question":"មានជើងមិនចេះដើរ មានស្លាបមិនចេះហើរ មានមាត់មិនចេះស្ដី តើជាអ្វី?","answer_kh":"ផ្ទះខ្មែរ","answer_en":"Traditional Khmer Stilt House","category":"Body & Daily Life","hint":"Has legs but cannot walk, has wings but cannot fly, has a mouth but cannot speak — what am I?","explanation":"The anatomical metaphor for a traditional Khmer wooden house: the wooden foundation stilts are ''legs'', the sheltering eaves are ''wings'', and the front entrance is the ''mouth''.","source":"Khmer Folk Literature Heritage, Ministry of Culture and Fine Arts","image_url":null,"status":"published"},
 {"id":"9b5e5232-155e-4b7e-85f8-ee6a89d5261f","created_at":"2026-09-27T03:57:39.303616+00:00","owner":"fe4c8ac3-4031-4a3e-a788-23145240f053","question":"ដាំមិនដុះ ពុះមិនបែក ហែកមិនដាច់ តើជាអ្វី?","answer_kh":"ទឹក","answer_en":"Water","category":"Wisdom & Folklore","hint":"Cannot be planted to grow, cannot be chopped to split, cannot be torn to pieces — what am I?","explanation":"A famous philosophical riddle on the elemental nature of water: essential to all life, yet formless, indivisible, and impossible to cut or tear apart.","source":"Ancient Khmer Riddles & Wisdom Puzzles, Buddhist Institute of Cambodia","image_url":null,"status":"published"},
 {"id":"16109fdc-6423-4465-b096-fe90bc8fa2b4","created_at":"2026-09-27T03:57:39.303616+00:00","owner":"fe4c8ac3-4031-4a3e-a788-23145240f053","question":"កាន់កន្ទុយញាក់ខ្សែ អាចម៍មួយស្រែ មិនស្អុយសោះ តើជាអ្វី?","answer_kh":"នង្គ័ល / មនុស្សភ្ជួរស្រែ","answer_en":"Farmer & Traditional Plow","category":"Tools & Farming","hint":"Holding the tail and twitching the reins, leaving droppings across the whole field without any foul smell — what am I?","explanation":"A farmer plowing the rice paddy: holding the handle (''tail'') and twitching the reins, turning up dark, fertile furrows of fresh earth (''droppings'') across the field.","source":"Buddhist Institute of Cambodia, Collection of Ancient Khmer Riddles","image_url":null,"status":"published"},
 {"id":"27846b36-8e12-42d8-ad63-58cd3bc900ac","created_at":"2026-11-22T09:54:57.281598+00:00","owner":"2a6b2282-0310-4ba4-b505-c1a20646530c","question":"នាងអើយ នាងនួន នាងធំតែខ្លួន តែទាបជាងស្មៅ","answer_kh":"ភ្នំ","answer_en":"Mountain","category":"Nature & Animals","hint":"They call her a lady, grand in size, yet she stands lower than the grass around her.","explanation":"The mountain is personified as a grand \\"lady,\\" yet from up close she stands lower than the grass and trees growing on her own slopes.","source":"Buddhist Institute of Cambodia","image_url":"data:image/svg+xml;base64,PHN2ZyB2aWV3Qm94PSIwIDAgNDAwIDUwMCIgeG1sbnM9Imh0dHA6Ly93d3cudzMub3JnLzIwMDAvc3ZnIiBwcmVzZXJ2ZUFzcGVjdFJhdGlvPSJ4TWlkWU1pZCBzbGljZSIgYXJpYS1oaWRkZW49InRydWUiPgogIDxyZWN0IHdpZHRoPSI0MDAiIGhlaWdodD0iNTAwIiBmaWxsPSIjMjgzNDRhIiAvPgogIDxjaXJjbGUgY3g9IjMwMCIgY3k9IjExMCIgcj0iNDYiIGZpbGw9IiNmNGUzYjUiIC8+CiAgPCEtLSBiYWNrIHJpZGdlIC0tPgogIDxwYXRoIGQ9Ik0wIDMzMCBMOTAgMTkwIEwxNzAgMzAwIEwyNDAgMTcwIEwzMzAgMzAwIEw0MDAgMjUwIEw0MDAgNTAwIEwwIDUwMCBaIiBmaWxsPSIjM2E0YTYzIiAvPgogIDwhLS0gbWFpbiBwZWFrIC0tPgogIDxwYXRoIGQ9Ik00MCAzNjAgTDE5MCAxMTAgTDM0MCAzNjAgWiIgZmlsbD0iIzU5NmE4NiIgLz4KICA8cGF0aCBkPSJNMTkwIDExMCBMMTUwIDIxMCBMMjMwIDIxMCBaIiBmaWxsPSIjZThlNmRlIiAvPgogIDwhLS0gZm9yZWdyb3VuZCBzbG9wZSAtLT4KICA8cGF0aCBkPSJNMCA0MDAgUTEzMCAzMzAgMjQwIDQwMCBUNDAwIDM4MCBMNDAwIDUwMCBMMCA1MDAgWiIgZmlsbD0iIzFiMjQzNCIgLz4KICA8IS0tIGdyYXNzIGJsYWRlcyBzdGFuZGluZyB0YWxsZXIgdGhhbiB0aGUgbW91bnRhaW4ncyBmb290LCBwZXIgdGhlIHJpZGRsZSdzIGpva2UgLS0+CiAgPGcgc3Ryb2tlPSIjN2E5YzZhIiBzdHJva2Utd2lkdGg9IjQiIHN0cm9rZS1saW5lY2FwPSJyb3VuZCI+CiAgICA8cGF0aCBkPSJNNjAgNDgwIFE2NiA0NDAgNTQgNDEwIiBmaWxsPSJub25lIiAvPgogICAgPHBhdGggZD0iTTkwIDQ4NSBROTggNDUwIDExMCA0MTUiIGZpbGw9Im5vbmUiIC8+CiAgICA8cGF0aCBkPSJNMzAwIDQ4NSBRMjkyIDQ0OCAzMDYgNDEyIiBmaWxsPSJub25lIiAvPgogICAgPHBhdGggZD0iTTMzNSA0ODAgUTM0NCA0NDUgMzMwIDQwOCIgZmlsbD0ibm9uZSIgLz4KICAgIDxwYXRoIGQ9Ik0yMDAgNDkwIFEyMDggNDU1IDE5NiA0MjAiIGZpbGw9Im5vbmUiIC8+CiAgPC9nPgo8L3N2Zz4K","status":"published"}]');

insert into public.reviewers (user_id) overriding system value select user_id from json_populate_recordset(null::public.reviewers, '[{"user_id":"e7e7bb2b-21ef-44e7-b457-3cf3298043d9"},
 {"user_id":"68e2165b-4a74-481e-97eb-dcfcb302a3fc"}]');

alter table public.entries add constraint valid_question CHECK (((char_length(TRIM(BOTH FROM question)) >= 5) AND (char_length(TRIM(BOTH FROM question)) <= 1000))) NOT VALID;
alter table public.entries add constraint valid_answer_kh CHECK (((char_length(TRIM(BOTH FROM answer_kh)) >= 2) AND (char_length(TRIM(BOTH FROM answer_kh)) <= 300))) NOT VALID;
alter table public.entries add constraint valid_answer_en CHECK (((char_length(TRIM(BOTH FROM answer_en)) >= 2) AND (char_length(TRIM(BOTH FROM answer_en)) <= 300))) NOT VALID;
alter table public.entries add constraint valid_category CHECK (((char_length(TRIM(BOTH FROM category)) > 0) AND (char_length(TRIM(BOTH FROM category)) <= 100))) NOT VALID;
alter table public.entries add constraint valid_source CHECK (((char_length(TRIM(BOTH FROM source)) > 0) AND (char_length(TRIM(BOTH FROM source)) <= 500))) NOT VALID;
alter table public.entries add constraint entries_status_check CHECK ((status = ANY (ARRAY['pending'::text, 'published'::text, 'returned'::text]))) NOT VALID;
alter table public.entries add constraint entries_owner_fkey FOREIGN KEY (owner) REFERENCES auth.users(id) NOT VALID;
alter table public.reviewers add constraint reviewers_user_id_fkey FOREIGN KEY (user_id) REFERENCES auth.users(id) NOT VALID;

alter table public.entries enable row level security;
alter table public.reviewers enable row level security;

drop policy if exists "anyone can read published entries" on public.entries;
create policy "anyone can read published entries" on public.entries as PERMISSIVE for SELECT to public
  using (((status = 'published'::text) OR (( SELECT auth.uid() AS uid) = owner) OR ( SELECT is_reviewer() AS is_reviewer)));

drop policy if exists "owners add their own entries" on public.entries;
create policy "owners add their own entries" on public.entries as PERMISSIVE for INSERT to authenticated
  with check (((( SELECT auth.uid() AS uid) = owner) AND (status = 'pending'::text)));

drop policy if exists "owners delete their own entries" on public.entries;
create policy "owners delete their own entries" on public.entries as PERMISSIVE for DELETE to authenticated
  using ((( SELECT auth.uid() AS uid) = owner));

drop policy if exists "owners edit their own entries" on public.entries;
create policy "owners edit their own entries" on public.entries as PERMISSIVE for UPDATE to authenticated
  using ((( SELECT auth.uid() AS uid) = owner))
  with check (((( SELECT auth.uid() AS uid) = owner) AND ((status = 'pending'::text) OR ( SELECT is_reviewer() AS is_reviewer))));

drop policy if exists "contributors delete their own photos" on storage.objects;
create policy "contributors delete their own photos" on storage.objects as PERMISSIVE for DELETE to authenticated
  using (((bucket_id = 'photos'::text) AND ((storage.foldername(name))[1] = ( SELECT (auth.uid())::text AS uid))));

drop policy if exists "contributors upload into their own folder" on storage.objects;
create policy "contributors upload into their own folder" on storage.objects as PERMISSIVE for INSERT to authenticated
  with check (((bucket_id = 'photos'::text) AND ((storage.foldername(name))[1] = ( SELECT (auth.uid())::text AS uid))));

revoke all on table public.entries from anon, authenticated;
grant delete, insert, maintain, references, select, trigger, truncate, update on table public.entries to anon;
grant delete, insert, maintain, references, select, trigger, truncate, update on table public.entries to authenticated;
revoke all on table public.reviewers from anon, authenticated;
grant delete, insert, maintain, references, select, trigger, truncate, update on table public.reviewers to anon;
grant delete, insert, maintain, references, select, trigger, truncate, update on table public.reviewers to authenticated;

revoke all on function is_reviewer() from public, anon, authenticated;
grant execute on function is_reviewer() to public;
grant execute on function is_reviewer() to anon;
grant execute on function is_reviewer() to authenticated;
revoke all on function review_entry(uuid,text) from public, anon, authenticated;
grant execute on function review_entry(uuid,text) to authenticated;

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types) values ('photos', 'photos', 't', '5242880', '{image/jpeg,image/png,image/webp}') on conflict (id) do nothing;

commit;
