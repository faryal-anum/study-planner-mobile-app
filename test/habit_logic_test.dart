import 'package:flutter_test/flutter_test.dart';
import 'package:study_planner_mobile_app/habit_logic.dart';

void main() {
  // A Wednesday, so weekday expectations below are easy to check by hand.
  final today = DateTime(2026, 12, 23);

  Habit habit(
    List<int> doneOffsets, {
    String id = 'h',
    String name = 'Revision',
    int targetDaysPerWeek = 7,
  }) {
    return Habit(
      id: id,
      name: name,
      cue: 'After breakfast',
      targetDaysPerWeek: targetDaysPerWeek,
      completedDays: {
        for (final offset in doneOffsets)
          today.subtract(Duration(days: offset)),
      },
    );
  }

  group('day handling', () {
    test('times of day are normalised away', () {
      final withTime = Habit(
        id: 't',
        name: 'Timed',
        cue: 'After lunch',
        completedDays: {DateTime(2026, 12, 23, 15, 30)},
      );
      expect(isDoneOn(withTime, today), isTrue);
      expect(isDoneOn(withTime, DateTime(2026, 12, 22)), isFalse);
    });

    test('toggle adds and removes a day without mutating the original', () {
      final original = habit([1]);
      final added = toggleHabitDay(original, today);
      expect(isDoneOn(added, today), isTrue);
      expect(isDoneOn(original, today), isFalse);
      final removed = toggleHabitDay(added, today);
      expect(isDoneOn(removed, today), isFalse);
      expect(isDoneOn(removed, today.subtract(const Duration(days: 1))), isTrue);
    });
  });

  group('currentHabitStreak', () {
    test('counts consecutive days ending today', () {
      expect(currentHabitStreak(habit([0, 1, 2, 3]), today), 4);
      expect(currentHabitStreak(habit([0]), today), 1);
      expect(currentHabitStreak(habit(const []), today), 0);
    });

    test('an unfinished today does not break the streak', () {
      expect(currentHabitStreak(habit([1, 2, 3]), today), 3);
    });

    test('one grace day keeps the streak alive but adds no length', () {
      // Done today, yesterday, missed two days ago, done three days ago.
      expect(currentHabitStreak(habit([0, 1, 3]), today), 3);
      expect(currentHabitStreak(habit([0, 1, 3]), today, graceDays: 0), 2);
    });

    test('grace also covers a missed yesterday', () {
      expect(currentHabitStreak(habit([2, 3, 4]), today), 3);
    });

    test('two missed days in a row end the streak', () {
      expect(currentHabitStreak(habit([3, 4, 5]), today), 0);
      expect(currentHabitStreak(habit([3, 4, 5]), today, graceDays: 2), 3);
    });
  });

  group('longestHabitStreak', () {
    test('finds the best run, with and without grace', () {
      // Runs of 3, a grace day, 2 more, a long gap, then 2.
      final h = habit([10, 9, 8, 6, 5, 1, 0]);
      expect(longestHabitStreak(h), 5);
      expect(longestHabitStreak(h, graceDays: 0), 3);
      expect(longestHabitStreak(habit(const [])), 0);
      expect(longestHabitStreak(habit([4])), 1);
    });
  });

  group('habitCompletionRate', () {
    test('respects the weekly target', () {
      // Three days a week over 28 days expects 12 completions; 6 done.
      final h = habit([0, 2, 4, 7, 9, 11], targetDaysPerWeek: 3);
      expect(habitCompletionRate(h, end: today), 0.5);
    });

    test('daily habit over one week', () {
      final h = habit([0, 1, 2, 3, 4, 5, 6]);
      expect(habitCompletionRate(h, end: today, windowDays: 7), 1.0);
      expect(habitCompletionRate(habit([0, 1]), end: today, windowDays: 7),
          closeTo(2 / 7, 0.0001));
    });

    test('over delivery is capped at one and empty windows are zero', () {
      final h = habit([0, 1, 2, 3, 4, 5, 6], targetDaysPerWeek: 1);
      expect(habitCompletionRate(h, end: today, windowDays: 7), 1.0);
      expect(habitCompletionRate(h, end: today, windowDays: 0), 0);
    });
  });

  group('weeklyMomentumScore', () {
    test('perfect week scores 100 and no habits score 0', () {
      final daily = habit([0, 1, 2, 3, 4, 5, 6]);
      final thrice = habit([0, 1, 2], id: 'b', targetDaysPerWeek: 3);
      expect(weeklyMomentumScore([daily, thrice], today), 100);
      expect(weeklyMomentumScore(const [], today), 0);
    });

    test('half the volume with half the streaks live scores 50', () {
      final active = habit([0, 1, 2, 3, 4, 5, 6], id: 'a');
      final idle = habit([20, 21], id: 'b');
      // Completion 7 of 14 slots = 35 points, continuity 1 of 2 = 15.
      expect(weeklyMomentumScore([active, idle], today), 50);
    });

    test('single habit part way through the week', () {
      // 3 of 7 slots = 30 points, live streak = 30 points.
      expect(weeklyMomentumScore([habit([0, 1, 2])], today), 60);
    });

    test('labels follow the score bands', () {
      expect(momentumLabel(100), 'Surging');
      expect(momentumLabel(85), 'Surging');
      expect(momentumLabel(65), 'Strong');
      expect(momentumLabel(40), 'Building');
      expect(momentumLabel(1), 'Warming up');
      expect(momentumLabel(0), 'Resting');
    });
  });

  group('streak at risk', () {
    test('missed yesterday and not done today with a streak to save', () {
      expect(isStreakAtRisk(habit([2, 3]), today), isTrue);
      expect(atRiskHabits([habit([2, 3]), habit([0, 1], id: 'b')], today).length, 1);
    });

    test('done today or done yesterday is safe', () {
      expect(isStreakAtRisk(habit([0, 2, 3]), today), isFalse);
      expect(isStreakAtRisk(habit([1, 2, 3]), today), isFalse);
    });

    test('no real streak means nothing to rescue', () {
      expect(isStreakAtRisk(habit(const []), today), isFalse);
      expect(isStreakAtRisk(habit([3, 4]), today), isFalse);
    });
  });

  group('bestDayInsight', () {
    test('finds the most reliable weekday', () {
      // Mondays are 2 and 9 days ago; today is Wednesday.
      final best = bestDayInsight([habit([0, 2, 9])], end: today, windowDays: 14);
      expect(best, isNotNull);
      expect(best!.weekday, DateTime.monday);
      expect(best.weekdayName, 'Monday');
      expect(best.completions, 2);
      expect(best.rate, 1.0);
    });

    test('ties go to the earlier weekday and empty data returns null', () {
      // One Monday and one Tuesday in a two week window.
      final best = bestDayInsight([habit([1, 2])], end: today, windowDays: 14);
      expect(best!.weekday, DateTime.monday);
      expect(bestDayInsight([habit(const [])], end: today), isNull);
      expect(bestDayInsight(const [], end: today), isNull);
    });
  });

  group('habitStrength', () {
    test('grows by closing eight percent of the remaining distance', () {
      expect(habitStrength(habit([0]), today), closeTo(8.0, 0.0001));
      expect(habitStrength(habit([0, 1]), today), closeTo(15.36, 0.0001));
      expect(habitStrength(habit(const []), today), 0);
    });

    test('a missed day decays strength instead of wiping it', () {
      // Done two days ago (8), decayed yesterday, done again today.
      expect(habitStrength(habit([0, 2]), today), closeTo(14.9184, 0.0001));
      // A single completion ten days ago has faded but not vanished.
      expect(habitStrength(habit([10]), today), closeTo(4.584, 0.001));
    });

    test('long consistency approaches but never exceeds 100', () {
      final everyDay = habit([for (var i = 0; i < 66; i++) i]);
      final strength = habitStrength(everyDay, today);
      expect(strength, greaterThan(99));
      expect(strength, lessThan(100));
    });

    test('labels follow the strength bands', () {
      expect(strengthLabel(80), 'Automatic');
      expect(strengthLabel(50), 'Established');
      expect(strengthLabel(25), 'Forming');
      expect(strengthLabel(5), 'Seedling');
      expect(strengthLabel(0), 'Not started');
    });
  });

  group('milestones', () {
    test('reached, next, and milestone day', () {
      expect(reachedMilestones(6), isEmpty);
      expect(reachedMilestones(7), [7]);
      expect(reachedMilestones(45), [7, 21, 30]);
      expect(reachedMilestones(150), habitMilestones);
      expect(nextMilestone(0), 7);
      expect(nextMilestone(7), 21);
      expect(nextMilestone(99), 100);
      expect(nextMilestone(100), isNull);
      expect(isMilestoneDay(21), isTrue);
      expect(isMilestoneDay(22), isFalse);
    });

    test('progress toward the next milestone', () {
      expect(milestoneProgress(0), 0);
      expect(milestoneProgress(7), closeTo(7 / 21, 0.0001));
      expect(milestoneProgress(100), 1);
      expect(milestoneProgress(250), 1);
    });
  });

  group('generateHabitPlan', () {
    test('seven day ramp reaches the target on day six', () {
      final plan = generateHabitPlan(
        goal: 'Read 10 pages',
        minutesPerDay: 20,
        preferredHour: 8,
        preferredMinute: 30,
        startDay: today,
      );
      expect(plan.length, 7);
      expect(plan.map((day) => day.minutes), [10, 10, 15, 15, 20, 20, 15]);
      expect(plan.first.date, today);
      expect(plan.last.date, today.add(const Duration(days: 6)));
      expect(plan.first.tip, contains('Read 10 pages'));
      expect(plan.every((day) => day.reminderHour == 8), isTrue);
      expect(plan.every((day) => day.reminderMinute == 30), isTrue);
    });

    test('minutes are rounded to fives with a five minute floor', () {
      final plan = generateHabitPlan(
        goal: 'Stretch',
        minutesPerDay: 30,
        preferredHour: 7,
        startDay: today,
      );
      expect(plan.map((day) => day.minutes), [15, 20, 20, 25, 25, 30, 25]);
      final tiny = generateHabitPlan(
        goal: 'Stretch',
        minutesPerDay: 2,
        preferredHour: 7,
        startDay: today,
      );
      expect(tiny.every((day) => day.minutes == 5), isTrue);
    });

    test('out of range inputs are clamped, not thrown', () {
      final plan = generateHabitPlan(
        goal: 'Deep work',
        minutesPerDay: 300,
        preferredHour: 25,
        preferredMinute: 90,
        startDay: today,
      );
      expect(plan[5].minutes, 240);
      expect(plan.first.reminderHour, 23);
      expect(plan.first.reminderMinute, 59);
    });
  });

  group('coachInsights', () {
    test('empty habit list suggests starting small', () {
      final insights = coachInsights(const [], today);
      expect(insights.length, 1);
      expect(insights.single.kind, CoachInsightKind.pattern);
    });

    test('a streak at risk is the first insight', () {
      final insights = coachInsights([habit([2, 3, 4], name: 'Walk')], today);
      expect(insights.first.kind, CoachInsightKind.rescue);
      expect(insights.first.title, contains('Walk'));
    });

    test('milestone day and near milestone are celebrated', () {
      final reached = coachInsights([habit([0, 1, 2, 3, 4, 5, 6])], today);
      expect(
        reached.any((i) => i.title == '7 day milestone reached'),
        isTrue,
      );
      final near = coachInsights([habit([0, 1, 2, 3, 4, 5])], today);
      expect(near.any((i) => i.title == '1 day to 7'), isTrue);
    });

    test('perfect day and weak habit guidance appear', () {
      final perfect = coachInsights([habit([0])], today);
      expect(perfect.any((i) => i.kind == CoachInsightKind.celebrate), isTrue);
      final weak = coachInsights([habit([40], name: 'Old habit')], today);
      expect(weak.last.kind, CoachInsightKind.shrink);
      expect(weak.last.title, contains('Old habit'));
    });

    test('insights are capped at four', () {
      final many = [
        habit([2, 3], id: 'a', name: 'A'),
        habit([2, 3, 4], id: 'b', name: 'B'),
        habit([0, 1, 2, 3, 4, 5], id: 'c', name: 'C'),
        habit([40], id: 'd', name: 'D'),
      ];
      expect(coachInsights(many, today).length, lessThanOrEqualTo(4));
    });
  });

  group('habitHeatmap', () {
    test('seven weekday rows ending in the current week', () {
      final rows = habitHeatmap([habit([0]), habit([2], id: 'b')], today, weeks: 2);
      expect(rows.length, 7);
      expect(rows.every((row) => row.length == 2), isTrue);
      // Monday row: 14 and 21 December. Both habits done on the 21st
      // (offset 2 is the second habit, so only one of two on Monday).
      expect(rows[0].last.date, DateTime(2026, 12, 21));
      expect(rows[0].last.intensity, 0.5);
      // Wednesday row ends today with one of two habits done.
      expect(rows[2].last.date, today);
      expect(rows[2].last.intensity, 0.5);
      expect(rows[2].last.isFuture, isFalse);
      // Sunday of this week is still ahead.
      expect(rows[6].last.date, DateTime(2026, 12, 27));
      expect(rows[6].last.isFuture, isTrue);
    });

    test('no habits means an empty but well formed grid', () {
      final rows = habitHeatmap(const [], today, weeks: 4);
      expect(rows.length, 7);
      expect(rows.first.length, 4);
      expect(rows.every((row) => row.every((cell) => cell.intensity == 0)), isTrue);
    });
  });
}
