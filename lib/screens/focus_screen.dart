import 'package:flutter/material.dart';

import '../planner_logic.dart';
import '../services/planner_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Pomodoro focus timer with animated progress ring and session presets.
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key, required this.store});

  final PlannerStore store;

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _presetMinutes = 25;
  String? _selectedTaskId;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(minutes: _presetMinutes),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          setState(() {});
        }
      });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _setPreset(int minutes) {
    setState(() {
      _presetMinutes = minutes;
      _controller
        ..stop()
        ..duration = Duration(minutes: minutes)
        ..value = 0;
    });
  }

  String get _remainingLabel {
    final totalSeconds = _presetMinutes * 60;
    final remaining = (totalSeconds * (1 - _controller.value)).ceil();
    final minutes = (remaining ~/ 60).toString().padLeft(2, '0');
    final seconds = (remaining % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final openTasks = widget.store.scheduledTasks.where((t) => !t.isDone).toList();
    final plan = pomodoroPlan(widget.store.plannedFocusMinutes);

    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 32),
      children: [
        const GradientHeader(
          title: 'Focus session',
          subtitle: 'One task, one timer, no distractions. '
              'Breaks are planned for you between sessions.',
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        Center(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 240,
                    height: 240,
                    child: CircularProgressIndicator(
                      value: _controller.value,
                      strokeWidth: 14,
                      color: AppColors.gold,
                      backgroundColor: AppColors.gold.withValues(alpha: 0.14),
                      strokeCap: StrokeCap.round,
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _remainingLabel,
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _controller.isAnimating
                            ? 'Focusing'
                            : _controller.value == 0
                                ? 'Ready when you are'
                                : 'Paused',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 25, label: Text('25 min')),
              ButtonSegment(value: 50, label: Text('50 min')),
              ButtonSegment(value: 90, label: Text('90 min')),
            ],
            selected: {_presetMinutes},
            onSelectionChanged: (value) => _setPreset(value.first),
          ),
        ),
        const SizedBox(height: 18),
        if (openTasks.isNotEmpty)
          DropdownButtonFormField<String>(
            value: _selectedTaskId ?? openTasks.first.id,
            decoration: const InputDecoration(labelText: 'Focus on'),
            items: [
              for (final task in openTasks)
                DropdownMenuItem(value: task.id, child: Text(task.title)),
            ],
            onChanged: (value) => setState(() => _selectedTaskId = value),
          ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            OutlinedButton.icon(
              onPressed: () => setState(() {
                _controller
                  ..stop()
                  ..value = 0;
              }),
              icon: const Icon(Icons.restart_alt),
              label: const Text('Reset'),
            ),
            const SizedBox(width: 14),
            FilledButton.icon(
              onPressed: () => setState(() {
                if (_controller.isAnimating) {
                  _controller.stop();
                } else {
                  _controller.forward();
                }
              }),
              icon: Icon(_controller.isAnimating ? Icons.pause : Icons.play_arrow),
              label: Text(_controller.isAnimating ? 'Pause' : 'Start focus'),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        const SectionHeader(title: "Today's session plan"),
        const SizedBox(height: 10),
        if (plan.isEmpty)
          const EmptyState(
            icon: Icons.self_improvement_outlined,
            title: 'No sessions planned',
            message: 'Add tasks in the planner and your Pomodoro sessions will appear here.',
          )
        else
          for (var i = 0; i < plan.length; i++)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.violet.withValues(alpha: 0.18),
                  child: Text('${i + 1}'),
                ),
                title: Text('Focus ${plan[i].focusMinutes} minutes'),
                subtitle: Text(
                  plan[i].breakMinutes == 0
                      ? 'Final session, then rest'
                      : 'Followed by a ${plan[i].breakMinutes} minute break',
                ),
              ),
            ),
      ],
    );
  }
}
