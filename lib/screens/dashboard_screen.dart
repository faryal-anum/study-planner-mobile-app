import 'package:flutter/material.dart';

import '../planner_logic.dart';
import '../services/planner_store.dart';
import '../theme/app_theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.store, required this.onOpenPlanner});

  final PlannerStore store;
  final VoidCallback onOpenPlanner;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final overdue = overdueTasks(store.tasks, DateTime.now());
        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page, 12, AppSpacing.page, 32,
          ),
          children: [
            GradientHeader(
              title: 'Good day, scholar',
              subtitle: 'Your smart plan is ready. '
                  '${store.todaysPlan.length} focus tasks, '
                  '${store.plannedFocusMinutes} minutes of deep work.',
              trailing: ProgressRing(
                fraction: store.overallProgress,
                label: 'complete',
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
                    value: '${store.streak} days',
                    label: 'Study streak',
                    color: AppColors.coral,
                  ),
                ),
                const SizedBox(width: AppSpacing.gap),
                Expanded(
                  child: StatCard(
                    icon: Icons.timer_outlined,
                    value: '${store.plannedFocusMinutes} min',
                    label: 'Planned today',
                    color: AppColors.violet,
                  ),
                ),
                const SizedBox(width: AppSpacing.gap),
                Expanded(
                  child: StatCard(
                    icon: Icons.warning_amber_outlined,
                    value: '${overdue.length}',
                    label: 'Overdue tasks',
                    color: AppColors.gold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sectionGap),
            SectionHeader(
              title: "Today's focus plan",
              actionLabel: 'Open planner',
              onAction: onOpenPlanner,
            ),
            const SizedBox(height: 10),
            if (store.todaysPlan.isEmpty)
              const EmptyState(
                icon: Icons.celebration_outlined,
                title: 'All clear for today',
                message: 'No open tasks fit the plan. Add a task or enjoy a well earned break.',
              )
            else
              for (final task in store.todaysPlan)
                Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: store
                          .colorForSubject(task.subject)
                          .withValues(alpha: 0.18),
                      child: Icon(
                        Icons.menu_book_outlined,
                        color: store.colorForSubject(task.subject),
                        size: 20,
                      ),
                    ),
                    title: Text(task.title),
                    subtitle: Text(
                      '${task.subject} · ${task.estimatedMinutes} min · ${task.priority.label} priority',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.check_circle_outline),
                      tooltip: 'Mark done',
                      onPressed: () => store.toggleTask(task.id, true),
                    ),
                  ),
                ),
            const SizedBox(height: AppSpacing.sectionGap),
            const SectionHeader(title: 'Smart insights'),
            const SizedBox(height: 10),
            for (final insight in store.insights)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: ListTile(
                  leading: const Icon(Icons.auto_awesome, color: AppColors.gold),
                  title: Text(insight),
                ),
              ),
          ],
        );
      },
    );
  }
}
