import 'package:flutter/material.dart';

import '../habit_logic.dart';
import '../models/study_models.dart';
import '../planner_logic.dart';
import '../theme/app_theme.dart';

/// App state and sample data for Study Planner.
///
/// In production this store is backed by local persistence; the public
/// surface (tasks, subjects, timetable, reminders, analytics) stays the
/// same, so screens never change when storage does.
class PlannerStore extends ChangeNotifier {
  PlannerStore() {
    final now = DateTime.now();
    _tasks = [
      StudyTask(
        id: 't1',
        title: 'Revise neural network architectures',
        subject: 'Artificial Intelligence',
        deadline: now,
        priority: Priority.high,
        estimatedMinutes: 50,
      ),
      StudyTask(
        id: 't2',
        title: 'Tokenization and embeddings practice set',
        subject: 'Natural Language Processing',
        deadline: now.add(const Duration(days: 1)),
        priority: Priority.high,
        estimatedMinutes: 45,
      ),
      StudyTask(
        id: 't3',
        title: 'Boundary value analysis lab report',
        subject: 'Software Testing',
        deadline: now.add(const Duration(days: 2)),
        priority: Priority.medium,
        estimatedMinutes: 60,
      ),
      StudyTask(
        id: 't4',
        title: 'Model driven engineering reading',
        subject: 'Software Engineering',
        deadline: now.add(const Duration(days: 3)),
        priority: Priority.medium,
        estimatedMinutes: 40,
        isDone: true,
      ),
      StudyTask(
        id: 't5',
        title: 'Database normalisation exercises',
        subject: 'Databases',
        deadline: now.subtract(const Duration(days: 1)),
        priority: Priority.low,
        estimatedMinutes: 35,
      ),
      StudyTask(
        id: 't6',
        title: 'Research methods literature notes',
        subject: 'Research Methods',
        deadline: now.add(const Duration(days: 4)),
        priority: Priority.low,
        estimatedMinutes: 55,
        isDone: true,
      ),
    ];
    _habits = [
      Habit(
        id: 'h1',
        name: 'Morning revision sprint',
        cue: 'After breakfast',
        iconKey: 'book',
        accentIndex: 0,
        targetDaysPerWeek: 6,
        reminderHour: 8,
        completedDays: _habitHistory(now, days: 45, missedOffsets: {6, 13, 21, 29, 37}),
      ),
      Habit(
        id: 'h2',
        name: 'Code practice session',
        cue: 'After lunch',
        iconKey: 'code',
        accentIndex: 1,
        targetDaysPerWeek: 5,
        reminderHour: 14,
        completedDays: _habitHistory(now, days: 38, missedOffsets: {0, 3, 9, 16, 23, 30}),
      ),
      Habit(
        id: 'h3',
        name: 'Evening walk and stretch',
        cue: 'After evening study',
        iconKey: 'fitness',
        accentIndex: 2,
        targetDaysPerWeek: 5,
        reminderHour: 18,
        reminderMinute: 30,
        completedDays: _habitHistory(now, days: 30, missedOffsets: {0, 1, 6, 13, 20, 27}),
      ),
      Habit(
        id: 'h4',
        name: 'Vocabulary flashcards',
        cue: 'Before bed',
        iconKey: 'language',
        accentIndex: 3,
        targetDaysPerWeek: 7,
        reminderHour: 21,
        completedDays: _habitHistory(now, days: 24, missedOffsets: {4, 11, 18}),
      ),
      Habit(
        id: 'h5',
        name: 'Plan tomorrow tonight',
        cue: 'After dinner',
        iconKey: 'plan',
        accentIndex: 4,
        targetDaysPerWeek: 6,
        reminderHour: 22,
        completedDays: _habitHistory(now, days: 16, missedOffsets: {2, 9}),
      ),
    ];
  }

  /// Sample history: the last [days] days completed, except the given
  /// offsets from today, so streaks, heatmaps, and insights have a
  /// realistic shape on first launch.
  static Set<DateTime> _habitHistory(
    DateTime now, {
    required int days,
    required Set<int> missedOffsets,
  }) {
    return {
      for (var offset = 0; offset < days; offset++)
        if (!missedOffsets.contains(offset))
          habitDay(now).subtract(Duration(days: offset)),
    };
  }

  late List<StudyTask> _tasks;
  late List<Habit> _habits;

  List<StudyTask> get tasks => List.unmodifiable(_tasks);
  List<StudyTask> get scheduledTasks => sortTasks(_tasks);

  final List<Subject> subjects = [
    Subject(
      name: 'Artificial Intelligence',
      color: AppColors.gold,
      weeklyTargetMinutes: 420,
      examDate: DateTime.now().add(const Duration(days: 18)),
    ),
    Subject(
      name: 'Natural Language Processing',
      color: AppColors.violet,
      weeklyTargetMinutes: 360,
      examDate: DateTime.now().add(const Duration(days: 24)),
    ),
    Subject(
      name: 'Software Testing',
      color: AppColors.mint,
      weeklyTargetMinutes: 300,
      examDate: DateTime.now().add(const Duration(days: 12)),
    ),
    Subject(
      name: 'Software Engineering',
      color: AppColors.sky,
      weeklyTargetMinutes: 300,
      examDate: DateTime.now().add(const Duration(days: 30)),
    ),
    Subject(
      name: 'Databases',
      color: AppColors.coral,
      weeklyTargetMinutes: 240,
      examDate: DateTime.now().add(const Duration(days: 9)),
    ),
  ];

