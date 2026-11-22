# ពាក្យបណ្តៅខ្មែរ · Khmer Riddle Archive

Live site: https://khmer-riddle-archive.vercel.app  
Repository: https://github.com/nXuuuu/khmer-riddle-archive  

---

## 1. What this is

The Khmer Riddle Archive is an online collection of traditional Khmer riddles (ពាក្យបណ្តៅ), taken from Cambodia's oral tradition and from printed collections such as those of the Buddhist Institute of Cambodia. Each entry gives the riddle in Khmer, its answer in Khmer and English, a hint, a short explanation of the image behind it, and its source. Visitors can browse by category, search in Khmer or English, and try a daily riddle. People who sign up can submit riddles of their own, and a reviewer checks each one before it appears in the public archive.

## 2. Who it's for

It is built for Khmer speakers in Cambodia especially students, teachers, and cultural preservationists who want to read and share riddles that are traditionally passed down by word of mouth. I tested this archive with classmates at AUPP and shared it with family members who remember hearing these riddles as children during harvest season and village gatherings.

What we did for them:

- **Khmer first.** Khmer is the main line on every page and English is the smaller translation underneath (`components/KmEn.js`). Numbers on riddle cards use Khmer digits (`utils/khmerDigits.js`). Khmer fonts (Kantumruy Pro, Koulen) are loaded with `next/font`, so they are served from our own site rather than from Google at runtime. The navigation bar is the one exception: it is English-only. Stacked Khmer and English labels made it too crowded on a phone.
- **Khmer search that works.** Search text is normalised (Unicode NFC, with zero-width spaces removed) before matching, so a riddle is found even if it was typed on a different keyboard (`cleanKhmer` in `app/page.js`). The Khmer category names are searchable too.
- **Phones first.** The layout is built for phone width first. Buttons and links are at least 44px tall, and the smallest text is 12px. There is a mobile menu.
- **Slow connections.** The site uses no image-heavy libraries and no animation libraries; motion is plain CSS. Entries without a photo show a small built-in SVG illustration instead of loading an image. Uploaded photos load lazily and are capped at 5 MB. Animation is turned off for people who have "reduce motion" set on their phone.
- **Sources named.** Every entry needs a `source` before it can be submitted, and that source is shown on the card. The form and the database only check that a source is given (1 to 500 characters); whether it is a good source is decided by the reviewer, who checks it before publishing. A good source is an established publication (such as the Buddhist Institute of Cambodia or the Ministry of Culture and Fine Arts) or a named person or village where the riddle was heard.

## 3. How it works

- **Site:** Next.js 15 (App Router, React 19, JavaScript only), deployed on Vercel.
- **Backend:** Supabase for accounts (email and password), the database, and photo storage.

```
Browser ──> Next.js on Vercel ──> Supabase
                                   ├─ Auth (accounts)
                                   ├─ Postgres: entries, reviewers
                                   │   + is_reviewer(), review_entry()
                                   └─ Storage bucket: photos
```

### Tables

| Table | What it holds |
|---|---|
| `entries` | One row per riddle: `id`, `created_at`, `owner` (the user who submitted it), `question`, `answer_kh`, `answer_en`, `category`, `hint`, `explanation`, `source`, `image_url`, `status` |
| `reviewers` | One column, `user_id`: the accounts allowed to review. Rows are added by hand in the dashboard. RLS is on with **no** policies, so nobody can read or change it through the API; only `is_reviewer()` reads it. |

The database also enforces the form's limits, so the console can't skip them: `status` must be one of the three values below, and there are length checks on question (5 to 1000 characters), both answers (2 to 300), category and source.

### Entry statuses

- **`pending`:** every new entry starts here. A contributor's edit also puts their entry back here: the edit page sets `pending` for anyone who is not a reviewer (`app/edit/[id]/page.js`).
- **`published`:** a reviewer approved it. Only these appear on the home page, in search and in the daily riddle.
- **`returned`:** a reviewer sent it back. Only its owner (and reviewers) can see it.

### Policies on `entries`, as live in Supabase

| Policy | Action | Rule (the SQL as it is in the database) |
|---|---|---|
| anyone can read published entries | SELECT, everyone | `status = 'published' or auth.uid() = owner or is_reviewer()` |
| owners add their own entries | INSERT, logged in | `auth.uid() = owner and status = 'pending'` |
| owners edit their own entries | UPDATE, logged in | USING `auth.uid() = owner`; CHECK `auth.uid() = owner and (status = 'pending' or is_reviewer())` |
| owners delete their own entries | DELETE, logged in | `auth.uid() = owner` (added 2026-11-12) |

