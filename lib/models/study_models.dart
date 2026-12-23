import 'package:flutter/material.dart';

import '../planner_logic.dart';

export '../habit_logic.dart' show Habit;
export '../planner_logic.dart' show Priority, PriorityWeight, StudyTask, PomodoroSession;

class Subject {
  const Subject({
    required this.name,
    required this.color,
    required this.weeklyTargetMinutes,
    required this.examDate,
  });

  final String name;
  final Color color;
  final int weeklyTargetMinutes;
  final DateTime examDate;

  int get daysToExam => examDate.difference(DateTime.now()).inDays;
}

class TimetableEntry {
  const TimetableEntry({
    required this.subject,
    required this.weekday,
    required this.startHour,
    required this.durationMinutes,
    required this.focus,
  });

  final String subject;

  /// 1 = Monday ... 7 = Sunday, matching [DateTime.weekday].
  final int weekday;
  final int startHour;
  final int durationMinutes;
  final String focus;

  String get timeLabel {
    final hour = startHour % 12 == 0 ? 12 : startHour % 12;
    final suffix = startHour >= 12 ? 'PM' : 'AM';
    return '$hour:00 $suffix';
  }
}

class StudyReminder {
  const StudyReminder({
    required this.title,
    required this.time,
    required this.days,
    this.enabled = true,
  });

  final String title;
  final TimeOfDay time;
  final List<int> days;
  final bool enabled;

  String get scheduleLabel {
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final dayText = days.map((d) => names[d - 1]).join(', ');
    final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
    final minute = time.minute.toString().padLeft(2, '0');
    final suffix = time.hour >= 12 ? 'PM' : 'AM';
    return '$dayText · $hour:$minute $suffix';
  }
}

class DayStudyLog {
  const DayStudyLog({required this.day, required this.minutes, required this.tasksDone});

  final DateTime day;
  final int minutes;
  final int tasksDone;
}
