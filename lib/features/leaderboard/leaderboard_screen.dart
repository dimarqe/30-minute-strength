import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/leaderboard_entry.dart';
import '../../state/providers.dart';

class LeaderboardScreen extends ConsumerStatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  ConsumerState<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends ConsumerState<LeaderboardScreen> {
  String? _filter; // null = all levels

  @override
  Widget build(BuildContext context) {
    final remote = ref.watch(remoteSyncProvider);
    final data = ref.watch(appControllerProvider);

    if (!remote.isAvailable) {
      return _CenteredMessage(
        icon: Icons.cloud_off,
        title: 'Leaderboard is offline',
        body: 'Connect Supabase (see the README) to compete on the streak '
            'leaderboard. Your local streak is ${data.currentStreak} days.',
      );
    }

    final async = ref.watch(leaderboardProvider(_filter));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Leaderboard'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8, left: 12, right: 12),
            child: Row(
              children: [
                _FilterChip(label: 'All', selected: _filter == null, onTap: () => setState(() => _filter = null)),
                _FilterChip(label: 'Beginner', selected: _filter == 'beginner', onTap: () => setState(() => _filter = 'beginner')),
                _FilterChip(label: 'Interm.', selected: _filter == 'intermediate', onTap: () => setState(() => _filter = 'intermediate')),
                _FilterChip(label: 'Adv.', selected: _filter == 'advanced', onTap: () => setState(() => _filter = 'advanced')),
              ],
            ),
          ),
        ),
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => _CenteredMessage(
          icon: Icons.error_outline,
          title: 'Could not load',
          body: '$e',
        ),
        data: (entries) {
          if (entries.isEmpty) {
            return _CenteredMessage(
              icon: Icons.emoji_events_outlined,
              title: 'No one here yet',
              body: data.profile?.onLeaderboard == true
                  ? 'Be the first — keep your streak going!'
                  : 'Add a display name in your profile to appear here.',
            );
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(leaderboardProvider(_filter)),
            child: ListView.builder(
              itemCount: entries.length,
              itemBuilder: (context, i) => _Row(entry: entries[i]),
            ),
          );
        },
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry});
  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isTop3 = entry.rank <= 3;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 3),
      decoration: BoxDecoration(
        color: entry.isMe
            ? scheme.primary.withValues(alpha: 0.12)
            : scheme.surfaceContainerHigh.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
        border: entry.isMe ? Border.all(color: scheme.primary) : null,
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor:
              isTop3 ? scheme.primary : scheme.surfaceContainerHighest,
          child: Text('${entry.rank}',
              style: theme.textTheme.titleSmall?.copyWith(
                  color: isTop3 ? scheme.onPrimary : scheme.onSurfaceVariant)),
        ),
        title: Text(entry.displayName + (entry.isMe ? '  ·  you' : ''),
            style: theme.textTheme.titleMedium),
        subtitle: Text(entry.fitnessLevel.toUpperCase(),
            style: theme.textTheme.labelSmall?.copyWith(letterSpacing: 1.2)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.local_fire_department, color: scheme.primary, size: 18),
            const SizedBox(width: 4),
            Text('${entry.currentStreak}',
                style: theme.textTheme.headlineSmall),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, required this.selected, required this.onTap});
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(label: Text(label), selected: selected, onSelected: (_) => onTap()),
    );
  }
}

class _CenteredMessage extends StatelessWidget {
  const _CenteredMessage({required this.icon, required this.title, required this.body});
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Leaderboard')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 48, color: theme.colorScheme.outline),
              const SizedBox(height: 16),
              Text(title, style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
              const SizedBox(height: 8),
              Text(body, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}
