import 'package:flutter/material.dart';

import '../models/study_models.dart';
import '../planner_logic.dart';
import '../services/planner_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class PlannerScreen extends StatelessWidget {
  const PlannerScreen({super.key, required this.store});

  final PlannerStore store;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final now = DateTime.now();
        return Scaffold(
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page, 12, AppSpacing.page, 96,
            ),
            children: [
              const SectionHeader(title: 'All tasks'),
              const SizedBox(height: 4),
              Text(
                'Automatically ordered by priority and deadline. '
                'Completed tasks move to the bottom.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              for (final task in store.scheduledTasks)
                _TaskCard(
                  task: task,
                  color: store.colorForSubject(task.subject),
                  overdue: overdueTasks([task], now).isNotEmpty,
                  onToggle: (done) => store.toggleTask(task.id, done),
                ),
              const SizedBox(height: AppSpacing.sectionGap),
              const SectionHeader(title: 'Weekly timetable'),
              const SizedBox(height: 10),
              for (final entry in store.timetable)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: store
                          .colorForSubject(entry.subject)
                          .withValues(alpha: 0.18),
                      child: Text(
                        _weekdayShort(entry.weekday),
                        style: TextStyle(
                          color: store.colorForSubject(entry.subject),
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    title: Text(entry.subject),
                    subtitle: Text(
                      '${entry.timeLabel} · ${entry.durationMinutes} min · ${entry.focus}',
                    ),
                  ),
                ),
              const SizedBox(height: AppSpacing.sectionGap),
              const SectionHeader(title: 'Subjects and exams'),
              const SizedBox(height: 10),
              for (final subject in store.subjects)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: Container(
                      width: 14,
                      height: 44,
                      decoration: BoxDecoration(
                        color: subject.color,
                        borderRadius: BorderRadius.circular(99),
                      ),
                    ),
                    title: Text(subject.name),
                    subtitle: Text(
                      'Weekly target ${subject.weeklyTargetMinutes} min',
                    ),
                    trailing: Chip(label: Text('Exam in ${subject.daysToExam}d')),
                  ),
                ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddTask(context),
            backgroundColor: AppColors.gold,
            foregroundColor: AppColors.ink,
            icon: const Icon(Icons.add),
            label: const Text('Add task'),
          ),
        );
      },
    );
  }

  String _weekdayShort(int weekday) =>
      const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][weekday - 1];

  Future<void> _showAddTask(BuildContext context) async {
    final titleController = TextEditingController();
    var subject = store.subjects.first.name;
    var priority = Priority.medium;
    var minutes = 45.0;

    final created = await showModalBottomSheet<StudyTask>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'New study task',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(
                      labelText: 'Task title',
                      hintText: 'e.g. Revise attention mechanism notes',
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: subject,
                    decoration: const InputDecoration(labelText: 'Subject'),
                    items: [
                      for (final item in store.subjects)
                        DropdownMenuItem(value: item.name, child: Text(item.name)),
                    ],
                    onChanged: (value) {
                      if (value != null) setSheetState(() => subject = value);
                    },
                  ),
                  const SizedBox(height: 16),
                  SegmentedButton<Priority>(
                    segments: const [
                      ButtonSegment(value: Priority.low, label: Text('Low')),
                      ButtonSegment(value: Priority.medium, label: Text('Medium')),
                      ButtonSegment(value: Priority.high, label: Text('High')),
                    ],
                    selected: {priority},
                    onSelectionChanged: (value) {
                      setSheetState(() => priority = value.first);
                    },
                  ),
                  const SizedBox(height: 12),
                  Text('Estimated time: ${minutes.round()} minutes'),
                  Slider(
                    value: minutes,
                    min: 15,
                    max: 120,
                    divisions: 7,
                    activeColor: AppColors.gold,
                    onChanged: (value) => setSheetState(() => minutes = value),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        if (titleController.text.trim().isEmpty) return;
                        Navigator.pop(
                          context,
                          StudyTask(
                            id: DateTime.now().microsecondsSinceEpoch.toString(),
                            title: titleController.text.trim(),
                            subject: subject,
                            deadline: DateTime.now().add(const Duration(days: 1)),
                            priority: priority,
                            estimatedMinutes: minutes.round(),
                          ),
                        );
                      },
                      child: const Text('Add to planner'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    if (created != null) store.addTask(created);
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.color,
    required this.overdue,
    required this.onToggle,
  });

  final StudyTask task;
  final Color color;
  final bool overdue;
  final ValueChanged<bool> onToggle;

  Color get _priorityColor => switch (task.priority) {
        Priority.high => AppColors.coral,
        Priority.medium => AppColors.gold,
        Priority.low => AppColors.mint,
      };

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOut,
      margin: const EdgeInsets.only(bottom: 10),
      child: Card(
        margin: EdgeInsets.zero,
        child: ListTile(
          leading: Checkbox(
            value: task.isDone,
            activeColor: AppColors.gold,
            onChanged: (value) => onToggle(value ?? false),
          ),
          title: Text(
            task.title,
            style: TextStyle(
              decoration: task.isDone ? TextDecoration.lineThrough : null,
            ),
          ),
          subtitle: Text(
            '${task.subject} · ${task.estimatedMinutes} min'
            '${overdue ? ' · overdue' : ''}',
            style: TextStyle(color: overdue ? AppColors.coral : null),
          ),
          trailing: Chip(
            label: Text(task.priority.label),
            backgroundColor: _priorityColor.withValues(alpha: 0.16),
            labelStyle: TextStyle(color: _priorityColor, fontWeight: FontWeight.w600),
          ),
        ),
      ),
    );
  }
}