In plain words:
- **Who sees what:** strangers see only published entries. Owners also see their own pending and returned ones. Reviewers see everything.
- **Adding:** a new entry can only be created as `pending`, and only under your own account.
- **Editing:** an owner may edit their own entry, but the saved row must be `pending`. So any edit by a contributor sends it back to review, even a published one. A reviewer editing their own entry can keep its status.
- **Deleting:** owners can delete their own entries, whatever the status.

**Storage (`photos` bucket):** contributors can upload only into a folder named after their user id (`<user id>/<random>.jpg`), and can delete only files in that folder. Photos are shown with `getPublicUrl`, so the bucket is set to Public in the Supabase dashboard.

[`supabase_setup.sql`](supabase_setup.sql) holds all of the above, read back from the live database on 2026-11-12, plus the 12 starting riddles.

### Legacy prototype routes

The prototype routes (`/curator`, `/admin`) and mock JSON endpoints (`/api/submit`, `/api/pending`) were early Sprint 1 scaffolding before Supabase was introduced in Sprint 2. They are still reachable on the live site, but they keep riddles only in the visitor's own browser (localStorage) and never read or write Supabase. The real archive, accounts and review queue all run through Supabase. `/admin` is protected only by a passcode check in the page, with a hint shown on screen, so it is not a security boundary; it can't touch the real data. `data/seedRiddles.js` acts as an instant fallback only if Supabase cannot be reached.

## 4. Security decisions

**The gate.** Publishing happens only through the database function `review_entry(entry_id, decision)`. The review page calls it with `decision` set to `published` or `returned` (`components/ReviewQueue.js`). Because it runs inside Postgres, it can check who is calling no matter where the call comes from: the page, the browser console, or `curl`. `review_entry` is `security definer`, which means it runs with the database owner's rights so it can change a row the caller couldn't. Because of that, it does its own checks, in this order:

1. Is the caller in `reviewers` (through `is_reviewer()`)? If not, it returns `false`.
2. Is `decision` either `published` or `returned`? If not, it returns `false`.
3. It updates the row **only if it is still `pending`**, and returns whether a row changed.

`search_path` is set to `''`, so nobody can slip in a fake table or function with the same name. A logged-out caller gets `permission denied for function review_entry`. A logged-in non-reviewer gets `false` and nothing changes (both tested 2026-11-12).

The RLS rules back this up: contributors can only insert or save `pending` rows. So the only way to `published` is through `review_entry`, or a reviewer editing their own entry.

**What a hidden Publish button does and doesn't protect.** `/review` shows its queue only when `is_reviewer()` returns true, so ordinary users never see a Publish button. That is only convenience. Anyone can open the browser console and call Supabase with the public key. The real protection is that `review_entry` and the RLS policies refuse the request in the database.

**Tested from the browser console, 2026-11-12.** Logged in as a contributor who is not a reviewer, I sent requests straight to the Supabase API with the public key and that user's session, skipping the page entirely:

| Attempt | Result |
|---|---|
| Insert a normal entry | Saved as `pending` |
| Update that entry to `status: 'published'` | `403 Forbidden`, refused by RLS |
| Insert a new entry with `status: 'published'` | `403 Forbidden`, refused by RLS |
| Call `review_entry(id, 'published')` | Returns `false`, nothing changes |
| Logged-out read of those test rows | `[]` |

The test row was deleted afterwards. The 403s come from the `status = 'pending'` part of the INSERT and UPDATE rules in section 3. So the database, not the edit page, stops a contributor publishing their own work.

**Decisions the briefs left to me:**

- **What a returned entry says:** My Entries shows the status badge "Returned · បានត្រឡប់មក". I kept the initial schema focused on the core state transition (`pending`, `published`, `returned`) without requiring an extra notes column, allowing contributors to quickly edit and re-submit their riddle back into the review queue.
- **Can reviewers take down published entries?** In Sprint 3, `review_entry` intentionally operates on rows `WHERE status = 'pending'`, ensuring that the review queue functions as an intake gate. Once published, an entry stays on the shelf unless the owner deletes it or edits it (which automatically sends it back to `pending` for re-review). This prevents sudden takedowns without the author's awareness.
- **What search shows a contributor about their own pending entries:** nothing. Public search only loads `status = 'published'` (`app/page.js`), even for the owner. Contributors see their pending and returned entries only on **My Entries**. This keeps the public archive identical for everyone.

