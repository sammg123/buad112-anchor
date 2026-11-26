# Anchor

A study timer you can't quietly quit. BUAD112 MVP.

You drop an anchor where you study. While you're within 50 m of it, **Stop is locked**.
Every 15 seconds you spend on your phone, your Mac gets more annoying, across every app,
tab, and screen, until getting off the phone is the easiest thing to do.

## Run it

Needs a Mac, Node 20 or newer, and Apple's command line tools (`xcode-select --install`, for
the screen overlay).

```bash
cd ~/buad112-anchor
npm start
```

Open **http://localhost:5112** in Chrome or Safari and allow location when asked.
The first start compiles the screen overlay (a few seconds).

## The rubric (one step per 15 s on your phone)

| On phone | Step | What happens on the Mac |
|---|---|---|
| 0:00 | Clock | Floating timer with an "I'm off my phone" button appears over every app |
| 0:15 | Red pulse | Whole screen pulses red (slow, never faster than once per 1.2 s) |
| 0:30 | Ticking | Clock ticking that speeds up; volume is unmuted and raised to at least 35 |
| 0:45 | Blur | The whole screen blurs in waves (about 2.5 s blurred, 3 s clear); waves get longer and gaps shorter each step, never under 1.5 s clear |
| 1:00 | Shake | Every blur wave also vibrates and shudders the whole screen like a phone buzzing on a table, harder every step |
| 1:15 | Receipt | Tuition burned, counted live |
| 1:30 | Voice | The Mac talks to you every 15 s |
| 1:45 | Notifications | A banner every 10 s |
| 2:00 | Penalty | Each phone second adds 2 s to the study timer |
| 2:15 | Snitch | "Texting your study group in 10…" then a fake sent message. Nothing is sent |
| 2:30 | Siren | Siren loop, volume forced to at least 70 |
| 2:45 | Confession | A popup you make leave by typing "I am choosing my phone over my grade". Pops up once per session |
| 3:00 | Deposit | Only if you put money down. It drains, a bigger bite every minute until it's gone. The floating bar shows the balance and a red -$X each time |

**Deposit:** optional. Type any amount up to $10,000 before starting, or leave it empty (play money in
this MVP; nothing is charged, no card). Empty means no deposit step at all. From 3:00 on the phone it
drains exponentially: each minute takes about 1.56x the minute before, and bigger deposits burn for more
minutes: n = 3 + round(log2(amount / 5)), clamped to 1-15. It follows the phone timer, which never resets
during a session, so lost money stays lost. Examples:

| Deposit | 3:00 | 4:00 | 5:00 | 6:00 | 7:00 | 8:00 | 9:00 |
|---|---|---|---|---|---|---|---|
| $5 | 1.00 | 1.56 | 2.44 | | | | |
| $10 | 1.14 | 1.77 | 2.77 | 4.32 | | | |
| $25 | 1.69 | 2.65 | 4.13 | 6.45 | 10.08 | | |
| $50 | 2.08 | 3.25 | 5.07 | 7.92 | 12.37 | 19.31 | |
| $100 | 2.59 | 4.05 | 6.33 | 9.88 | 15.43 | 24.09 | 37.63 |

The math: ratio r = (√17 − 1) / 2 ≈ 1.5616 (it splits $5 into exactly $1, $1.56, $2.44). For a deposit
D over n minutes the first bite is D(r − 1) / (rⁿ − 1), so the bites add up to exactly D.

**Library mode** (a checkbox on the setup screen): no sound at all. No ticking, voice, or siren,
notifications stay silent, and your volume is never touched. The three sound steps are cut, so the
remaining steps come every 20 seconds: red at 0:20, blur at 0:40, shake at 1:00, and the deposit still
starts going at 3:00.

The shake moves a blurred snapshot of your whole screen, so it needs Screen Recording permission for
the app you run `npm start` from (usually Terminal). Without it, only the screen
edges rattle, and Anchor prints how to turn it on.

