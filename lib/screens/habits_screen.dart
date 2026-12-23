import 'package:flutter/material.dart';

import '../habit_logic.dart';
import '../services/planner_store.dart';
import '../theme/app_theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';

/// Icon choices for habits. Keys are stored on the pure Dart [Habit]
/// model; only this screen knows which Material icon each key means.
const _habitIcons = <String, IconData>{
  'book': Icons.menu_book_outlined,
  'code': Icons.code,
  'fitness': Icons.directions_walk,
  'language': Icons.translate,
  'plan': Icons.event_note_outlined,
  'music': Icons.music_note_outlined,
  'brush': Icons.brush_outlined,
  'water': Icons.water_drop_outlined,
  'meditate': Icons.self_improvement_outlined,
  'write': Icons.edit_note_outlined,
};

const _habitIconLabels = <String, String>{
  'book': 'Reading',
  'code': 'Coding',
  'fitness': 'Movement',
  'language': 'Language',
  'plan': 'Planning',
  'music': 'Music',
  'brush': 'Design',
  'water': 'Hydration',
  'meditate': 'Mindfulness',
  'write': 'Writing',
};

Color _accentFor(Habit habit) =>
    AppColors.subjectPalette[habit.accentIndex % AppColors.subjectPalette.length];

String _reminderLabel(int hour, int minute) {
  final displayHour = hour % 12 == 0 ? 12 : hour % 12;
  final suffix = hour >= 12 ? 'PM' : 'AM';
  return '$displayHour:${minute.toString().padLeft(2, '0')} $suffix';
}

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key, required this.store});

  final PlannerStore store;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final now = DateTime.now();
        final momentum = store.habitMomentum;
        return Scaffold(
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.page, 12, AppSpacing.page, 96,
            ),
            children: [
              GradientHeader(
                title: 'Habits that stick',
                subtitle: 'Momentum is ${momentumLabel(momentum).toLowerCase()} '
                    'at $momentum. ${store.habitsDoneToday} of '
                    '${store.habits.length} habits done today.',
                trailing: ProgressRing(
                  fraction: momentum / 100,
                  label: 'momentum',
                  size: 104,
                  color: AppColors.gold,
                ),
              ),
              const SizedBox(height: AppSpacing.sectionGap),
              Row(
                children: [
                  Expanded(
                    child: StatCard(
                      icon: Icons.local_fire_department,
                      value: '${store.bestHabitStreak} days',
                      label: 'Best streak',
                      color: AppColors.coral,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.gap),
                  Expanded(
                    child: StatCard(
                      icon: Icons.check_circle_outline,
                      value: '${store.habitsDoneToday}/${store.habits.length}',
                      label: 'Done today',
                      color: AppColors.mint,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.gap),
                  Expanded(
                    child: StatCard(
                      icon: Icons.warning_amber_outlined,
                      value: '${store.habitsAtRisk.length}',
                      label: 'Streaks at risk',
                      color: AppColors.gold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sectionGap),
              SectionHeader(
                title: "Today's habits",
                actionLabel: 'Add habit',
                onAction: () => _showAddHabit(context),
              ),
              const SizedBox(height: 10),
              if (store.habits.isEmpty)
                const EmptyState(
                  icon: Icons.eco_outlined,
                  title: 'No habits yet',
                  message: 'Add one small habit and attach it to a cue '
                      'you already do every day.',
                )
              else
                for (final habit in store.habits)
                  _HabitCard(
                    habit: habit,
                    doneToday: isDoneOn(habit, now),
                    streak: currentHabitStreak(habit, now),
                    atRisk: isStreakAtRisk(habit, now),
                    onToggle: () => store.toggleHabitToday(habit.id),
                    onTap: () => _showHabitDetail(context, habit),
                  ),
              const SizedBox(height: AppSpacing.sectionGap),
              const SectionHeader(title: 'Milestones'),
              const SizedBox(height: 10),
              _MilestoneRow(bestStreak: store.bestHabitStreak),
              const SizedBox(height: AppSpacing.sectionGap),
              const SectionHeader(title: 'Consistency map'),
              const SizedBox(height: 4),
              Text(
                'Last 12 weeks. Brighter cells mean more habits completed '
                'that day; the gold outline is today.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              _HeatmapCard(habits: store.habits, today: now),
              const SizedBox(height: AppSpacing.sectionGap),
              const SectionHeader(title: 'Smart coach insights'),
              const SizedBox(height: 4),
              Text(
                'Smart insights from your streaks, momentum, and weekly '
                'patterns. Every suggestion points back to your own data.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 10),
              for (final insight in store.habitInsights)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: AppColors.gold.withValues(alpha: 0.16),
                      child: Icon(_insightIcon(insight.kind), color: AppColors.gold, size: 20),
                    ),
                    title: Text(insight.title),
                    subtitle: Text(insight.message),
                  ),
                ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            onPressed: () => _showAddHabit(context),
            backgroundColor: AppColors.gold,
            foregroundColor: AppColors.ink,
            icon: const Icon(Icons.add),
            label: const Text('Add habit'),
          ),
        );
      },
    );
  }

  IconData _insightIcon(CoachInsightKind kind) => switch (kind) {
        CoachInsightKind.rescue => Icons.warning_amber_outlined,
        CoachInsightKind.milestone => Icons.emoji_events_outlined,
        CoachInsightKind.momentum => Icons.trending_up,
        CoachInsightKind.pattern => Icons.calendar_month_outlined,
        CoachInsightKind.shrink => Icons.tune,
        CoachInsightKind.celebrate => Icons.celebration_outlined,
      };

  Future<void> _showHabitDetail(BuildContext context, Habit habit) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return AnimatedBuilder(
          animation: store,
          builder: (context, _) {
            final current = store.habits.firstWhere((h) => h.id == habit.id);
            final now = DateTime.now();
            final streak = currentHabitStreak(current, now);
            final strength = habitStrength(current, now);
            final next = nextMilestone(streak);
            final accent = _accentFor(current);
            return Padding(
              padding: EdgeInsets.fromLTRB(
                24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 26,
                        backgroundColor: accent.withValues(alpha: 0.18),
                        child: Icon(
                          _habitIcons[current.iconKey] ?? Icons.eco_outlined,
                          color: accent,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              current.name,
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            Text(
                              '${current.cue} · '
                              '${_reminderLabel(current.reminderHour, current.reminderMinute)} · '
                              '${current.targetDaysPerWeek} days a week',
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: StatCard(
                          icon: Icons.local_fire_department,
                          value: '$streak days',
                          label: 'Current streak',
                          color: AppColors.coral,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.gap),
                      Expanded(
                        child: StatCard(
                          icon: Icons.emoji_events_outlined,
                          value: '${longestHabitStreak(current)} days',
                          label: 'Longest streak',
                          color: AppColors.gold,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.gap),
                      Expanded(
                        child: StatCard(
                          icon: Icons.insights_outlined,
                          value: '${(habitCompletionRate(current, end: now) * 100).round()}%',
                          label: 'Last 28 days',
                          color: AppColors.mint,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Habit strength',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${strength.round()} · ${strengthLabel(strength)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: strength / 100,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(99),
                    color: AppColors.mint,
                    backgroundColor: AppColors.mint.withValues(alpha: 0.14),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    next == null
                        ? 'Every milestone reached. This habit is part of who you are.'
                        : 'Next milestone: $next days, '
                            '${next - streak} to go.',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: milestoneProgress(streak),
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(99),
                    color: AppColors.gold,
                    backgroundColor: AppColors.gold.withValues(alpha: 0.14),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Last 14 days',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      for (var offset = 13; offset >= 0; offset--)
                        Expanded(
                          child: _DayDot(
                            done: isDoneOn(
                              current,
                              now.subtract(Duration(days: offset)),
                            ),
                            isToday: offset == 0,
                            weekday: now.subtract(Duration(days: offset)).weekday,
                            color: accent,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () => store.toggleHabitToday(current.id),
                      icon: Icon(
                        isDoneOn(current, now)
                            ? Icons.undo
                            : Icons.check_circle_outline,
                      ),
                      label: Text(
                        isDoneOn(current, now)
                            ? 'Undo today'
                            : 'Mark done today',
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showAddHabit(BuildContext context) async {
    final nameController = TextEditingController();
    final cueController = TextEditingController();
    var iconKey = 'book';
    var targetDays = 5.0;
    var minutes = 20.0;
    var reminder = const TimeOfDay(hour: 8, minute: 0);

    final created = await showModalBottomSheet<Habit>(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final plan = generateHabitPlan(
              goal: nameController.text.trim().isEmpty
                  ? 'your new habit'
                  : nameController.text.trim(),
              minutesPerDay: minutes.round(),
              preferredHour: reminder.hour,
              preferredMinute: reminder.minute,
              startDay: DateTime.now(),
            );
            return Padding(
              padding: EdgeInsets.fromLTRB(
                24, 24, 24, MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'New habit',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Small, daily, and attached to a cue beats big and rare.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: nameController,
                      onChanged: (_) => setSheetState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Habit name',
                        hintText: 'e.g. Read 10 pages',
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: cueController,
                      decoration: const InputDecoration(
                        labelText: 'Cue (when will it happen?)',
                        hintText: 'e.g. After breakfast',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Icon',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final entry in _habitIcons.entries)
                          ChoiceChip(
                            label: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(entry.value, size: 16),
                                const SizedBox(width: 6),
                                Text(_habitIconLabels[entry.key] ?? entry.key),
                              ],
                            ),
                            selected: iconKey == entry.key,
                            showCheckmark: false,
                            onSelected: (_) =>
                                setSheetState(() => iconKey = entry.key),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text('Target: ${targetDays.round()} days a week'),
                    Slider(
                      value: targetDays,
                      min: 1,
                      max: 7,
                      divisions: 6,
                      activeColor: AppColors.gold,
                      onChanged: (value) =>
                          setSheetState(() => targetDays = value),
                    ),
                    Text('Session length: ${minutes.round()} minutes'),
                    Slider(
                      value: minutes,
                      min: 5,
                      max: 60,
                      divisions: 11,
                      activeColor: AppColors.mint,
                      onChanged: (value) =>
                          setSheetState(() => minutes = value),
                    ),
                    const SizedBox(height: 4),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final picked = await showTimePicker(
                          context: context,
                          initialTime: reminder,
                        );
                        if (picked != null && context.mounted) {
                          setSheetState(() => reminder = picked);
                        }
                      },
                      icon: const Icon(Icons.schedule_outlined),
                      label: Text(
                        'Reminder at ${_reminderLabel(reminder.hour, reminder.minute)}',
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      'Your 7 day smart plan',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    for (var i = 0; i < plan.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 13,
                              backgroundColor:
                                  AppColors.violet.withValues(alpha: 0.18),
                              child: Text(
                                '${i + 1}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.violet,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(child: Text(plan[i].title)),
                            Text(
                              '${plan[i].minutes} min',
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () {
                          if (nameController.text.trim().isEmpty) return;
                          Navigator.pop(
                            context,
                            Habit(
                              id: DateTime.now().microsecondsSinceEpoch.toString(),
                              name: nameController.text.trim(),
                              cue: cueController.text.trim().isEmpty
                                  ? 'After breakfast'
                                  : cueController.text.trim(),
                              iconKey: iconKey,
                              accentIndex: store.habits.length %
                                  AppColors.subjectPalette.length,
                              targetDaysPerWeek: targetDays.round(),
                              reminderHour: reminder.hour,
                              reminderMinute: reminder.minute,
                            ),
                          );
                        },
                        child: const Text('Start this habit'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (created != null) store.addHabit(created);
  }
}

class _HabitCard extends StatelessWidget {
  const _HabitCard({
    required this.habit,
    required this.doneToday,
    required this.streak,
    required this.atRisk,
    required this.onToggle,
    required this.onTap,
  });

  final Habit habit;
  final bool doneToday;
  final int streak;
  final bool atRisk;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = _accentFor(habit);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.cardRadius),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            children: [
              Checkbox(
                value: doneToday,
                activeColor: AppColors.gold,
                onChanged: (_) => onToggle(),
              ),
              CircleAvatar(
                backgroundColor: accent.withValues(alpha: 0.18),
                child: Icon(
                  _habitIcons[habit.iconKey] ?? Icons.eco_outlined,
                  color: accent,
                  size: 20,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      habit.name,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        decoration:
                            doneToday ? TextDecoration.lineThrough : null,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${habit.cue} · '
                      '${_reminderLabel(habit.reminderHour, habit.reminderMinute)} · '
                      '${habit.targetDaysPerWeek} days a week',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    if (atRisk)
                      const Padding(
                        padding: EdgeInsets.only(top: 3),
                        child: Text(
                          'Streak at risk: yesterday was missed',
                          style: TextStyle(
                            color: AppColors.coral,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.coral.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.local_fire_department,
                      color: AppColors.coral,
                      size: 15,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${streak}d',
                      style: const TextStyle(
                        color: AppColors.coral,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MilestoneRow extends StatelessWidget {
  const _MilestoneRow({required this.bestStreak});

  final int bestStreak;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final milestone in habitMilestones)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Chip(
                avatar: Icon(
                  bestStreak >= milestone
                      ? Icons.check_circle
                      : Icons.emoji_events_outlined,
                  size: 17,
                  color: bestStreak >= milestone
                      ? AppColors.gold
                      : Theme.of(context).colorScheme.onSurfaceVariant,
                ),
                label: Text('$milestone days'),
                backgroundColor: bestStreak >= milestone
                    ? AppColors.gold.withValues(alpha: 0.18)
                    : null,
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: bestStreak >= milestone ? AppColors.gold : null,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HeatmapCard extends StatelessWidget {
  const _HeatmapCard({required this.habits, required this.today});

  final List<Habit> habits;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final rows = habitHeatmap(habits, today);
    const dayLabels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            for (var row = 0; row < rows.length; row++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    SizedBox(
                      width: 36,
                      child: Text(
                        dayLabels[row],
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                    for (final cell in rows[row])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: Container(
                              decoration: BoxDecoration(
                                color: _cellColor(cell),
                                borderRadius: BorderRadius.circular(4),
                                border: cell.date == habitDay(today)
                                    ? Border.all(color: AppColors.gold, width: 1.6)
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Text('Less', style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(width: 6),
                for (final intensity in const [0.0, 0.25, 0.5, 0.75, 1.0])
                  Container(
                    width: 13,
                    height: 13,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      color: _intensityColor(intensity),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                const SizedBox(width: 6),
                Text('More', style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Color _cellColor(HeatmapCell cell) {
    if (cell.isFuture) return Colors.transparent;
    return _intensityColor(cell.intensity);
  }

  Color _intensityColor(double intensity) {
    if (intensity <= 0) return AppColors.violet.withValues(alpha: 0.10);
    return AppColors.mint.withValues(alpha: 0.25 + 0.75 * intensity);
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.done,
    required this.isToday,
    required this.weekday,
    required this.color,
  });

  final bool done;
  final bool isToday;
  final int weekday;
  final Color color;

  @override
  Widget build(BuildContext context) {
    const letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return Column(
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: done ? color : color.withValues(alpha: 0.12),
            border: isToday ? Border.all(color: AppColors.gold, width: 1.8) : null,
          ),
          child: done
              ? const Icon(Icons.check, size: 13, color: Colors.white)
              : null,
        ),
        const SizedBox(height: 4),
        Text(
          letters[weekday - 1],
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}