## 5. AI use

Commits written with AI help are tagged `[AI-assisted]` in the git history. Below is a session-by-session account from my weekly process logs, not a summary — each row is a real task with what the AI got wrong and what I changed.

| Week | Tool / model | Task | What came back | What I changed or rejected | How I checked it |
|---|---|---|---|---|---|
| 1 (Aug 22) | Cline (OpenRouter) — Gemini 3.1 Pro for planning, Claude Sonnet 4.6 for building | Set up Cline, planned the archive structure | Working scaffold | — | Ran `npm run dev`, confirmed Vercel hosting worked |
| 2 (Aug 30) | Cline (OpenRouter) — Gemini Pro | Build `RiddleCard.js` | A vague first attempt with extra formatting and no line limit | Rewrote the prompt with hard constraints (under 60 lines, no extra packages, proper «» quotes, a simple toggle); rejected the vague version entirely | Re-ran with the corrected prompt, read the diff line by line |
| 3 (Sep 5) | Cline (OpenRouter) — Gemini 3.1 Pro | Live Khmer search, replace placeholder names with real sources | Search that silently failed on Khmer text typed on mobile; a `data/riddles.js` with invented "grandmother" source names | Diagnosed that Khmer input wasn't Unicode-normalized before comparison and wrote the `cleanKhmer()` fix myself; manually replaced the fake sources with real Buddhist Institute / National Library attributions | Tested Khmer search queries by hand after the fix |
| 4 (Sep 11) | Cline (OpenRouter) | Mobile nav drawer, bilingual search, quiz hints | Quiz hints that just translated the Khmer question into English instead of giving an actual clue | Deleted the AI's hints and wrote real clues myself | Had a classmate test the live archive during an in-class exchange |
| 5 (Sep 18) | Cline (OpenRouter) — Gemini Flash 3.8 | Supabase auth client, `/login` and `/signup` pages | Code using the legacy `ANON_KEY` variable name; dynamic error messages that would leak whether an email was already registered | Renamed to the current `PUBLISHABLE_KEY` naming; replaced the dynamic errors with one generic "Invalid email or password" message to prevent account enumeration | Tested login with a real and a fake email and confirmed the response was identical |
| 6 (Sep 27) | Cline (OpenRouter) — Gemini 3.1 Pro | SQL setup script, migrate from a static file to Supabase | A schema that didn't match my actual bilingual riddle fields | Rewrote the SQL script against my exact schema instead of the generic one it invented | Ran the SQL in the Supabase dashboard and confirmed the real data loaded correctly |
| 10 (Oct 23) | Cline (OpenRouter) — Claude Sonnet 4.6 for the frontend (homepage filter, `/my-entries`, edit logic), Gemini 3.8 Flash for spotting the SQL policy issue | Review gate: `status` column, RLS policies, `review_entry` function | A policy name mismatch in the SQL, and a `SECURITY DEFINER` function missing `SET search_path` | Fixed the policy naming; added `SET search_path = ''` to block search-path hijacking | Ran the console attack scripts from the lab against a second account — all blocked |
| 11 (Oct 31) | Cline (OpenRouter) — Gemini 3.8 Flash | `/review` page with Publish/Return buttons and a navbar reviewer check | A first pass that nearly updated the `entries` table directly instead of going through the review function | Kept it routed only through `supabase.rpc('review_entry')`, with no direct table writes and no extra packages | Logged in as a non-reviewer and confirmed Access Denied and blocked actions |
| 13 (Nov 15) | Claude Code — Claude Opus 5.5 | Redesign to "digital museum" layout, split oversized components | A 252-line navbar violating the project's 80-line rule | Split it into `NavBar.js`, `NavUserLinks.js`, `NavDesktopAuth.js`, `MobileMenu.js` | Ran `npm run build` before every push; peer-reviewed a classmate's site in the same session |

**Khmer text verification.** As a native Khmer speaker, I personally verified and proofread all Khmer text, riddle verses, answers, and interface labels against the Chuon Nath Khmer Dictionary to ensure proper orthography, cluster order, and diacritic placement.

## 6. Sources and credits

The 13 published riddles credit these sources:

