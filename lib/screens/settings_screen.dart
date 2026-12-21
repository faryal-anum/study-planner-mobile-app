import 'package:flutter/material.dart';

import '../services/planner_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.store,
    required this.themeMode,
    required this.onThemeModeChanged,
  });

  final PlannerStore store;
  final ThemeMode themeMode;
  final ValueChanged<ThemeMode> onThemeModeChanged;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _remindersEnabled = true;
  int _dailyGoalMinutes = 150;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(AppSpacing.page, 12, AppSpacing.page, 32),
      children: [
        const GradientHeader(
          title: 'Settings',
          subtitle: 'Tune the planner to your routine. '
              'Your data stays on this device.',
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        const SectionHeader(title: 'Appearance'),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.brightness_auto_outlined),
                  label: Text('System'),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode_outlined),
                  label: Text('Light'),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode_outlined),
                  label: Text('Dark'),
                ),
              ],
              selected: {widget.themeMode},
              onSelectionChanged: (value) =>
                  widget.onThemeModeChanged(value.first),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        const SectionHeader(title: 'Study preferences'),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                title: const Text('Study reminders'),
                subtitle: const Text('Gentle nudges before planned blocks'),
                value: _remindersEnabled,
                activeThumbColor: AppColors.gold,
                onChanged: (value) =>
                    setState(() => _remindersEnabled = value),
              ),
              ListTile(
                title: Text('Daily goal: $_dailyGoalMinutes minutes'),
                subtitle: Slider(
                  value: _dailyGoalMinutes.toDouble(),
                  min: 30,
                  max: 360,
                  divisions: 11,
                  activeColor: AppColors.gold,
                  onChanged: (value) =>
                      setState(() => _dailyGoalMinutes = value.round()),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.sectionGap),
        const SectionHeader(title: 'Reminders'),
        const SizedBox(height: 10),
        for (final reminder in widget.store.reminders)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: const Icon(
                Icons.notifications_outlined,
                color: AppColors.violet,
              ),
              title: Text(reminder.title),
              subtitle: Text(reminder.scheduleLabel),
              trailing: Switch(
                value: reminder.enabled && _remindersEnabled,
                activeThumbColor: AppColors.gold,
                onChanged: _remindersEnabled ? (_) {} : null,
              ),
            ),
          ),
        const SizedBox(height: AppSpacing.sectionGap),
        const SectionHeader(title: 'About'),
        const SizedBox(height: 10),
        const Card(
          child: ListTile(
            leading: Icon(Icons.school_outlined, color: AppColors.gold),
            title: Text('Study Planner'),
            subtitle: Text(
              'Designed and built by Faryal Anum, '
              'Software Engineer and Graphic Designer.',
            ),
          ),
        ),
      ],
    );
  }
}