**Tuition:** the cover asks for your college's yearly tuition and turns it into what one minute of class
costs: tuition ÷ 450 class hours a year (15 hours a week, two 15-week semesters). $70,000 a year comes
out to $2.59 a minute.

Getting off the phone clears everything instantly and puts your volume back exactly as it was.
The phone timer and the punishment run on one clock (step = timer ÷ 15 s), and it never resets during a
session. Off the phone, it pauses; pick the phone up again and it resumes at the same step. Only a new
session starts from zero.

**Away from your anchor** (past the point where Stop unlocks), your phone is just a phone: nothing goes
off, nothing is charged, and the study timer pauses. Press Stop there, or walk back and keep studying.
Coming back while still on your phone resumes the timer and step exactly where you left them.
Closing the tab doesn't end the session; the server keeps it, and reopening the page picks it up.

## Demoing to the class

Open **Presenter** (bottom left):

- **Speed slider**: anywhere from 1x (real time) to 10x. At 6x each 15 s step takes 2.5 s.
- **Walk away slider**: pretend you're N meters from the anchor. Past 50 m, Stop unlocks.

Suggested 2-minute demo: start a 5-minute session at 1x and hit "I'm on my phone". At real speed it goes
red at 0:15, ticks at 0:30, blurs at 0:45, and shakes the whole screen at 1:00. Drag the speed to 6x to rush the rest
up to the siren, click "I'm off my phone" on the floating bar, then slide "Walk away" to 70 m and press Stop
to show the graded cover.

## Safety exits

- "I'm off my phone" is always on screen (floating bar, top center) and works from any app.
- `Ctrl+C` in the Terminal running `npm start` stops everything and restores your volume.
- If the server dies, the overlay removes itself within 5 seconds.
- Nothing ever blocks the whole screen; the confession popup covers only the middle.

## Settings

| Variable | Default | What it does |
|---|---|---|
| `PORT` | `5112` | Port for the page |
| `ANCHOR_SILENT=1` | off | No sound, speech, or volume changes |
| `ANCHOR_OVERLAY=0` | on | Skip the Mac overlay; the page draws the effects inside the tab instead |
| `ANCHOR_DATA` | `./data` | Where the session is saved |

## iPhone app (`ios/`)

A native version for the phone itself, shipped through TestFlight.

- **Drop anchor here** is the main way to study, anywhere: your lock radius (25-200 m, set to the meter) around where you stand,
  widened by that GPS reading's accuracy (anchors need a reading within 65 m and 10 s). Leaving uses the same GPS
  rules as zones below.
