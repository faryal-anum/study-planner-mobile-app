/// Pure Dart planning logic for the Study Planner app.
///
/// Kept free of Flutter imports so every rule can be unit tested
/// without a widget tree.
library;

enum Priority { low, medium, high }

extension PriorityWeight on Priority {
  int get weight => switch (this) {
        Priority.low => 1,
        Priority.medium => 2,
        Priority.high => 3,
      };

  String get label => switch (this) {
        Priority.low => 'Low',
        Priority.medium => 'Medium',
        Priority.high => 'High',
      };
}

class StudyTask {
  const StudyTask({
    required this.id,
    required this.title,
    required this.subject,
    required this.deadline,
    this.priority = Priority.medium,
    this.estimatedMinutes = 45,
    this.isDone = false,
    this.completedAt,
  });

  final String id;
  final String title;
  final String subject;
  final DateTime deadline;
  final Priority priority;
  final int estimatedMinutes;
  final bool isDone;
  final DateTime? completedAt;

  StudyTask copyWith({bool? isDone, DateTime? completedAt}) {
    return StudyTask(
      id: id,
      title: title,
      subject: subject,
      deadline: deadline,
      priority: priority,
      estimatedMinutes: estimatedMinutes,
      isDone: isDone ?? this.isDone,
      completedAt: completedAt ?? this.completedAt,
    );
  }
}

DateTime _day(DateTime value) => DateTime(value.year, value.month, value.day);

/// Open tasks first, highest priority first, earliest deadline first.
List<StudyTask> sortTasks(List<StudyTask> tasks) {
  final sorted = [...tasks];
  sorted.sort((a, b) {
    if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
    final byPriority = b.priority.weight.compareTo(a.priority.weight);
    if (byPriority != 0) return byPriority;
    return a.deadline.compareTo(b.deadline);
  });
  return sorted;
}

List<StudyTask> overdueTasks(List<StudyTask> tasks, DateTime now) {
  return tasks
      .where((task) => !task.isDone && _day(task.deadline).isBefore(_day(now)))
      .toList();
}

List<StudyTask> dueToday(List<StudyTask> tasks, DateTime now) {
  return tasks
      .where((task) => !task.isDone && _day(task.deadline) == _day(now))
      .toList();
}

/// Fraction of tasks completed, from 0.0 to 1.0.
double completionRate(List<StudyTask> tasks) {
  if (tasks.isEmpty) return 0;
  return tasks.where((task) => task.isDone).length / tasks.length;
}

/// Completion fraction per subject, useful for progress rings.
Map<String, double> progressBySubject(List<StudyTask> tasks) {
  final totals = <String, int>{};
  final done = <String, int>{};
  for (final task in tasks) {
    totals[task.subject] = (totals[task.subject] ?? 0) + 1;
    if (task.isDone) done[task.subject] = (done[task.subject] ?? 0) + 1;
  }
  return {
    for (final entry in totals.entries)
      entry.key: (done[entry.key] ?? 0) / entry.value,
  };
}

/// Consecutive active days ending today (or yesterday, so an unfinished
/// today does not break the streak).
int currentStreak(Set<DateTime> activeDays, DateTime today) {
  final days = activeDays.map(_day).toSet();
  var cursor = _day(today);
  if (!days.contains(cursor)) {
    cursor = cursor.subtract(const Duration(days: 1));
  }
  var streak = 0;
  while (days.contains(cursor)) {
    streak++;
    cursor = cursor.subtract(const Duration(days: 1));
  }
  return streak;
}

class PomodoroSession {
  const PomodoroSession({required this.focusMinutes, required this.breakMinutes});

  final int focusMinutes;
  final int breakMinutes;

  int get totalMinutes => focusMinutes + breakMinutes;
}

/// Split a study block into Pomodoro sessions. Every fourth break is a
/// long break. The final partial session keeps the remaining minutes.
List<PomodoroSession> pomodoroPlan(
  int totalMinutes, {
  int focusMinutes = 25,
  int shortBreakMinutes = 5,
  int longBreakMinutes = 15,
}) {
  if (totalMinutes <= 0) return const [];
  final sessions = <PomodoroSession>[];
  var remaining = totalMinutes;
  var index = 0;
  while (remaining > 0) {
    index++;
    final focus = remaining >= focusMinutes ? focusMinutes : remaining;
    remaining -= focus;
    var rest = 0;
    if (remaining > 0) {
      final wanted = index % 4 == 0 ? longBreakMinutes : shortBreakMinutes;
      rest = remaining >= wanted ? wanted : remaining;
      remaining -= rest;
    }
    sessions.add(PomodoroSession(focusMinutes: focus, breakMinutes: rest));
  }
  return sessions;
}

/// Greedily pick the most important open tasks that fit in the time
/// available today, in scheduled order.
List<StudyTask> planDay(List<StudyTask> tasks, int availableMinutes) {
  final picked = <StudyTask>[];
  var used = 0;
  for (final task in sortTasks(tasks)) {
    if (task.isDone) continue;
    if (used + task.estimatedMinutes <= availableMinutes) {
      picked.add(task);
      used += task.estimatedMinutes;
    }
  }
  return picked;
}
