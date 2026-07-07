import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../data/models/workout_session.dart';
import '../../state/providers.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appControllerProvider);
    final sessions = data.recentSessions;
    final theme = Theme.of(context);
    final df = DateFormat('EEE, MMM d');

    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            children: [
              Expanded(child: _Stat(label: 'Current streak', value: '${data.currentStreak}')),
              Expanded(child: _Stat(label: 'Longest', value: '${data.profile?.longestStreak ?? 0}')),
              Expanded(child: _Stat(label: 'Sessions', value: '${data.sessions.length}')),
            ],
          ),
          const SizedBox(height: 16),
          if (sessions.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 48),
              child: Center(
                child: Text('No sessions yet — your history shows up here.',
                    style: theme.textTheme.bodyMedium),
              ),
            ),
          for (final s in sessions)
            Card(
              child: ListTile(
                leading: _DayBadge(type: s.dayType),
                title: Text(s.dayType.label),
                subtitle: Text(df.format(s.date)),
                trailing: s.durationSeconds == null
                    ? null
                    : Text('${(s.durationSeconds! / 60).round()} min'),
              ),
            ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(value, style: theme.textTheme.headlineMedium),
        Text(label, style: theme.textTheme.bodySmall, textAlign: TextAlign.center),
      ],
    );
  }
}

class _DayBadge extends StatelessWidget {
  const _DayBadge({required this.type});
  final DayType type;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, color) = switch (type) {
      DayType.ladder => (Icons.stairs, scheme.primary),
      DayType.rest => (Icons.bedtime_outlined, scheme.outline),
    };
    return CircleAvatar(
      backgroundColor: color.withValues(alpha: 0.2),
      child: Icon(icon, color: color, size: 20),
    );
  }
}
