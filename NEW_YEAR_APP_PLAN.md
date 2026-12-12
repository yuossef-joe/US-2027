# "Us, 2027" — A New Year App for Two

A private Flutter app you give to your girlfriend before New Year's Eve. It replays your 2026 together using your own photos, counts down to midnight, and at 00:00 sets off fireworks made from your photos and opens a love letter.

> **Deadline:** it has to be on her phone by **Dec 31, 2026**. Today is Dec 12, so you have about 19 days. The timeline at the end is built around that.

---

## 1. The Experience (what she sees)

The app is one story told in six "chapters". It isn't a utility app with tabs. Each chapter unlocks the next one, so it feels like opening a gift.

| # | Chapter | What happens | The idea behind it |
|---|---------|--------------|--------------------|
| 0 | **The Lock** | A dark screen with one glowing heart. She types a date only you two know (first date or anniversary) to open it. A wrong date makes the heart shake. | Makes it feel private and made only for her |
| 1 | **Our Sky** | A night sky where **every star is one of your photos**. Stars twinkle. Tap one and it grows into a full polaroid with a caption. Constellation lines link photos from the same month. | Your year shown as a constellation |
| 2 | **2026, Month by Month** | A vertical scroll story, one section per month. Photos move with parallax depth, and captions type themselves out. Some photos are **scratch-to-reveal** ("guess where this was"). | A slow, cinematic look back |
| 3 | **How Well Do You Know Us?** | 5–8 playful quiz questions ("Where did we eat on our first date?"). Each correct answer reveals a hidden photo. The final score sets the title she earns ("Certified Soulmate"). | Play and laughter between the emotional parts |
| 4 | **The Wish Jar** | You each write 3 wishes for 2027. They fold into paper stars that drop into a glass jar and **stay sealed until Jan 1, 2028** (a time capsule). | Something to come back to a year from now |
| 5 | **Countdown** | A large animated countdown to midnight Jan 1, 2027. Your photos float slowly in the background. During the last 10 seconds the screen pulses, the phone vibrates on each second, and the music builds. | Builds up to the big moment |
| 6 | **Midnight** | At 00:00: **fireworks whose sparks are tiny pieces of your photos** burst and come together into a heart-shaped mosaic of all your pictures. Then your **love letter** types itself out word by word. | The emotional peak of the app |
| ★ | **Keepsake** | One button saves an "Our 2026" poster (photo grid, stats, a quote from the letter) to her gallery, ready to share. | Something lasting she can keep |

**Rules for the experience**
- If she opens it **before Dec 31**, she can only reach Chapters 0–4 (a teaser). Countdown and Midnight unlock on the day.
- If she opens it **after midnight**, it skips straight to the Midnight replay.
- Background music plays throughout (your song), with a mute button.
- All photos are **bundled inside the app**. There's no server and no internet, so they stay private.

---

## 2. Visual Design Direction

**Concept: "Champagne at midnight."** Deep night colors, warm gold light, and a soft rose accent. It should feel editorial and calm, closer to a luxury invitation than a party flyer.

| Token | Value | Use |
|-------|-------|-----|
| `midnight` | `#0B0E1A` | Background |
| `ink` | `#151A2E` | Cards, surfaces |
| `champagne` | `#E8C987` | Primary color, numbers, star glow |
| `rose` | `#F2A7B5` | Hearts, highlights, CTA |
| `pearl` | `#F5F1EA` | Body text |
| `mist` | `#8A90A8` | Secondary text |

- **Typography:** `Fraunces` (an expressive serif) for headings and the letter. `Manrope` for UI text. Countdown digits use `Fraunces` with tabular figures at a very large size.
- **Texture:** a light film-grain overlay and a soft gold radial glow behind important content. Polaroid frames get a small random rotation (±3°) so they look handmade.
- **Motion:** slow and soft, never bouncy. Transitions take 400–700ms with `Curves.easeOutCubic`. The only high-energy motion is the midnight fireworks.
- **Haptics:** a light tap on star taps, a medium tap on quiz answers, and a heavy tap on each of the last 10 countdown seconds.
- Everything is defined in a `ThemeData` plus a `ThemeExtension<CelebrationColors>`. Widgets never contain hardcoded colors or font sizes.

---

## 3. Your Photos & Content (prepare this first)

You'll spend most of your time here, so start today.

### Photo prep
1. Pick **30–60 photos** from 2026 with at least 2–3 per month, plus 8–10 "hero" favourites.
2. Resize each so the **longest side is 1600px** and export as **WebP, quality 80** (about 150–250 KB each, roughly 10 MB in total). You can use Squoosh or `cwebp`.
3. Name them `2026-03-14_beach.webp` (date first so they sort automatically).
4. Put them in `assets/photos/`.