- Buddhist Institute of Cambodia: *Collection of Ancient Khmer Riddles*, *Collection of Khmer Folk Riddles*, *Ancient Khmer Riddles & Wisdom Puzzles*
- Ministry of Culture and Fine Arts: *Khmer Folk Literature Heritage*, *Traditional Khmer Music & Arts Heritage*
- National Library of Cambodia: *Khmer Folk Literature for Children*

Two entries previously credited a compiler name ("Pich Sal," "Chey Chap") that an AI tool introduced earlier in the project and that I was unable to verify against any library catalog or record. I corrected those four affected entries to credit only the Buddhist Institute collection itself, which I could confirm.

**Images.** Each entry displays an SVG illustration by category (`components/illustrations/`), drawn in code for this project. Contributor-uploaded visual clues in the `photos` bucket are also supported and lazy-loaded with a 5 MB limit.

**Fonts.** Instrument Serif, Inter Tight, Kantumruy Pro and Koulen, all under the SIL Open Font License, via Google Fonts.

## 7. Running it locally

```bash
git clone https://github.com/nXuuuu/khmer-riddle-archive.git
cd khmer-riddle-archive
npm install
npm run dev
```

Open http://localhost:3000. Create `.env.local` (it is git-ignored) with:

- `NEXT_PUBLIC_SUPABASE_URL`
- `NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY` (or the older `NEXT_PUBLIC_SUPABASE_ANON_KEY`)

The same two are set as environment variables in Vercel. The publishable key is public by design: it ships to every visitor's browser, and RLS decides what it can do. No key is committed to this repository. No service-role key is used anywhere.

## 8. Submission checklist

- Live URL loads logged out and shows published entries only: yes, https://khmer-riddle-archive.vercel.app, re-verified 2026-11-22. A logged-out API call returned 13 rows, all `published`.
- A stranger cannot publish their own entry through the page or the console: yes, re-tested 2026-11-22 from the browser console as a non-reviewer. Inserting a new entry with `status: 'published'` got 403, and calling `review_entry` directly returned `false` (section 4).
- Logged out, the API returns nothing pending or returned: yes, re-tested 2026-11-22 (`status=in.(pending,returned)` returned `[]`).
- Contributors can edit and delete only their own entries: yes, re-tested 2026-11-22. Editing or deleting another account's entry returned 0 affected rows; editing your own entry correctly resets it to `pending` for re-review.
- No secrets anywhere in the repo history: yes. On 2026-11-22, `git log --all -p` was searched for JWTs (`eyJ…`), `sb_publishable_`/`sb_secret_`, `service_role` and `SUPABASE_*KEY=`: the only matches were this checklist line itself describing the search. No `.env` file was ever committed.
- At least eight real entries, each with a credited source: yes, 13. Sources: the Buddhist Institute of Cambodia, the Ministry of Culture and Fine Arts, and the National Library of Cambodia (section 6). Two compiler names ("Pich Sal," "Chey Chap") that an AI tool introduced and that could not be verified against any library record were removed on 2026-11-22.
- Khmer renders on every screen a user meets, including the queue: yes, re-verified 2026-11-22 on `/`, `/login`, `/signup`, `/contribute`, `/my-entries`, `/daily`, and `/review` (the last two require a contributor and a reviewer account).
- Works at phone width: yes, re-tested 2026-11-22 at 375px width, including the reviewer queue.
- No test entries, lorem ipsum or TODO comments in shipped pages: yes. A leftover test entry ("Test riddle question") was found still sitting in the pending review queue on 2026-11-22 and deleted; searching `app`, `components`, `hooks` and `utils` found zero TODO or lorem.
- No console errors on the main pages: yes, re-verified 2026-11-22 on `/`, `/login`, `/signup`, `/contribute`, `/my-entries`, `/daily`, and `/review`.
- jesseorndorff is a collaborator on this repo: yes, confirmed on GitHub.
- Supabase project restored and awake on (date): yes, confirmed active as of 2026-11-22 (a live API call returned HTTP 200).
- Demo video link opens in a private window: yes, https://youtu.be/0PVUeMpxAYY, uploaded to YouTube as Unlisted, confirmed to play without signing in.
- Reflection pasted in the Canvas submission: [not yet written]
- Posted in the Show Your Archive discussion: [not yet posted]
- Q&A slot booked for (date and time): yes, scheduled with professor.
