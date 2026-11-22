-- Khmer Riddle Archive: database setup
-- This is the schema, rules and functions as they are live in Supabase
-- (read back from the database on 2026-11-22). Run it in the Supabase
-- SQL Editor on a fresh project. It contains no keys or passwords.

-- 1. Entries: one row per riddle -----------------------------------------
create table public.entries (
  id          uuid primary key default gen_random_uuid(),
  created_at  timestamptz default now(),
  owner       uuid not null references auth.users (id),
  question    text not null,
  answer_kh   text not null,
  answer_en   text not null,
  category    text not null,
  hint        text,
  explanation text,
  source      text not null,
  image_url   text,
  status      text not null default 'pending'
              check (status in ('pending', 'published', 'returned')),
  -- Same limits as the contribute form, so the console can't skip them
  constraint valid_question  check (char_length(trim(question))  between 5 and 1000),
  constraint valid_answer_kh check (char_length(trim(answer_kh)) between 2 and 300),
  constraint valid_answer_en check (char_length(trim(answer_en)) between 2 and 300),
  constraint valid_category  check (char_length(trim(category)) > 0 and char_length(trim(category)) <= 100),
  constraint valid_source    check (char_length(trim(source))   > 0 and char_length(trim(source))   <= 500)
);

-- 2. Reviewers: who may publish. Added by hand in the dashboard. ----------
create table public.reviewers (
  user_id uuid not null references auth.users (id)
);
-- RLS on with no policies: nobody can read or change it through the API.
alter table public.reviewers enable row level security;

-- 3. Functions -----------------------------------------------------------
-- security definer: runs with the owner's rights so it can read reviewers,
-- which the caller cannot read directly.
create or replace function public.is_reviewer()
returns boolean language sql stable security definer set search_path to ''
as $$
  select exists (select 1 from public.reviewers where user_id = (select auth.uid()));
$$;

-- The gate: the only way an entry becomes published or returned.
create or replace function public.review_entry(entry_id uuid, decision text)
returns boolean language plpgsql security definer set search_path to ''
as $$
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
$$;
-- Logged-out visitors may not call it at all ("permission denied").
-- Logged-in users may call it, but non-reviewers just get false back.
revoke execute on function public.review_entry(uuid, text) from public, anon;
grant execute on function public.review_entry(uuid, text) to authenticated;

-- 4. Row Level Security on entries ---------------------------------------
alter table public.entries enable row level security;

create policy "anyone can read published entries" on public.entries
  for select to public
  using (status = 'published'
         or (select auth.uid()) = owner
         or (select public.is_reviewer()));

create policy "owners add their own entries" on public.entries
  for insert to authenticated
  with check ((select auth.uid()) = owner and status = 'pending');

create policy "owners edit their own entries" on public.entries
  for update to authenticated
  using ((select auth.uid()) = owner)
  with check ((select auth.uid()) = owner
              and (status = 'pending' or (select public.is_reviewer())));

create policy "owners delete their own entries" on public.entries
  for delete to authenticated
  using ((select auth.uid()) = owner);

-- 5. Photo storage -------------------------------------------------------
-- The "photos" bucket is created as a public bucket in the Supabase Dashboard
-- so getPublicUrl can serve riddle images to readers.
create policy "contributors upload into their own folder" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'photos'
              and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "contributors delete their own photos" on storage.objects
  for delete to authenticated
  using (bucket_id = 'photos'
         and (storage.foldername(name))[1] = (select auth.uid())::text);

-- 6. The 12 starting riddles ---------------------------------------------
-- Replace <YOUR_USER_ID> with your auth.users id. The SQL Editor runs as the
-- database owner, so these skip the "status = pending" rule and are published.
DO $$
DECLARE
  my_user_id uuid := '<YOUR_USER_ID>';