- **No-phone zones** are extra (`ios/Anchor/Resources/Zones.json`), Lime-style: each zone is a building outline (flat;
  floors don't count) plus its study areas, each found by a Bluetooth beacon. In the building near a study-area
  beacon locks the phone; the lobby, the café and outside are free; a zone with no study areas is the whole
  building. Leavey Library ships first (outline from OpenStreetMap, ODbL); its study areas and beacon ids are
  placeholders until real beacons are placed. A session runs for your saved minutes.
- **GPS**: Precise Location is required. Readings worse than 20 m, older than 5 s, invalid, or faked
  (`isSimulatedBySoftware` / `isProducedByAccessory`) are dropped; the rest go through a small Kalman filter. Each
  reading is a circle of its accuracy: mostly inside the outline counts as in; out needs the whole circle outside for
  3 readings in a row and 10 s. A faked reading during a session keeps you in and is counted on the summary.
  Constants live in `Core/LocationFilter.swift` and `Core/Presence.swift`.
- **Beacons**: in a study area when its beacon ranges `.immediate`/`.near`, or `.far` under 8 m; left after 15 s
  without one. Because indoor GPS often can't prove you're inside, a close beacon is enough unless GPS is sure
  you're outside the building.
- **Waking up**: `CLMonitor` watches the smallest circle around each building plus 30 m (at least 100 m) and each
  study area's beacon, so iOS wakes Anchor on arrival even when it's closed (Location: Always). Arriving sends
  "You're in Leavey Library: Study Room 2" with a Start button, or starts by itself with **Auto-start** on.
- **Beacon mode** (Settings › Developer, TestFlight builds): a spare iPhone broadcasts a study area's beacon for
  demos, only while that screen is open.
- **On your phone** means the phone is unlocked while Anchor is not on screen, at your spot, past the grace.
  The study timer freezes and the phone clock runs (it never resets during a session). Escalation, in phone time:
  0:00 the Lock Screen / Dynamic Island Live Activity turns red and one buzz; from 0:20 a Time Sensitive
  notification every 20 s (every 5 s after 1:00); from 0:40 nonstop vibration and a voice reading your phone
  time; from 1:00 a looping siren, with the volume held at exactly half (it goes back to where it was after). Locking
  the phone or opening Anchor stops all of it. Settings lists every step. Anchor also buzzes the phone itself at every
  step, so turning notifications off or a Focus that holds them back can't make a pickup quiet.
- **Away** (outside the zone): the phone is free, nothing counts, and Stop unlocks. Location (Always, Precise) is
  required to start.
- **Grace period** (start screen, 0-60 s, default 10): the total grace for the whole session, used up across unlocks.
  Each unlock out of Anchor spends from it, and once it is gone an unlock counts as being on your phone at once. It
  never refills during a session, and a new session starts with the full amount. Checking the timer on the Lock
  Screen is free while grace lasts. iOS does not tell apps whether you are on the
  unlocked Lock Screen or the home screen, so time is the only signal. The screen turning off ends a pickup at once.
- **Library mode** (start screen): vibration only, no voice, alarm or notification sound. Outside library mode the
  volume can't go below 3 of 16 notches during a session (exactly half while the siren plays). Anchor vibrates the phone on every buzz, and nonstop
  from 0:40.
- **Clock changes:** the session timer counts the phone's own running time, so setting the date and time ahead
  can't finish a session and setting it back can't stretch one, even while Anchor is closed or after a restart. The
  summary shows how many changes it ignored (`Core/ClockGuard.swift`).
- **Shaking the phone:** steps only count toward walking out while iOS's activity detection says walking or running
  (`WalkingCheck` in `Core/AnchorExit.swift`).
- **Staying awake:** during a session a silent audio track keeps Anchor running in the background, so it sees every
  unlock even when the phone sits still. TestFlight and debug builds show a dev Pause button on the session screen.
- **Black and white** (Settings) needs two one-step shortcuts the student makes once (*Anchor Gray* and *Anchor Color*,
  each a *Set Color Filters* action). iOS has no API for an app to do this itself.
- **Not in this build:** locking other apps. That needs Apple's Screen Time (Family Controls) distribution entitlement,
  which Apple grants by request.
- Needs a phone passcode (iOS only reports locks when there is one), Location, and ideally Notifications.

Build: `cd ios && xcodegen generate`, then `xcodebuild test -scheme Anchor -destination 'platform=iOS Simulator,name=iPhone 17'`.
Ship: `ios/scripts/testflight.sh upload`. The Screen Time version's plan is in `docs/screen-time-plan.md`. The rules live in `ios/Anchor/Core` and are unit tested in `ios/AnchorTests`.

## Tests

```bash
npm test        # unit and API tests
npm run coverage
npm run e2e     # full flow in a real browser (silent, no overlay); pass a folder to keep screenshots
```

## How it's built

- `src/engine.js`: the rules, as pure functions (timers, escalation, decay, penalty, geofence, grade).
- `src/effects.js`: decides which effects are due and what the overlay should draw.
- `src/mac.js`: runs them with built-in macOS tools (`afplay`, `say`, `osascript`).
- `native/Overlay.swift`: the full-screen overlay and floating panels, driven over stdin.
- `src/server.js`: localhost only, same-origin JSON only, live updates over server-sent events.
- `public/`: the page, designed as an exam blue book (see `DESIGN.md`).

## Fonts

Archivo and Kalam are bundled under the SIL Open Font License 1.1; see `public/fonts/OFL-Archivo.txt`
and `public/fonts/OFL-Kalam.txt`.
