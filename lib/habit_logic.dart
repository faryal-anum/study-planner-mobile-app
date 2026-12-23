/// Pure Dart habit logic for the Study Planner app.
///
/// Streaks, momentum, strength, milestones, smart plans, and rule based
/// coach insights. Kept free of Flutter imports, like `planner_logic.dart`,
/// so every rule can be unit tested without a widget tree. Every function
/// is deterministic: the same habits and the same "today" always produce
/// the same answer, which is what makes the coach insights trustworthy.
library;

/// A single habit the student wants to build.
///
/// [completedDays] holds one entry per day the habit was done. Entries may
/// carry a time of day; every function in this file normalises them to
/// calendar days before comparing, so callers never have to pre-clean them.
class Habit {
  const Habit({
    required this.id,
    required this.name,
    required this.cue,
    this.iconKey = 'book',
    this.accentIndex = 0,
    this.targetDaysPerWeek = 7,
    this.reminderHour = 8,
    this.reminderMinute = 0,
    this.completedDays = const {},
  });

  final String id;
  final String name;

  /// The trigger the habit is attached to, e.g. "After breakfast".
  final String cue;

  /// Stable key the UI maps to an icon, so this file stays Flutter free.
  final String iconKey;

  /// Index into the design system accent palette, chosen by the UI.
  final int accentIndex;

  /// How many days per week the habit is meant to happen, from 1 to 7.
  final int targetDaysPerWeek;

  final int reminderHour;
  final int reminderMinute;
  final Set<DateTime> completedDays;

  Habit copyWith({Set<DateTime>? completedDays}) {
    return Habit(
      id: id,
      name: name,
      cue: cue,
      iconKey: iconKey,
      accentIndex: accentIndex,
      targetDaysPerWeek: targetDaysPerWeek,
      reminderHour: reminderHour,
      reminderMinute: reminderMinute,
      completedDays: completedDays ?? this.completedDays,
    );
  }
}

/// Normalise a timestamp to its calendar day at midnight.
DateTime habitDay(DateTime value) => DateTime(value.year, value.month, value.day);

Set<DateTime> _doneDays(Habit habit) => habit.completedDays.map(habitDay).toSet();

bool isDoneOn(Habit habit, DateTime day) => _doneDays(habit).contains(habitDay(day));

/// Return a copy of [habit] with [day] toggled done or not done.
Habit toggleHabitDay(Habit habit, DateTime day) {
  final days = _doneDays(habit);
  final target = habitDay(day);
  if (days.contains(target)) {
    days.remove(target);
  } else {
    days.add(target);
  }
  return habit.copyWith(completedDays: days);
}