  final List<TimetableEntry> timetable = const [
    TimetableEntry(subject: 'Artificial Intelligence', weekday: 1, startHour: 9, durationMinutes: 90, focus: 'Deep learning concepts'),
    TimetableEntry(subject: 'Natural Language Processing', weekday: 2, startHour: 11, durationMinutes: 90, focus: 'Transformers and attention'),
    TimetableEntry(subject: 'Software Testing', weekday: 3, startHour: 14, durationMinutes: 60, focus: 'Test design techniques'),
    TimetableEntry(subject: 'Software Engineering', weekday: 4, startHour: 10, durationMinutes: 90, focus: 'Architecture quality'),
    TimetableEntry(subject: 'Databases', weekday: 5, startHour: 16, durationMinutes: 60, focus: 'Query optimisation'),
    TimetableEntry(subject: 'Artificial Intelligence', weekday: 6, startHour: 10, durationMinutes: 120, focus: 'Weekly revision and past papers'),
  ];

  final List<StudyReminder> reminders = const [
    StudyReminder(title: 'Morning study block', time: TimeOfDay(hour: 8, minute: 30), days: [1, 2, 3, 4, 5]),
    StudyReminder(title: 'Evening revision', time: TimeOfDay(hour: 19, minute: 0), days: [1, 2, 3, 4, 5, 6]),
    StudyReminder(title: 'Weekly planning', time: TimeOfDay(hour: 18, minute: 0), days: [7]),
  ];

  /// Last seven days of study activity, oldest first.
  List<DayStudyLog> get weeklyLog {
    final now = DateTime.now();
    const minutes = [95, 130, 80, 160, 120, 185, 140];
    const done = [2, 3, 2, 4, 3, 5, 3];
    return [
      for (var i = 0; i < 7; i++)
        DayStudyLog(
          day: now.subtract(Duration(days: 6 - i)),
          minutes: minutes[i],
          tasksDone: done[i],
        ),
    ];
  }

  int get streak {
    final active = weeklyLog
        .where((log) => log.minutes > 0)
        .map((log) => log.day)
        .toSet();
    return currentStreak(active, DateTime.now());
  }

  double get overallProgress => completionRate(_tasks);

  List<StudyTask> get todaysPlan => planDay(_tasks, 150);

  int get plannedFocusMinutes =>
      todaysPlan.fold<int>(0, (sum, t) => sum + t.estimatedMinutes);

  List<String> get insights {
    final overdue = overdueTasks(_tasks, DateTime.now());
    final result = <String>[];
    if (overdue.isNotEmpty) {
      result.add(
        '${overdue.length} task${overdue.length == 1 ? '' : 's'} overdue. '
        'Start with "${overdue.first.title}" to clear the backlog.',
      );
    }
    final nearest = [...subjects]
      ..sort((a, b) => a.daysToExam.compareTo(b.daysToExam));
    result.add(
      '${nearest.first.name} exam is in ${nearest.first.daysToExam} days. '
      'Keep its weekly target of ${nearest.first.weeklyTargetMinutes} minutes protected.',
    );
    final weekMinutes = weeklyLog.fold<int>(0, (sum, l) => sum + l.minutes);
    result.add(
      'You studied $weekMinutes minutes this week across '
      '${weeklyLog.where((l) => l.minutes > 0).length} active days.',
    );
    return result;
  }

  void addTask(StudyTask task) {
    _tasks = [..._tasks, task];
    notifyListeners();
  }

  void toggleTask(String id, bool done) {
    _tasks = [
      for (final task in _tasks)
        if (task.id == id)
          task.copyWith(isDone: done, completedAt: done ? DateTime.now() : null)
        else
          task,
    ];
    notifyListeners();
  }

  List<Habit> get habits => List.unmodifiable(_habits);

  int get habitsDoneToday =>
      _habits.where((habit) => isDoneOn(habit, DateTime.now())).length;

  int get habitMomentum => weeklyMomentumScore(_habits, DateTime.now());

  int get bestHabitStreak {
    var best = 0;
    for (final habit in _habits) {
      final streak = currentHabitStreak(habit, DateTime.now());
      if (streak > best) best = streak;
    }
    return best;
  }

  List<Habit> get habitsAtRisk => atRiskHabits(_habits, DateTime.now());

  List<CoachInsight> get habitInsights => coachInsights(_habits, DateTime.now());

  void addHabit(Habit habit) {
    _habits = [..._habits, habit];
    notifyListeners();
  }

  void toggleHabitToday(String id) {
    final today = DateTime.now();
    _habits = [
      for (final habit in _habits)
        if (habit.id == id) toggleHabitDay(habit, today) else habit,
    ];
    notifyListeners();
  }

  Color colorForSubject(String name) {
    for (final subject in subjects) {
      if (subject.name == name) return subject.color;
    }
    return AppColors.violet;
  }
}
