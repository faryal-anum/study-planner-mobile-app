# Study Planner

**A flagship Flutter study planner with smart scheduling, an AI habit coach with streaks and momentum analytics, a Pomodoro focus timer, weekly analytics, and a premium dark and light design system.**

![Flutter](https://img.shields.io/badge/Flutter-Material%203-02569B?logo=flutter)
![Dart](https://img.shields.io/badge/Dart-3.3%2B-0175C2?logo=dart)
![Architecture](https://img.shields.io/badge/Architecture-Layered%20%7C%20Pure%20Dart%20Logic-8B7CF0)
![Charts](https://img.shields.io/badge/Charts-CustomPainter%20%7C%20Zero%20Dependencies-D9A441)
![Tests](https://img.shields.io/badge/Tests-Unit%20Tested%20Logic-5FD3B3)

Study Planner turns a pile of tasks into a calm daily plan, and its habit coach turns daily intentions into streaks that survive real life: a grace day forgives one miss, momentum rewards volume plus continuity, and smart insights explain exactly what to do next. Tasks are scheduled automatically by priority and deadline, focus time is split into Pomodoro sessions, and analytics show whether consistency is actually building. Every business rule lives in pure Dart and is unit tested; every chart is hand painted with `CustomPainter`, so the app carries no chart package dependency.

## Feature matrix

| Area | Features |
|---|---|
| Dashboard | Gradient hero with progress ring, streak, planned minutes, overdue count, today's focus plan, smart insights |
| Habits | AI habit coach with streak flame chips, grace day streak protection, weekly momentum score, 12 week consistency heatmap, milestones (7/21/30/66/100 days), habit strength model, rule based smart insights, 7 day smart plan generator, add habit sheet with icon, cue, target, and reminder |
| Planner | Auto sorted task list, priority chips, overdue highlighting, weekly timetable, subjects with exam countdowns, add task bottom sheet |
| Focus timer | Animated Pomodoro ring, 25 / 50 / 90 minute presets, task selector, generated session plan with breaks |
| Analytics | Weekly study minutes bar chart, momentum line chart, subject target donut chart, per subject progress bars |
| Settings | System / light / dark theme, reminder toggles, daily goal slider, reminder schedule |
| Logic engine | Priority and deadline scheduling, daily plan fitting, Pomodoro planning, streaks, subject progress, habit streaks with grace days, momentum scoring, strength decay model, milestone and coach insight rules |
| Design system | Custom palette, typography scale, spacing rhythm, rounded cards, gradients, empty states |

## Screens

![Study Planner screens: dashboard, focus timer, and analytics](assets/screens.svg)

- **Dashboard:** the day at a glance. A gradient header carries the completion ring, stat cards show streak, planned minutes, and overdue tasks, and the smart plan lists exactly what to study next.
- **Planner:** every task in scheduled order with animated cards, the weekly timetable, and subject cards with exam countdown chips. New tasks are captured from a bottom sheet with subject, priority, and time estimate.
- **Focus:** a full screen Pomodoro experience with an animated countdown ring, session presets, a task selector, and the generated session plan for today.
- **Analytics:** hand painted bar, line, and donut charts for weekly minutes, momentum, and subject targets, plus per subject progress.
- **Settings:** theme mode, reminder preferences, daily goal, and the reminder schedule.

![Habits screens: habits dashboard with consistency heatmap, habit detail, and AI coach insights](assets/habits-screens.svg)

- **Habits:** the habit coach. A gradient hero carries the weekly momentum ring, today's checklist shows streak flame chips and at risk warnings, milestones track the road to 100 days, and a 12 week consistency heatmap makes patterns visible at a glance. Tapping a habit opens its detail sheet with current and longest streaks, habit strength, milestone progress, and the last 14 days. Smart coach insights rescue streaks at risk, celebrate milestones, name your strongest weekday, and suggest shrinking a habit that keeps missing its target. New habits are created with an icon, a cue, a weekly target, and a reminder time, and the app generates a gentle 7 day ramp plan that starts at half load and reaches the full session on day six.

Screen designs above reflect the implemented interface: dashboard, habits, list, and analytics flows in the app's dark design system.

## Architecture

```mermaid
flowchart TD
    subgraph UI[Presentation]
        Nav[Bottom navigation shell]
        Dash[Dashboard]
        Plan[Planner]
        Habits[Habits coach]
        Focus[Focus timer]
        Analytics[Analytics]
        Settings[Settings]
    end
    subgraph Design[Design system]
        Theme[lib/theme/app_theme.dart]
        Widgets[lib/widgets common and charts]
    end
    subgraph Core[Core]
        Store[PlannerStore<br/>lib/services]
        Models[Subjects, timetable, reminders<br/>lib/models]
        Logic[Pure Dart logic<br/>lib/planner_logic.dart]
        HabitLogic[Habit logic<br/>lib/habit_logic.dart]
    end
    Nav --> Dash & Plan & Habits & Focus & Analytics & Settings
    Dash & Plan & Habits & Focus & Analytics & Settings --> Store
    Dash & Plan & Habits & Analytics --> Widgets
    Widgets --> Theme
    Store --> Models
    Store --> Logic
    Store --> HabitLogic
    Habits --> HabitLogic
    Tests[Unit tests] --> Logic
    Tests --> HabitLogic
```

Layer rules: screens render and forward actions; the store owns state and sample data; models describe the domain; logic is pure Dart with zero Flutter imports and full unit test coverage of scheduling, streaks, progress, Pomodoro planning, habit momentum, strength, milestones, smart plans, and coach insights.

## Project structure

```
lib/
  main.dart                 app entry, theme mode, navigation shell
  planner_logic.dart        pure Dart scheduling and progress engine
  habit_logic.dart          pure Dart habit streaks, momentum, strength, coach rules
  theme/
    app_theme.dart          palette, typography, spacing, light and dark themes
  models/
    study_models.dart       subjects, timetable entries, reminders, day logs
  services/
    planner_store.dart      state, sample data, insights, analytics data
  widgets/
    charts.dart             donut, bar, line charts and progress ring (CustomPainter)
    common.dart             gradient header, stat cards, empty states, legends
  screens/
    dashboard_screen.dart
    planner_screen.dart
    habits_screen.dart      habit coach, heatmap, milestones, smart insights
    focus_screen.dart
    analytics_screen.dart
    settings_screen.dart
test/
  planner_logic_test.dart
  habit_logic_test.dart     streaks, momentum, strength, plans, insights, heatmap
docs/
  design.md                 design system and UX decisions
```

## Setup and run

```bash
flutter pub get
flutter run
flutter test
```

Requires the Flutter SDK with Dart 3.3 or newer. No third party packages beyond the Flutter SDK and lints.

## Design system

Deep violet ink surfaces, gold achievement accents, violet secondary, mint for positive states, and coral reserved for urgency. Material 3 type scale, 20px page padding, 20px card radius, gradient hero headers, and animated screen transitions. Full rationale in [docs/design.md](docs/design.md).

## Roadmap

- Local persistence with drift or Hive behind the existing store interface
- Calendar integration and exam countdown notifications
- Subject colour coding across timetable and analytics
- Focus session history feeding the analytics charts
- Cloud sync and multi device streaks
- Habit reminder notifications with streak rescue nudges
- Home screen widgets for today's habits and momentum

## Author

Faryal Anum, Software Engineer and Graphic Designer. More work at [github.com/faryal-anum](https://github.com/faryal-anum).
