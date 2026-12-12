# Us, 2027 · Studio

The private admin site for the New Year app. Upload photos, edit the quiz, write the letter and change settings. The phone app downloads everything from Supabase when it opens.

**Stack:** Vite 8, React 19, TypeScript, Bootstrap 5.3 (Sass-themed in the app's palette), Supabase (Postgres with RLS, Storage, Edge Function `gift`).

## Run it

```bash
npm install
cp .env.example .env.local   # already done; contains the project URL + publishable key
npm run dev                  # http://localhost:5173
```

Open it on your phone on the same Wi-Fi with `npm run dev -- --host`. The layout switches to a bottom tab bar on small screens.

## First time

1. Open the site. On the very first visit it asks you to **choose the admin username and password** (8+ characters). That creates the one and only admin account and signs you in.
2. From then on the screen is a normal **username + password** sign-in. No email is involved: the username is stored as `<username>@studio.example.com`, a reserved domain that never receives mail, so **there is no password reset by email**. Keep the password safe. If you lose it, reset it in Supabase Dashboard → Authentication → Users.
3. Supabase Dashboard → Authentication → Sign In / Providers → turn **off** “Allow new users to sign up”. The admin account is created by the `studio-owner` function, which keeps working with sign-ups off and refuses once an admin exists.

## What lives where

| Page | Edits | Table / storage |
|------|-------|-----------------|
| Overview | Checklist of what's still missing | (read-only) |
| Photos | Upload (resized to 1600px WebP in the browser, date read from EXIF), title, caption, place, date, hero, scratch, replace, delete | `memories`, `gift/photos/*` |
| Quiz | Questions, 2–4 answers, correct answer, reward photo, order | `quiz_questions` |
| Words | Letter + signature, your wishes for the jar, 12 month headlines | `settings`, `his_wishes`, `month_headlines` |
| Settings | Names, secret date + hint, fireworks mode, countdown, song | `settings`, `gift/audio/*` |

Every change bumps `settings.content_version`. The phone checks it on launch and downloads again only when it changed.

## Security model

- The browser only ever holds the **publishable** key. Every table has RLS: only the user in `gift_admins` can read or write.
- The storage bucket `gift` is private. The site and the phone see files only through short-lived signed URLs.
- The phone never signs in. It calls the `gift` edge function with the secret date; wrong dates are logged and rate-limited (8 per 15 min).

## Live site

**https://us-2027-studio.vercel.app** (Vercel project `us-2027-studio`).

It was deployed from these source files through the Vercel MCP, with `.env.production` holding the Supabase URL and publishable key (both safe to be public). To redeploy after changes, ask Claude to deploy again, or run `npx vercel login` once and then `npx vercel deploy --prod` from this folder.
