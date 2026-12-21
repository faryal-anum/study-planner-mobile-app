import 'package:flutter_test/flutter_test.dart';
import 'package:study_planner_mobile_app/planner_logic.dart';

void main() {
  final today = DateTime(2026, 12, 21);

  StudyTask task(
    String id, {
    Priority priority = Priority.medium,
    int dueInDays = 1,
    int minutes = 45,
    bool done = false,
    String subject = 'AI',
  }) {
    return StudyTask(
      id: id,
      title: 'Task $id',
      subject: subject,
      deadline: today.add(Duration(days: dueInDays)),
      priority: priority,
      estimatedMinutes: minutes,
      isDone: done,
    );
  }

  group('sortTasks', () {
    test('open high priority earliest deadline comes first', () {
      final sorted = sortTasks([
        task('a', priority: Priority.low, dueInDays: 0),
        task('b', priority: Priority.high, dueInDays: 3),
        task('c', priority: Priority.high, dueInDays: 1),
        task('d', priority: Priority.high, dueInDays: 0, done: true),
      ]);
      expect(sorted.map((t) => t.id), ['c', 'b', 'a', 'd']);
    });
  });

  group('deadlines', () {
    test('overdue and due today are separated', () {
      final tasks = [
        task('late', dueInDays: -2),
        task('today', dueInDays: 0),
        task('later', dueInDays: 2),
        task('doneLate', dueInDays: -1, done: true),
      ];
      expect(overdueTasks(tasks, today).map((t) => t.id), ['late']);
      expect(dueToday(tasks, today).map((t) => t.id), ['today']);
    });
  });

  group('progress', () {
    test('completion rate and subject progress', () {
      final tasks = [
        task('a', done: true),
        task('b'),
        task('c', subject: 'NLP', done: true),
        task('d', subject: 'NLP', done: true),
      ];
      expect(completionRate(tasks), 0.75);
      expect(progressBySubject(tasks)['AI'], 0.5);
      expect(progressBySubject(tasks)['NLP'], 1.0);
      expect(completionRate(const []), 0);
    });

    test('streak survives an unfinished today', () {
      final active = {
        today.subtract(const Duration(days: 1)),
        today.subtract(const Duration(days: 2)),
        today.subtract(const Duration(days: 3)),
        today.subtract(const Duration(days: 5)),
      };
      expect(currentStreak(active, today), 3);
      expect(currentStreak({...active, today}, today), 4);
      expect(currentStreak(const {}, today), 0);
    });
  });

  group('pomodoroPlan', () {
    test('splits a two hour block with breaks', () {
      final plan = pomodoroPlan(120);
      final total = plan.fold<int>(0, (sum, s) => sum + s.totalMinutes);
      expect(total, 120);
      expect(plan.first.focusMinutes, 25);
      expect(plan.first.breakMinutes, 5);
    });

    test('short block becomes one partial session', () {
      final plan = pomodoroPlan(20);
      expect(plan.length, 1);
      expect(plan.single.focusMinutes, 20);
      expect(plan.single.breakMinutes, 0);
      expect(pomodoroPlan(0), isEmpty);
    });
  });

  group('planDay', () {
    test('fits the most important tasks into available time', () {
      final picked = planDay([
        task('low', priority: Priority.low, minutes: 30),
        task('high', priority: Priority.high, minutes: 60),
        task('medium', priority: Priority.medium, minutes: 30),
      ], 90);
      expect(picked.map((t) => t.id), ['high', 'medium']);
    });
  });
}