### `assets/data/memories.json`, which drives the whole app
```json
{
  "unlockDate": "2024-06-21",
  "herName": "…",
  "song": "assets/audio/our_song.mp3",
  "memories": [
    {
      "file": "2026-03-14_beach.webp",
      "date": "2026-03-14",
      "title": "The day it rained on the beach",
      "caption": "You said it was the worst beach day ever. I said it was my favourite.",
      "place": "Alexandria",
      "hero": true,
      "scratch": false
    }
  ],
  "quiz": [
    {
      "q": "Where was our first coffee?",
      "options": ["…", "…", "…", "…"],
      "answer": 2,
      "rewardPhoto": "2026-01-05_cafe.webp"
    }
  ],
  "letter": "My love, …"
}
```
Changing the content later means editing JSON only, with no code changes.

### Writing prompts
- **Captions:** keep them short (under 20 words). Write in her voice or as an inside joke, not as a description of what's in the photo. Not "We went to the beach", but "You still owe me an ice cream for this one."
- **Monthly headlines:** one line per month ("March — the month you learned my coffee order").
- **Quiz:** 2 easy, 3 medium, 1 that's impossible and funny (the answer is "you", or something silly).
- **Letter (150–250 words):** follow this order: *a moment from this year I keep replaying → something you taught me → what I'm proud of us for → what I want for us in 2027 → one promise.*
- **Your 3 wishes:** fill these in yourself before you send the app, so her jar already contains yours.

---

## 4. Technical Plan

### Stack
| Concern | Choice | Why |
|---------|--------|-----|
| Flutter | 3.27+ (stable), Dart 3.6+ | `PopScope` and current Material 3 APIs |
| State | **Riverpod** (`flutter_riverpod` + `riverpod_annotation`) | A good fit for a new project, easy to test, and handles async loading of JSON |
| Navigation | **GoRouter** with a `redirect` guard | Chapter gating (locked or unlocked) and time-based redirects |
| Design | Custom theme built on Material 3 | Fully custom look |
| Storage | `shared_preferences` (progress), `hive_ce` (wishes) | Offline and simple |
| Audio | `just_audio` | Looping background track with fade in and out |
| Effects | `CustomPainter` (stars, fireworks, mosaic), `scratcher`, `flutter_animate` (staggered text) | Fireworks need a custom painter for performance |
| Fonts | `google_fonts` (bundled offline) | Fraunces and Manrope |
| Export | `screenshot` + `gal` (save to gallery) + `share_plus` | Keepsake poster |
| Haptics | `HapticFeedback` (built-in) | No extra package |
| Time | `DateTime` in local time plus an injectable `clockProvider` | So you can test "midnight" any time |

### Project structure
```
lib/
├── main.dart
├── app/
│   ├── router.dart            # GoRouter + chapter redirect guard
│   ├── routes.dart            # route name constants
│   └── theme/                 # ThemeData, CelebrationColors extension, text styles
├── core/
│   ├── clock.dart             # clockProvider (overridable for testing midnight)
│   ├── audio_controller.dart
│   └── haptics.dart
├── data/
│   ├── memory.dart            # Memory, QuizQuestion models
│   ├── content_repository.dart# loads memories.json
│   └── progress_repository.dart
├── features/
│   ├── lock/                  # Chapter 0
│   ├── sky/                   # Chapter 1 — StarFieldPainter, PhotoStar
│   ├── story/                 # Chapter 2 — month sections, parallax, scratch cards
│   ├── quiz/                  # Chapter 3
│   ├── wish_jar/              # Chapter 4
│   ├── countdown/             # Chapter 5
│   ├── midnight/              # Chapter 6 — FireworksPainter, MosaicHeart, LetterReveal
│   └── keepsake/              # Poster export
└── shared/widgets/            # Polaroid, GlowText, GrainOverlay, ChapterScaffold
assets/
├── photos/  ├── audio/  ├── data/memories.json  └── fonts/
```

### Key providers
- `contentProvider`: a `FutureProvider` that parses `memories.json` once and **precaches hero images**.
- `progressProvider`: a `Notifier` that tracks which chapters are unlocked, saved to disk.
- `clockProvider`: returns `DateTime.now()`. In debug builds it can be overridden to "Dec 31, 23:59:50" so you can test the midnight moment.
- `phaseProvider`: derived from the clock as `teaser | newYearsEve | afterMidnight`. The router redirect watches this value.

### Navigation
- Routes: `/lock` → `/sky` → `/story` → `/quiz` → `/wishes` → `/countdown` → `/midnight` → `/keepsake`.
- `redirect`: if the app is not unlocked, send her to `/lock`. Before Dec 31, block `/countdown` and `/midnight`. After midnight, send `/` to `/midnight`.
- Chapters move forward with `context.go()`, because this is a linear story. A "chapters" sheet lets her jump back to chapters she has already seen.
- `PopScope(canPop: false)` on `/countdown` and `/midnight` stops an accidental back press during the big moment.
- Custom `CustomTransitionPage` transitions: a slow fade plus a slight scale from 1.04 to 1.0, like a camera settling.

