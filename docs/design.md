# Study Planner: Design Notes

## Design goal

A calm, premium study companion. Students open the app many times a day, so the home screen answers three questions instantly: how much is done, what matters today, and what is overdue.

## Colour palette

| Role | Colour | Use |
|---|---|---|
| Background ink | `#14101F` | App background, deep violet black |
| Surface | `#211A33` | Cards and dialogs |
| Gold accent | `#D9A441` | Progress ring, primary actions, medium priority |
| Violet | `#8B7CF0` | Secondary accents |
| Mint | `#5FD3B3` | Low priority, positive states |
| Soft red | `#FF7A7A` | High priority, overdue warnings |

Dark surfaces reduce eye strain during evening study, while gold gives the progress ring a rewarding, achievement feel.

## UX decisions

- **Sorting is automatic.** Students never reorder tasks manually; priority and deadline decide the order, and completed tasks sink to the bottom with a strikethrough.
- **One progress number.** The ring shows a single completion percentage instead of charts, because motivation needs clarity, not analytics.
- **Priority is colour plus text.** Chips carry both, so meaning survives colour blindness and small screens.
- **Overdue is explicit.** The word overdue appears in the subtitle, not only a colour change.
- **Add task stays light.** Title, subject, and priority only. Deadlines default to tomorrow to keep capture fast; scheduling logic handles the rest.
- **Pomodoro is a plan, not a timer clone.** The app plans sessions from real task estimates, which connects focus time to actual work.

## Typography and spacing

Material 3 type scale with generous 20px page padding, 18px card radius, and 12px gaps between task cards. Touch targets follow Material guidance, with the add action as an extended floating button that stays reachable by thumb.

## Future design work

Subject colour coding, a weekly calendar strip, streak flame states, and light theme variants of the same palette.

## Screen architecture

Six destinations in a bottom navigation bar: Dashboard, Planner, Habits, Focus, Analytics, Settings. Screen changes animate with a short fade and slide so context is never lost. Each screen owns one job: decide today (Dashboard), manage everything (Planner), stay consistent (Habits), execute (Focus), reflect (Analytics), tune (Settings).

Charts are hand painted with CustomPainter: a donut for subject targets, bars for weekly minutes, and a smooth line for momentum. Painting our own charts keeps the visual language identical to the rest of the design system and removes a heavy dependency.

Light theme mirrors the dark palette on warm paper surfaces, with the same gold and violet accents, so the brand survives the theme switch.

## Habits and the AI habit coach

Habit trackers usually punish a single missed day by zeroing the streak, which is exactly when students quit. This design protects motivation instead:

- **Grace day streaks.** One missed day keeps the streak alive without adding to its length, so a sick or travel day is forgiven but never faked. The flame chip always shows the honest count of completed days.
- **Momentum, not perfection.** The hero ring shows a 0 to 100 weekly momentum score: 70 points for how much of the weekly target was done, 30 for how many streaks are still live. A rough day dents the score instead of destroying it, and the label (Resting, Warming up, Building, Strong, Surging) turns the number into a feeling.
- **At risk is explicit.** When yesterday was missed and today is still open, the habit card says so in coral text, and the coach insight moves that rescue to the top. The nudge arrives while the streak can still be saved, not after it ends.
- **Smart insights explain themselves.** Every coach suggestion is a rule over the same numbers on screen: streak risk, the next milestone, momentum, the strongest weekday, and the weakest habit. Nothing is a black box, so students can trust and act on it.
- **Strength fades gently.** The detail sheet shows a habit strength model that grows quickly at first, rewards long consistency, and decays slowly after misses, mirroring how automatic a behaviour actually feels. Milestones at 7, 21, 30, 66, and 100 days give near and far goals, with 66 marking the point where a habit typically feels automatic.
- **Start embarrassingly small.** The add habit sheet asks for a cue, not willpower, and generates a seven day ramp that begins at half the target minutes and reaches the full session on day six. The plan is visible before the habit is created, so commitment feels concrete.
- **The consistency map.** A twelve week heatmap, Monday to Sunday, shows intensity per day with today outlined in gold. Patterns (strong Mondays, fading weekends) become visible without reading a single number.
