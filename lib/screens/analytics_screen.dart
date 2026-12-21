import 'package:flutter/material.dart';

import '../planner_logic.dart';
import '../services/planner_store.dart';
import '../theme/app_theme.dart';
import '../widgets/charts.dart';
import '../widgets/common.dart';

class AnalyticsScreen extends StatelessWidget {
  const AnalyticsScreen({super.key, required this.store});

  final PlannerStore store;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final log = store.weeklyLog;
        final weekMinutes = log.fold<int>(0, (sum, l) => sum + l.minutes);
        final subjectProgress = progressBySubject(store.tasks);
        final segments = [
          for (final subject in store.subjects)
            ChartSegment(
              label: subject.name,
              value: subject.weeklyTargetMinutes.toDouble(),
              color: subject.color,
            ),
        ];

        return ListView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page, 12, AppSpacing.page, 32,
          ),
          children: [
            const SectionHeader(title: 'Weekly analytics'),
            const SizedBox(height: 4),
            Text(
              'Consistency beats intensity. Here is your last seven days.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    icon: Icons.schedule_outlined,
                    value: '${(weekMinutes / 60).toStringAsFixed(1)} h',
                    label: 'Studied this week',
                    color: AppColors.gold,
                  ),
                ),
                const SizedBox(width: AppSpacing.gap),
                Expanded(
                  child: StatCard(
                    icon: Icons.task_alt_outlined,
                    value: '${log.fold<int>(0, (s, l) => s + l.tasksDone)}',
                    label: 'Tasks completed',
                    color: AppColors.mint,
                  ),
                ),
                const SizedBox(width: AppSpacing.gap),
                Expanded(
                  child: StatCard(
                    icon: Icons.local_fire_department_outlined,
                    value: '${store.streak} days',
                    label: 'Current streak',
                    color: AppColors.coral,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sectionGap),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Study minutes per day',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    BarChart(
                      values: [for (final day in log) day.minutes.toDouble()],
                      labels: [
                        for (final day in log)
                          const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'][day.day.weekday - 1],
                      ],
                      color: AppColors.violet,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.gap),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Momentum trend',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    LineChart(
                      values: [for (final day in log) day.minutes.toDouble()],
                      color: AppColors.gold,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.gap),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Weekly target by subject',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        DonutChart(
                          segments: segments,
                          centerLabel: '${(segments.fold<double>(0, (s, e) => s + e.value) / 60).toStringAsFixed(0)} h\ntarget',
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            children: [
                              for (final segment in segments)
                                LegendRow(
                                  color: segment.color,
                                  label: segment.label,
                                  value: '${segment.value.round()} min',
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sectionGap),
            const SectionHeader(title: 'Subject progress'),
            const SizedBox(height: 10),
            for (final subject in store.subjects)
              Card(
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(subject.name),
                          Text(
                            '${((subjectProgress[subject.name] ?? 0) * 100).round()}%',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: subjectProgress[subject.name] ?? 0,
                        minHeight: 9,
                        borderRadius: BorderRadius.circular(99),
                        color: subject.color,
                        backgroundColor: subject.color.withValues(alpha: 0.14),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