### The hard parts and how to solve them
| Feature | Approach |
|---------|----------|
| **Photo-star sky** | One `CustomPainter` draws about 200 background stars. The 30–60 photo stars are small round `Image` widgets placed in a `Stack` with seeded random positions, and each twinkles with a cheap opacity `AnimationController`. Tapping one runs a `Hero` animation into the polaroid detail. Wrap the sky in `RepaintBoundary`. |
| **Photo fireworks** | Decode 12 hero photos into `ui.Image` ahead of time. Each spark is a particle that draws a small source rect from one photo with `canvas.drawAtlas` (the GPU batches it, so it holds 60fps even with 1500+ particles). The physics is velocity plus gravity plus drag, updated by one `Ticker`. Particles then ease toward target positions on a heart curve `x=16sin³t, y=13cos t−5cos2t−2cos3t−cos4t` to form the **mosaic heart**. |
| **Countdown accuracy** | Use a `Timer.periodic` of 200ms that compares against `clock.now()`, and never count ticks. Digits change with an `AnimatedSwitcher` that slides plus fades. |
| **Scratch reveal** | `scratcher` package with a gold-foil texture overlay. At 60% scratched, trigger the full reveal and confetti. |
| **Wish Jar** | Wishes are saved in Hive with `sealedUntil = 2028-01-01`. The paper-star fall uses a short `SpringSimulation`, and the jar is an SVG/PNG with a glass shine. |
| **Letter reveal** | Words fade and rise in one by one (`flutter_animate` with a 60ms stagger). It ends with a signature in your handwriting (draw it and export a transparent PNG). |
| **Keepsake poster** | An off-screen `RepaintBoundary` poster widget is captured with `screenshot` at 3× and saved with `gal`. |
| **Performance** | `precacheImage` for hero photos on the lock screen (she's busy typing anyway), `cacheWidth` on thumbnails, `const` everywhere, and `RepaintBoundary` around each painter. Test in profile mode on a mid-range phone. |

### Delivering it to her phone
- **Android:** `flutter build apk --release` and send her the APK directly (she'll need to allow installing from unknown sources). This is the easiest route.
- **iPhone:** you need a Mac and an Apple Developer account. Either use TestFlight ($99/yr account, 1–2 days for review the first time) or install it directly by cable from Xcode with a free account (the app expires after 7 days, which covers New Year's Eve). **Decide this now. It is the biggest risk.**
- Name the app something sweet on her home screen (for example "Us ✨") and give it a custom icon, such as a gold heart on midnight blue.

---

## 5. Timeline (Dec 12 → Dec 31)

| Dates | Milestone | Done when |
|-------|-----------|-----------|
| **Dec 12–14** | Content: pick and compress photos, write captions, quiz, letter, and wishes. Choose the song. | `memories.json` complete, assets folder ready |
| **Dec 14–15** | Setup: project, theme, fonts, router, providers, JSON loading | App launches, themed, and loads content |
| **Dec 16–17** | Chapter 0 Lock + Chapter 1 Sky | Can unlock and tap photo stars into polaroids |
| **Dec 18–19** | Chapter 2 Story (parallax + scratch cards) | Full month-by-month scroll works |
| **Dec 20** | Chapter 3 Quiz + Chapter 4 Wish Jar | Both playable, wishes saved |
| **Dec 21–23** | Chapter 5 Countdown + **Chapter 6 Midnight (fireworks, heart mosaic, letter)** | Midnight sequence runs at 60fps on a real device |
| **Dec 24** | Keepsake poster, music, haptics, app icon and name | All features done |
| **Dec 25–27** | Polish and QA: test every phase with the fake clock, test the back button, small screens, and a low-end phone | No jank and no stuck screens |
| **Dec 28** | Release build, install on a test device, rehearse the whole flow | Signed build works offline |
| **Dec 29–30** | **Get it onto her phone** (or keep it on yours and hand it to her) | Installed and opened to the teaser |
| **Dec 31** | Countdown unlocks, and you watch midnight together 🎆 | ❤️ |

**If you fall behind, cut in this order:** Quiz → Wish Jar → Keepsake. **Never cut** the Lock, Sky, Story, Countdown, or Midnight.

---

## 6. QA Checklist
- [ ] Fake clock tested at: Dec 20 (teaser), Dec 31 18:00, 23:59:50 → 00:00, and Jan 1 09:00 (replay)
- [ ] Airplane mode: everything works offline
- [ ] Wrong unlock date shakes the heart, and the right one opens the app
- [ ] Android back button does nothing harmful during the countdown or midnight
- [ ] Fireworks hold 60fps in profile mode on a real device
- [ ] Music fades smoothly, the mute button works, and audio stops when the app goes to the background
- [ ] Poster saves to the gallery (permission prompt handled)
- [ ] No typos in the letter (read it out loud once)

---

## 7. Decisions Needed From You
1. **Her phone: iPhone or Android?** This decides the delivery method and whether you need a Mac.
2. **Your phone too?** Should it be one app on her phone, or a matching build on yours so you can both watch the countdown?
3. **Language:** English, Arabic (RTL), or both? It changes the fonts (Arabic would use something like `Amiri` or `Tajawal`).
4. **Will you be together at midnight?** If not, add a small "send a heart" button that opens WhatsApp with a pre-written message at 00:00.
