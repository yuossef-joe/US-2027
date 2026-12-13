# Us, 2027

A private New Year's app for two. It has six chapters, uses your photos, counts down to midnight, and at 00:00 sets off fireworks made of your pictures that come together into a heart.

## 0. Content now comes from Supabase

Photos, quiz, letter, wishes, headlines, names, the secret date and the song are edited in the **Studio** website (`../us_2027_admin`, run `npm run dev`). The app:

- on first opening sends the typed date to the `gift` edge function; if it's right, downloads everything (progress shown on the lock screen) and keeps it in app storage, so midnight works offline;
- on every later launch quietly checks for a newer version and downloads only what changed;
- needs internet only for that very first opening.

`assets/data/memories.json` is now just a stand-in (and what the tests use). Build with `--dart-define=GIFT_REMOTE=false` to use only the bundled content, as before.

## 1. Make it yours (bundled-only builds)

### Photos
```bash
python tools/prepare_photos.py "C:/path/to/our 2026 photos"
```
This script:
- resizes every JPG/PNG/WebP to 1600px WebP
- names each file by the date it was taken
- removes the placeholder photos
- adds an entry for each photo to `assets/data/memories.json`

If your photos are HEIC (iPhone format), convert them to JPG first.

### Words: `assets/data/memories.json`
| Field | What to write |
|-------|---------------|
| `herName` / `hisName` | Shown on the lock screen, at midnight, under the letter and on the poster |
| `unlockDate` | `YYYY-MM-DD`. She types it as DD/MM/YYYY **every time she opens the app**; her chapter progress is kept, so she continues where she left off |
| `unlockHint` | A clue for the date, e.g. "The day it all began" |
| `memories[].title` | A short polaroid caption (under 6 words works best) |
| `memories[].caption` | One line in your voice: an inside joke, not a description of the photo |
| `memories[].hero` | `true` on your 8–12 favourites. These become the fireworks, the countdown background and the poster |
| `memories[].scratch` | `true` on 2–4 photos to hide under gold foil ("Guess where this was?") |
| `monthHeadlines` | One line per month (`"3": "March — …"`) |
| `quiz` | Questions with `answer` = the index of the correct option (counting from 0) and a `rewardPhoto` file name |
| `hisWishes` | Your 3 wishes for 2027, already in the jar when she opens it |
| `letter` | Your letter. Use `\n\n` between paragraphs |
| `signature` | e.g. "Forever yours" |

### Music (optional)
Put an MP3 at `assets/audio/our_song.mp3` and set `"song": "assets/audio/our_song.mp3"`. It fades in after she unlocks the app, gets louder in the last minute before midnight, and has a mute button.

### When do the fireworks happen?
Set `"midnight"` in `memories.json`:

| Value | What happens |
|-------|--------------|
| `"afterChapters"` (current) | She unlocks with your date, goes through Chapters I–IV, and when she taps **Chapter V: Countdown** after the wish jar, a `countdownSeconds` countdown (default 20) starts, followed by the fireworks, the heart, the letter and the keepsake. This works on any day. |
| `"realTime"` | The countdown and fireworks only open on the real Dec 31 / Jan 1. |

In story mode, the moment she started the countdown is saved. If she reopens the app later, it goes straight to the heart, then the keepsake.

## 2. Rehearse any moment
The app checks the phone's clock. To jump to any time while testing:
```bash
flutter run --dart-define=FAKE_NOW=2026-12-20T18:00:00   # teaser: chapters I–IV
flutter run --dart-define=FAKE_NOW=2026-12-31T23:59:30   # last 30 seconds → midnight
flutter run --dart-define=FAKE_NOW=2027-01-01T09:00:00   # morning after
```
To start over as if it's the first time, clear the app's data on the phone (Settings → Apps → Us ✨ → Storage → Clear data).

## 3. Put it on her phone (Android)
```bash
flutter build apk --release --split-per-abi
```
Send her `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk`, which is about 20 MB and works on almost every modern phone. When she opens it, Android will ask her to allow installs from that source.

> **Never** build with `FAKE_NOW` for the copy she gets.

## How it flows
| When | What she can open |
|------|-------------------|
| Before Dec 31 | Lock → I Sky → II Story → III Quiz → IV Wish Jar → "Not yet, my love" with a days countdown |
| Dec 31 | V Countdown (the phone vibrates on each of the last 10 seconds) |
| From 00:00 Jan 1 | VI Midnight (photo fireworks → heart mosaic → letter) → ✦ Keepsake poster saved to her gallery |
| Jan 1, 2028 | The wish jar opens: tap a star to read the wish |

## Dev notes
- Flutter 3.47 / `material_ui`, Riverpod 3, GoRouter 18. Time-based access rules are in `routeGuard` in `lib/app/router.dart`.
- Fireworks are a particle system drawn with one `drawAtlas` call per frame from a texture built out of her photos (`lib/features/midnight/`).
- `android/gradle.properties` sets `kotlin.incremental=false` because the project is on D: and the pub cache is on C:, and Kotlin's incremental caches break across drives.
- `flutter test` covers the time gates, the content file (every listed photo must exist), the unlock flow and the midnight handover.
