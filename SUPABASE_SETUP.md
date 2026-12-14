# ALS member database setup

This repository is prepared for Supabase-backed member registration and alliance statistics.

## What is included
- `supabase/schema.sql`: database tables, row-level security, member history, officer roles and private verification evidence storage.
- `members/index.html`: member registration / profile page (requires the public Supabase project URL and anon key).
- `members/config.js`: browser-safe public configuration placeholders. The anon key is designed to be public; database safety comes from RLS. NEVER put a service-role key here.

## One-time external setup still required
A Supabase project must exist under the user's account. GitHub/Netlify cannot create or authorize that project on the user's behalf.

1. Create a free Supabase project.
2. Open SQL Editor and run `supabase/schema.sql`.
3. In Project Settings → API, copy Project URL and anon/public key.
4. Put those two public values in `members/config.js`.
5. Enable Email authentication. Disable public role assignment; the initial R4/R5 roles must be assigned by the project owner using the SQL editor.
6. Add R4/R5 auth user UUIDs to `public.user_roles` using the commented SQL example in the schema.

## Security model
- Public visitors cannot read the database.
- Authenticated users can submit their own pending profile and stats.
- Approved profiles are visible to authenticated members.
- Only R4/R5 roles can approve profiles and administer records.
- Verification screenshots are stored in a private bucket.
- Never expose a Supabase service-role key in browser code or GitHub.

The current member page clearly indicates when configuration is missing; it does not pretend submissions are being saved.
