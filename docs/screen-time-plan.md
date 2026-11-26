# Anchor, Screen Time version: plan

Decisions from Jack, 2026-11-26. A concept video of the flow is in Jack's `~/anchor-screentime-demo`.
Nothing here is built yet except the items marked **Done on `anti-cheat-fixes`**.

## What dropping the anchor does

- **The punishments cover the whole phone.** Any phone use at the anchor counts as phone time and starts the
  escalation, one step every 20 seconds of phone time: 0:00 red Lock Screen card and one buzz, 0:20 notifications
  (every 20 s, every 5 s after 1:00), 0:40 nonstop vibration and the voice, 1:00 the siren at half volume. That
  includes the always-open apps and the home screen. Phone calls are free.
- **Grace is one budget for the whole session** (the start screen's 0-60 s), used up across unlocks.
- **Screen Time blocks apps on top of that, but every app has a way in,** in three groups:

  | Group | Default apps | While anchored |
  |---|---|---|
  | Always open | Phone, Messages, Maps, Music, Canvas | Open (punishments still run) |
  | Toll apps (the student picks them) | Instagram, TikTok, Snapchat, YouTube | Blocked; tiny button, then questions, then 1 minute |
  | Everything else | Games, Netflix, Safari, new installs | Blocked; tiny button, then 1 minute |

- Websites are blocked too (Screen Time's web filter), except study sites the student allows.
- The blocks are held by iOS, so swiping Anchor away doesn't lift them.

## Getting into a blocked app

1. Tapping a blocked app shows Anchor's block page: a large **Back to studying** button and a small "Open anyway"
   link. Apple fixes this page's layout (an app can change its text, colors and two buttons, not where they sit),
   so the corner button can't go here.
2. "Open anyway" sends a notification. Tapping it opens Anchor's own gate screen.
3. **The gate screen:** Back to studying stays large. The way in is a very small button (about 26 pt,
   no label) in one of the four corners, picked at random every time, so it's hard to hit and can't be learned.
4. Toll apps then ask their questions (below). Other apps skip the questions.
5. The app opens for **1 minute of use**, which counts as phone time with all punishments running. After that
   minute iOS blocks it again, even if Anchor is closed.

## The toll questions

Rules that keep the toll from being tapped through:

- **One more question per unlock** in a session (3, then 4, then 5, and so on).
- **The questions are drawn at random from a pool, in random order.** Examples: why are you opening it (pick one),
  what are you working on (type it), how many minutes are left in your session (type the number), what's the next
  thing you'll do when you put it down (type it).
- **From the second unlock on, one question is typing the sentence "I am choosing my phone over my grade."**
  Pasting is turned off in that field.
- **Open stays grayed out for 3 seconds** after the last answer.
- Typed answers must be at least a few words long, and the same answer twice in a row isn't accepted.
- The summary lists every unlock with its answers.

## Leaving

- **Leaving pauses the session; it doesn't end it.** Outside the zone the study timer pauses, the punishments stop,
  the Screen Time blocks lift, and the phone is free.
- Walking back resumes the timer where it stopped and puts the blocks back.
- **Outside, the student can also choose to end the session** (Stop). Stop stays locked inside the zone.
- "Left" still needs GPS and real walking to agree, so stepping a few meters doesn't count (see Location).

## Workarounds and what stops each one

| Workaround | Answer |
|---|---|
| Swipe Anchor away | Blocks stay (iOS holds them). Already-scheduled buzz notifications still fire. A small helper the system runs checks whether Anchor has stopped reporting in and, if so, blocks the toll apps fully until it's back. The voice and siren need Anchor running. |
| Delete Anchor mid-session | Screen Time's "don't allow deleting apps" setting, turned on only during a session and cleared at the end by both the app and the helper. Apple developer forum reports say this setting can stay stuck after an app is gone, so test removing it carefully before shipping. |
| Turn off Anchor's Screen Time access | It's the student's choice and Anchor can't block it. Friction instead: the moment Anchor notices, the siren and voice run ("You turned Anchor off") and the Lock Screen card turns red. The session is marked "Turned off" on the summary and any streak resets. Starting again shows a 30-second wait screen that says when they turned it off. Later idea: tell a study buddy. |
| Focus / Do Not Disturb, or notifications off | Only notifications are held back. The siren, voice, vibration and Lock Screen card don't go through notifications and run anyway. **Done on `anti-cheat-fixes`:** Anchor also buzzes the phone itself at every step, so a pickup is never quiet. |
| Change the date and time | **Done on `anti-cheat-fixes`:** the session timer counts the phone's running time, which changing the date and time doesn't move, and the summary shows "Clock changes ignored". The Screen Time schedule (when the blocks end) is set in calendar time, so when Anchor sees a clock change it must set that schedule again. |
| Shake the phone to fake steps | **Done on `anti-cheat-fixes`:** steps only count while iOS's own activity detection says walking or running. This adds to Sam's existing limits (steps can't pile up faster than a run, and GPS has to agree). |
| Turn the volume down during the siren | **Done on `anti-cheat-fixes`:** the siren holds the volume at exactly half (turning it up or down snaps back), so it stays annoying without hurting anyone's ears. The volume goes back to where it was when the siren stops. |
| Tap through the toll questions | The toll rules above. |
| GPS spoofing tools | Sam's code already catches the common ones. Leaving also needs real walking, which a spoofing tool can't fake. |
| Location off or airplane mode | No location means no change: you stay anchored. |

Still open, found in the code: the dev Pause button shows in every TestFlight build, so every tester can pause.

## Location: the practical plan

Life360 combines GPS, Wi-Fi and cell signals, and its smallest place is about 75 m across. Anchor's smallest circle
is already 25 m. The aim is fewer wrong calls, not more hardware: an app that thinks you left when you didn't, or
traps you when you did, won't get used.

1. **Keep GPS plus walking as the rule for "left"** (Sam's two-key exit, now with the shaking check). Neither one
   alone can free you. Both have to say you're out for 5 s in a row before Anchor lets you go, to confirm the exit.
   Without Motion & Fitness access there is no walking signal, so GPS alone decides, past the full GPS error.
2. **Add the Wi-Fi access point as a second "you're still here" signal.** When the anchor drops, Anchor remembers
   which access point the phone is connected to (and any it joins while sitting there). Connected to one of those,
   you're still here even when GPS drifts or can't get a reading indoors. This also lets students drop an anchor
   indoors, where GPS often fails today. It is free and needs no hardware. It needs the "Access Wi-Fi Information"
   capability turned on, only works while the phone is on Wi-Fi, and is only ever used to keep someone in, never
   as the only proof they left. It needs a test on a phone: developers report this lookup sometimes returns nothing,
   and it's unclear whether it works while Anchor is in the background.
3. **Beacons only if the library agrees to them,** for named study rooms. Optional.
4. **Not doing:** UWB tags (developers report background ranging is unreliable, and iOS won't relaunch a closed app
   for them), and floor changes (not practical).