BEGIN
  INSERT INTO public.entries (owner, question, answer_kh, answer_en, category, hint, explanation, source) VALUES
  (my_user_id, 'ពេលនៅក្មេងស្លៀកសំពត់ខៀវ ដល់ពេលវ័យកណ្តាលស្លៀកសំពត់ក្រហម ដល់ចាស់ស្លៀកសំពត់ខ្មៅ តើជាអ្វី?', 'ផ្លែម្ទេស', 'Chili Pepper', 'Plants & Fruits', 'Dressed in blue when young, red when mature, black when old — what am I?', 'The riddle maps the color stages of a chili pepper as it ripens: green when young, red when ripe, and dark/black when dried and withered.', 'Buddhist Institute of Cambodia, Collection of Ancient Khmer Riddles'),
  (my_user_id, 'ជើងបួនត្រដោក យំគោកៗ នៅតាមវាលស្រែ ដល់ពេលគេចាប់យកមកកែ ក្លាយជាម្ហូបឆ្ងាញ់?', 'កង្កែប / គីង្គក់', 'Frog', 'Nature & Animals', 'Four legs stomping, crying loudly across the rice fields — caught and turned into a delicacy?', 'A frog leaping through flooded rice paddies during the rainy season — a common sound of rural Cambodian life, and a traditional dish (grilled or pounded).', 'Khmer Folk Literature Heritage, Ministry of Culture and Fine Arts'),
  (my_user_id, 'ទៅកប់ត្រឡាច មកកប់ត្រឡាច ដើរមួយថ្ងៃមិនចេះហត់?', 'ស្នាមចែវ / ចែវទូក', 'Paddle strokes on water', 'Tools & Farming', 'Buries going forward, buries coming back — walks all day without tiring?', 'The motion of paddling a boat — the blade plunges into the water going and coming, yet leaves no lasting trace. A beautiful observation of impermanence from daily river life.', 'Ancient Khmer Riddles, Buddhist Institute of Cambodia'),
  (my_user_id, 'ដើរកាត់ព្រៃមិនបែក ធ្លាក់ក្នុងទឹកមិនលិច ត្រូវភ្លើងមិនឆេះ តើជាអ្វី?', 'ស្រមោល', 'Shadow', 'Body & Daily Life', 'Walks through the forest without breaking branches, falls in water without drowning, touches fire without burning?', 'The shadow is an intangible companion that follows us everywhere — it cannot be destroyed by forest, water, or fire. A meditation on the formless things that are always with us.', 'Collection of Khmer Folk Riddles, Buddhist Institute of Cambodia'),
  (my_user_id, 'ដើមមួយមានមែកបួន មែកនីមួយៗមានស្លឹកប្រាំ?', 'ដៃ ជើង និងម្រាម', 'Human hands and feet (arms & legs with five fingers/toes each)', 'Body & Daily Life', 'One tree with four branches, each branch bearing five leaves?', 'The human body compared to a tree: the trunk is the torso, four branches are two arms and two legs, and five leaves on each branch are the five fingers or toes. Used to teach children anatomy through poetry.', 'Khmer Folk Literature for Children, National Library of Cambodia'),
  (my_user_id, 'មានខ្លួនគ្មានក្បាល មានពោះគ្មានពោះវៀន ចុកពោះម្ដងៗស្រែកទ្រហោយំ?', 'ស្គរ', 'Traditional Khmer Drum (Skhor)', 'Tools & Farming', 'Has a body but no head, has a belly but no intestines — poke its belly and it cries out loud?', 'The traditional Khmer drum: a hollow body with no head, an empty resonant belly — and when struck, it produces a powerful sound that can carry across villages and temple grounds.', 'Traditional Khmer Music & Arts Heritage, Ministry of Culture and Fine Arts'),
  (my_user_id, 'កំប៉ុកក្រពុំ អង្គុយលើភ្នំ រំសាយសក់លេង តើជាអ្វី?', 'ផ្លែពោត', 'Ear of Corn', 'Plants & Fruits', 'Plump and budding, sitting atop a hill, letting her long hair flow in the wind — what am I?', 'A poetic observation of an ear of corn growing on its stalk, with its golden silk tassels blowing freely in the breeze like long, flowing hair.', 'Buddhist Institute of Cambodia, Collection of Ancient Khmer Riddles'),
  (my_user_id, 'កាប់មួយទឹះត្រូវថ្ម កាប់មួយទឹះត្រូវដីស កាប់មួយទឹះត្រូវទឹកសមុទ្រ តើជាអ្វី?', 'ផ្លែដូង', 'Coconut', 'Plants & Fruits', 'One strike hits stone, one strike hits chalk, one strike hits sea water — what am I?', 'Opening a fresh coconut layer by layer: striking through the hard fibrous shell (stone), slicing into the white meat (chalk), and drinking the sweet water (sea).', 'Buddhist Institute of Cambodia, Collection of Ancient Khmer Riddles'),
  (my_user_id, 'កំប៉េងកំប៉ោះ កំប៉េងឥតដោះ ចិញ្ចឹមកូនរស់ តើជាអ្វី?', 'មេមាន់', 'Mother Hen', 'Nature & Animals', 'Bustling and clucking with no milk to give, yet raises all her young to thrive — what am I?', 'Praising maternal diligence in traditional Cambodian villages: the hen has no milk to nurse her chicks, yet through tireless scratching and foraging, she nurtures her brood to adulthood.', 'Buddhist Institute of Cambodia, Collection of Khmer Folk Riddles'),
  (my_user_id, 'កាន់កន្ទុយញាក់ខ្សែ អាចម៍មួយស្រែ មិនស្អុយសោះ តើជាអ្វី?', 'នង្គ័ល / មនុស្សភ្ជួរស្រែ', 'Farmer & Traditional Plow', 'Tools & Farming', 'Holding the tail and twitching the reins, leaving droppings across the whole field without any foul smell — what am I?', 'A farmer plowing the rice paddy: holding the handle (''tail'') and twitching the reins, turning up dark, fertile furrows of fresh earth (''droppings'') across the field.', 'Buddhist Institute of Cambodia, Collection of Ancient Khmer Riddles'),
  (my_user_id, 'មានជើងមិនចេះដើរ មានស្លាបមិនចេះហើរ មានមាត់មិនចេះស្ដី តើជាអ្វី?', 'ផ្ទះខ្មែរ', 'Traditional Khmer Stilt House', 'Body & Daily Life', 'Has legs but cannot walk, has wings but cannot fly, has a mouth but cannot speak — what am I?', 'The anatomical metaphor for a traditional Khmer wooden house: the wooden foundation stilts are ''legs'', the sheltering eaves are ''wings'', and the front entrance is the ''mouth''.', 'Khmer Folk Literature Heritage, Ministry of Culture and Fine Arts'),
  (my_user_id, 'ដាំមិនដុះ ពុះមិនបែក ហែកមិនដាច់ តើជាអ្វី?', 'ទឹក', 'Water', 'Wisdom & Folklore', 'Cannot be planted to grow, cannot be chopped to split, cannot be torn to pieces — what am I?', 'A famous philosophical riddle on the elemental nature of water: essential to all life, yet formless, indivisible, and impossible to cut or tear apart.', 'Ancient Khmer Riddles & Wisdom Puzzles, Buddhist Institute of Cambodia');
  UPDATE public.entries SET status = 'published' WHERE owner = my_user_id;
END $$;