/// Current streak in completed days, ending today.
///
/// An unfinished today never breaks the streak: counting starts from
/// yesterday when today is not done yet. Up to [graceDays] consecutive
/// missed days are forgiven inside the streak (a sick day, a travel day);
/// grace days keep the streak alive but do not add to its length. Set
/// [graceDays] to 0 for a strict streak.
int currentHabitStreak(Habit habit, DateTime today, {int graceDays = 1}) {
  final days = _doneDays(habit);
  if (days.isEmpty) return 0;
  final earliest = days.reduce((a, b) => a.isBefore(b) ? a : b);
  var cursor = habitDay(today);
  if (!days.contains(cursor)) {
    cursor = cursor.subtract(const Duration(days: 1));
  }
  var streak = 0;
  var missesInRow = 0;
  while (!cursor.isBefore(earliest)) {
    if (days.contains(cursor)) {
      streak++;
      missesInRow = 0;
    } else {
      missesInRow++;
      if (missesInRow > graceDays) break;
    }
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

/// Longest streak the habit has ever reached, in completed days.
///
/// Gaps of up to [graceDays] missed days do not end a run, matching
/// [currentHabitStreak], so the two numbers are always comparable.
int longestHabitStreak(Habit habit, {int graceDays = 1}) {
  final days = _doneDays(habit).toList()..sort();
  if (days.isEmpty) return 0;
  var best = 1;
  var run = 1;
  for (var i = 1; i < days.length; i++) {
    final missed = days[i].difference(days[i - 1]).inDays - 1;
    if (missed <= graceDays) {
      run++;
    } else {
      run = 1;
    }
    if (run > best) best = run;
  }
  return best;
}

/// Fraction of the habit's target that was actually done over the last
/// [windowDays] days ending on [end], from 0.0 to 1.0.
///
/// The denominator respects [Habit.targetDaysPerWeek], so a habit meant
/// for three days a week is not punished for the other four.
double habitCompletionRate(
  Habit habit, {
  required DateTime end,
  int windowDays = 28,
}) {
  if (windowDays <= 0) return 0;
  final last = habitDay(end);
  final first = last.subtract(Duration(days: windowDays - 1));
  final done = _doneDays(habit)
      .where((day) => !day.isBefore(first) && !day.isAfter(last))
      .length;
  final expected = windowDays * habit.targetDaysPerWeek / 7;
  if (expected <= 0) return 0;
  final rate = done / expected;
  return rate > 1 ? 1 : rate;
}

/// Weekly momentum across all habits, from 0 to 100.
///
/// Two parts: 70 points for how much of this week's target was done in
/// the last seven days, and 30 points for how many habits still have a
/// live streak. Momentum therefore rewards both volume and continuity,
/// and a single missed day dents it instead of zeroing it.
int weeklyMomentumScore(List<Habit> habits, DateTime today) {
  if (habits.isEmpty) return 0;
  final last = habitDay(today);
  final first = last.subtract(const Duration(days: 6));
  var doneSlots = 0;
  var targetSlots = 0;
  var liveStreaks = 0;
  for (final habit in habits) {
    targetSlots += habit.targetDaysPerWeek;
    doneSlots += _doneDays(habit)
        .where((day) => !day.isBefore(first) && !day.isAfter(last))
        .length;
    if (currentHabitStreak(habit, today) > 0) liveStreaks++;
  }
  final completion = targetSlots == 0
      ? 0.0
      : (doneSlots / targetSlots > 1 ? 1.0 : doneSlots / targetSlots);
  final continuity = liveStreaks / habits.length;
  return (70 * completion + 30 * continuity).round();
}

/// Short label for a momentum score, used in the hero and coach card.
String momentumLabel(int score) {
  if (score >= 85) return 'Surging';
  if (score >= 65) return 'Strong';
  if (score >= 40) return 'Building';
  if (score >= 1) return 'Warming up';
  return 'Resting';
}

/// A habit is at risk when yesterday was missed, today is not done yet,
/// and there is a real streak worth saving (at least two completed days
/// still counted by [currentHabitStreak] with its grace day). This is the
/// moment a gentle nudge helps most: one more miss ends the streak.
bool isStreakAtRisk(Habit habit, DateTime today) {
  final day = habitDay(today);
  if (isDoneOn(habit, day)) return false;
  if (isDoneOn(habit, day.subtract(const Duration(days: 1)))) return false;
  return currentHabitStreak(habit, today) >= 2;
}

List<Habit> atRiskHabits(List<Habit> habits, DateTime today) =>
    habits.where((habit) => isStreakAtRisk(habit, today)).toList();

class BestDay {
  const BestDay({required this.weekday, required this.completions, required this.rate});

  /// 1 = Monday ... 7 = Sunday, matching [DateTime.weekday].
  final int weekday;
  final int completions;

  /// Completions per habit per occurrence of this weekday, 0.0 to 1.0.
  final double rate;

  String get weekdayName =>
      const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'][weekday - 1];
}

/// The weekday on which habits are completed most reliably over the last
/// [windowDays] days. Ties go to the earlier weekday. Returns null when
/// nothing was completed in the window.
BestDay? bestDayInsight(
  List<Habit> habits, {
  required DateTime end,
  int windowDays = 56,
}) {
  if (habits.isEmpty || windowDays <= 0) return null;
  final last = habitDay(end);
  final first = last.subtract(Duration(days: windowDays - 1));
  final completions = List<int>.filled(8, 0);
  final occurrences = List<int>.filled(8, 0);
  for (var i = 0; i < windowDays; i++) {
    occurrences[first.add(Duration(days: i)).weekday]++;
  }
  for (final habit in habits) {
    for (final day in _doneDays(habit)) {
      if (!day.isBefore(first) && !day.isAfter(last)) {
        completions[day.weekday]++;
      }
    }
  }
  BestDay? best;
  for (var weekday = 1; weekday <= 7; weekday++) {
    if (completions[weekday] == 0) continue;
    final rate = completions[weekday] / (occurrences[weekday] * habits.length);
    if (best == null || rate > best.rate) {
      best = BestDay(weekday: weekday, completions: completions[weekday], rate: rate);
    }
  }
  return best;
}

/// Habit strength from 0 to 100: an exponential model over the last
/// 66 days. A completed day closes 8 percent of the remaining distance
/// to 100; a missed day decays strength by 6 percent. Strength therefore
/// grows fast at first, rewards long consistency, and fades gently
/// instead of collapsing after one miss. An unfinished today is ignored.
double habitStrength(Habit habit, DateTime today) {
  final days = _doneDays(habit);
  final last = habitDay(today);
  var strength = 0.0;
  for (var offset = 65; offset >= 0; offset--) {
    final day = last.subtract(Duration(days: offset));
    if (days.contains(day)) {
      strength += (100 - strength) * 0.08;
    } else if (offset != 0) {
      strength *= 0.94;
    }
  }
  return strength;
}

String strengthLabel(double strength) {
  if (strength >= 75) return 'Automatic';
  if (strength >= 50) return 'Established';
  if (strength >= 25) return 'Forming';
  if (strength > 0) return 'Seedling';
  return 'Not started';
}

/// Streak lengths worth celebrating. 66 days is the widely cited average
/// for a behaviour to feel automatic, so it sits between 30 and 100.
const habitMilestones = <int>[7, 21, 30, 66, 100];

List<int> reachedMilestones(int streak) =>
    habitMilestones.where((milestone) => streak >= milestone).toList();

/// The next milestone ahead of [streak], or null past the final one.
int? nextMilestone(int streak) {
  for (final milestone in habitMilestones) {
    if (streak < milestone) return milestone;
  }
  return null;
}

bool isMilestoneDay(int streak) => habitMilestones.contains(streak);

/// Progress from 0.0 to 1.0 toward the next milestone. A streak at or
/// past the final milestone reports full progress.
double milestoneProgress(int streak) {
  final next = nextMilestone(streak);
  if (next == null) return 1;
  final progress = streak / next;
  return progress > 1 ? 1 : (progress < 0 ? 0 : progress);
}

class HabitPlanDay {
  const HabitPlanDay({
    required this.date,
    required this.minutes,
    required this.title,
    required this.tip,
    required this.reminderHour,
    required this.reminderMinute,
  });

  final DateTime date;
  final int minutes;
  final String title;
  final String tip;
  final int reminderHour;
  final int reminderMinute;
}

/// A gentle seven day ramp into a new habit.
///
/// Day one asks for half the target minutes so starting feels easy, the
/// load grows by a tenth each day, day six reaches the full target, and
/// day seven eases back for consolidation and review. Minutes are
/// rounded to the nearest five and never drop below five. Inputs are
/// clamped to sane ranges instead of throwing, so UI sliders can pass
/// raw values safely.
List<HabitPlanDay> generateHabitPlan({
  required String goal,
  required int minutesPerDay,
  required int preferredHour,
  int preferredMinute = 0,
  required DateTime startDay,
}) {
  final target = minutesPerDay.clamp(5, 240);
  final hour = preferredHour.clamp(0, 23);
  final minute = preferredMinute.clamp(0, 59);
  const fractions = [0.5, 0.6, 0.7, 0.8, 0.9, 1.0, 0.8];
  const titles = [
    'Set up your cue',
    'Make it obvious',
    'Remove one friction',
    'Protect the slot',
    'Track the win',
    'Full session',
    'Review and adjust',
  ];
  final tips = [
    'Attach "$goal" to something you already do every day.',
    'Lay out everything you need the night before.',
    'Notice what almost stopped you yesterday and fix that one thing.',
    'Treat the reminder time as an appointment with yourself.',
    'Mark the day done right away; visible progress pulls you forward.',
    'Your full target. Keep the same cue and the same start time.',
    'Look back at the week, keep what worked, and shrink what did not.',
  ];
  return [
    for (var i = 0; i < 7; i++)
      HabitPlanDay(
        date: habitDay(startDay).add(Duration(days: i)),
        minutes: _roundedMinutes(target * fractions[i]),
        title: titles[i],
        tip: tips[i],
        reminderHour: hour,
        reminderMinute: minute,
      ),
  ];
}

int _roundedMinutes(double value) {
  final rounded = (value / 5).round() * 5;
  return rounded < 5 ? 5 : rounded;
}

enum CoachInsightKind { rescue, milestone, momentum, pattern, shrink, celebrate }

class CoachInsight {
  const CoachInsight({required this.kind, required this.title, required this.message});

  final CoachInsightKind kind;
  final String title;
  final String message;
}

/// Rule based smart insights, most urgent first, capped at four.
///
/// The rules read the same numbers the screen shows (streak risk,
/// milestones, momentum, best weekday, weakest habit), so every insight
/// can be explained by pointing at the data behind it.
List<CoachInsight> coachInsights(List<Habit> habits, DateTime today) {
  if (habits.isEmpty) {
    return const [
      CoachInsight(
        kind: CoachInsightKind.pattern,
        title: 'Start with one small habit',
        message: 'Pick a single two minute habit and attach it to a cue '
            'you already do daily. Small and daily beats big and rare.',
      ),
    ];
  }
  final insights = <CoachInsight>[];

  for (final habit in atRiskHabits(habits, today)) {
    insights.add(
      CoachInsight(
        kind: CoachInsightKind.rescue,
        title: 'Save your ${habit.name} streak',
        message: 'Yesterday was missed and today is still open. A short '
            'session now keeps the ${currentHabitStreak(habit, today)} day '
            'streak alive.',
      ),
    );
  }

  for (final habit in habits) {
    final streak = currentHabitStreak(habit, today);
    final next = nextMilestone(streak);
    if (isMilestoneDay(streak)) {
      insights.add(
        CoachInsight(
          kind: CoachInsightKind.milestone,
          title: '$streak day milestone reached',
          message: '${habit.name} just hit $streak days. That is proof the '
              'cue is working; keep the same time and trigger.',
        ),
      );
    } else if (next != null && next - streak <= 2 && streak > 0) {
      insights.add(
        CoachInsight(
          kind: CoachInsightKind.milestone,
          title: '${next - streak} day${next - streak == 1 ? '' : 's'} to $next',
          message: '${habit.name} is close to its $next day milestone. '
              'Protect the next ${next - streak} day${next - streak == 1 ? '' : 's'} '
              'and the badge is yours.',
        ),
      );
    }
  }

  final doneToday = habits.where((habit) => isDoneOn(habit, today)).length;
  if (doneToday == habits.length) {
    insights.add(
      const CoachInsight(
        kind: CoachInsightKind.celebrate,
        title: 'Perfect day',
        message: 'Every habit is done today. Momentum like this is how '
            'streaks turn into identity.',
      ),
    );
  }

  final momentum = weeklyMomentumScore(habits, today);
  insights.add(
    CoachInsight(
      kind: CoachInsightKind.momentum,
      title: 'Momentum is ${momentumLabel(momentum).toLowerCase()} at $momentum',
      message: momentum >= 65
          ? 'This week is on target. Guard your reminder times and the '
              'score will hold.'
          : 'One completed habit today lifts the whole week. Start with '
              'the smallest one.',
    ),
  );

  final best = bestDayInsight(habits, end: today);
  if (best != null && best.rate >= 0.5) {
    insights.add(
      CoachInsight(
        kind: CoachInsightKind.pattern,
        title: '${best.weekdayName} is your strongest day',
        message: 'You complete habits most reliably on ${best.weekdayName}s. '
            'Schedule the hardest habit there and let the pattern carry it.',
      ),
    );
  }

  Habit? weakest;
  var weakestRate = 1.0;
  for (final habit in habits) {
    final rate = habitCompletionRate(habit, end: today);
    if (rate < weakestRate) {
      weakestRate = rate;
      weakest = habit;
    }
  }
  if (weakest != null && weakestRate < 0.4) {
    insights.add(
      CoachInsight(
        kind: CoachInsightKind.shrink,
        title: 'Shrink ${weakest.name}',
        message: 'It is landing under 40 percent of its target. Halve the '
            'session for a week; a smaller habit done daily rebuilds '
            'strength faster than a big one done rarely.',
      ),
    );
  }

  return insights.take(4).toList();
}

class HeatmapCell {
  const HeatmapCell({required this.date, required this.intensity, required this.isFuture});

  final DateTime date;

  /// Fraction of habits completed that day, 0.0 to 1.0.
  final double intensity;
  final bool isFuture;
}

/// A contribution style heatmap: seven rows (Monday to Sunday), each with
/// [weeks] cells ending in the current week. Intensity is the fraction of
/// habits completed that day; days after today are flagged as future so
/// the UI can render them empty.
List<List<HeatmapCell>> habitHeatmap(
  List<Habit> habits,
  DateTime today, {
  int weeks = 12,
}) {
  final day = habitDay(today);
  final mondayThisWeek = day.subtract(Duration(days: day.weekday - 1));
  final firstMonday = mondayThisWeek.subtract(Duration(days: (weeks - 1) * 7));
  return [
    for (var row = 0; row < 7; row++)
      [
        for (var column = 0; column < weeks; column++)
          _heatmapCell(
            habits,
            firstMonday.add(Duration(days: column * 7 + row)),
            day,
          ),
      ],
  ];
}

HeatmapCell _heatmapCell(List<Habit> habits, DateTime date, DateTime today) {
  if (habits.isEmpty) {
    return HeatmapCell(date: date, intensity: 0, isFuture: date.isAfter(today));
  }
  final done = habits.where((habit) => isDoneOn(habit, date)).length;
  return HeatmapCell(
    date: date,
    intensity: done / habits.length,
    isFuture: date.isAfter(today),
  );
}
