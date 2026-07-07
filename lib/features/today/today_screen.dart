import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/profile.dart';
import '../../data/models/session_plan.dart';
import '../../data/models/workout_session.dart';
import '../../state/app_data.dart';
import '../../state/providers.dart';
import '../session/session_player_screen.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(appControllerProvider);
    final profile = data.profile;
    final ladder = data.ladder;
    if (profile == null || ladder == null) return const SizedBox.shrink();

    final builder = ref.watch(ladderBuilderProvider);
    final plan = builder.build(state: ladder, ownedEquipment: profile.equipment);

    return Scaffold(
      appBar: AppBar(title: const Text('Barebones Fitness')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          _HeroCard(data: data, plan: plan, profile: profile),
          if (data.hasTrainedToday) const _DoneBanner(),
          if (data.todayIsRestDay && !data.hasTrainedToday)
            _ScheduledRestCard(onLogRest: () => _rest(context, ref)),
          const SizedBox(height: 4),
          _LadderCard(plan: plan),
          for (final note in plan.notes)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text(note,
                          style: Theme.of(context).textTheme.bodySmall)),
                ],
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _start(context, ref, plan),
            icon: const Icon(Icons.play_arrow),
            label: Text(data.hasTrainedToday
                ? 'Train again'
                : (data.todayIsRestDay ? 'Train anyway' : 'Start the ladder')),
          ),
          if (!data.todayIsRestDay) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => _rest(context, ref),
              icon: const Icon(Icons.bedtime_outlined),
              label: const Text('Log a rest day instead'),
            ),
          ],
        ],
      ),
    );
  }

  /// Before the very first session, explain how the voice coach's cues work.
  Future<void> _start(BuildContext context, WidgetRef ref, LadderPlan plan) async {
    final store = ref.read(localStoreProvider);
    if (!store.coachIntroSeen()) {
      final proceed = await showDialog<bool>(
        context: context,
        builder: (_) => const _CoachIntroDialog(),
      );
      if (proceed != true) return;
      await store.setCoachIntroSeen();
    }
    if (!context.mounted) return;
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => SessionPlayerScreen(plan: plan)));
  }

  Future<void> _rest(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Log a rest day?'),
        content: const Text(
            'Rest keeps your streak alive — you get stronger while recovering.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Log rest')),
        ],
      ),
    );
    if (ok == true) {
      final streak =
          await ref.read(appControllerProvider.notifier).logDay(DayType.rest);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Rest logged · $streak-day streak')),
        );
      }
    }
  }
}

/// One-time explainer of the voice coach's cues, shown before the first
/// session so the audio makes sense with the phone face-down.
class _CoachIntroDialog extends StatelessWidget {
  const _CoachIntroDialog();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AlertDialog(
      title: const Text('How the voice coach works'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'You can put the phone down — the voice runs the whole session.',
              style: theme.textTheme.bodyMedium,
            ),
            const SizedBox(height: 16),
            const _CueRow(
              cue: '“Ten seconds… 5, 4, 3, 2, 1”',
              meaning: 'Countdown before each exercise. Get into position.',
            ),
            const _CueRow(
              cue: '“Go!”',
              meaning: 'The set is starting — you have a beat to get set.',
            ),
            const _CueRow(
              cue: '“Up”',
              meaning:
                  'Begin your FIRST rep: pull up, push up, stand up — the '
                  'effort half of the movement.',
            ),
            const _CueRow(
              cue: '“Down”',
              meaning:
                  'Lower yourself slowly and under control. The way down '
                  'builds as much strength as the way up.',
            ),
            const _CueRow(
              cue: '“Two… down… three… down”',
              meaning:
                  'Each number starts the next rep. Match the rhythm — '
                  "don't race ahead of the voice.",
            ),
            const _CueRow(
              cue: '“Rung complete”',
              meaning:
                  'Long rest, then the ladder steps down: every exercise '
                  'gets a little shorter.',
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Not yet')),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text("Got it — let's go"),
        ),
      ],
    );
  }
}

class _CueRow extends StatelessWidget {
  const _CueRow({required this.cue, required this.meaning});
  final String cue;
  final String meaning;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(cue,
              style: theme.textTheme.titleSmall
                  ?.copyWith(color: theme.colorScheme.primary)),
          const SizedBox(height: 2),
          Text(meaning, style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// Big gradient header: streak, base, estimate, and the week strip.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.data, required this.plan, required this.profile});
  final AppData data;
  final LadderPlan plan;
  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            scheme.primary.withValues(alpha: 0.85),
            scheme.tertiary.withValues(alpha: 0.55),
          ],
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('BASE',
                  style: theme.textTheme.labelSmall?.copyWith(
                      color: Colors.white70, letterSpacing: 2)),
              const Spacer(),
              const Icon(Icons.local_fire_department,
                  color: Colors.white, size: 20),
              const SizedBox(width: 4),
              Text('${data.currentStreak} day streak',
                  style: theme.textTheme.labelLarge
                      ?.copyWith(color: Colors.white)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${plan.base}',
                  style: theme.textTheme.displayLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      height: 1)),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                    '${plan.assisted ? "assisted " : ""}chin-ups\n'
                    'ladder opens at ${plan.topRung}',
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: Colors.white70)),
              ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('~${plan.estimatedMinutes} min',
                    style: theme.textTheme.titleMedium
                        ?.copyWith(color: Colors.white)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _WeekStrip(data: data, profile: profile),
        ],
      ),
    );
  }
}

/// Mon..Sun dots: trained ✓, rest 🌙, today ringed, upcoming dim.
class _WeekStrip extends StatelessWidget {
  const _WeekStrip({required this.data, required this.profile});
  final AppData data;
  final Profile profile;

  static const _letters = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final monday = DateTime(now.year, now.month, now.day)
        .subtract(Duration(days: now.weekday - 1));

    final trained = <int>{};
    final rested = <int>{};
    for (final s in data.sessions) {
      final d = DateTime(s.date.year, s.date.month, s.date.day);
      final diff = d.difference(monday).inDays;
      if (diff < 0 || diff > 6) continue;
      if (s.dayType == DayType.ladder) trained.add(diff + 1);
      if (s.dayType == DayType.rest) rested.add(diff + 1);
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (var day = 1; day <= 7; day++)
          _DayDot(
            letter: _letters[day - 1],
            isToday: day == now.weekday,
            trained: trained.contains(day),
            rested: rested.contains(day) ||
                (profile.restDays.contains(day) && !trained.contains(day)),
          ),
      ],
    );
  }
}

class _DayDot extends StatelessWidget {
  const _DayDot({
    required this.letter,
    required this.isToday,
    required this.trained,
    required this.rested,
  });

  final String letter;
  final bool isToday;
  final bool trained;
  final bool rested;

  @override
  Widget build(BuildContext context) {
    final Widget inner;
    if (trained) {
      inner = const CircleAvatar(
        radius: 15,
        backgroundColor: Colors.white,
        child: Icon(Icons.check, size: 16, color: Color(0xFFB34700)),
      );
    } else if (rested) {
      inner = CircleAvatar(
        radius: 15,
        backgroundColor: Colors.white.withValues(alpha: 0.25),
        child: const Icon(Icons.bedtime, size: 14, color: Colors.white),
      );
    } else {
      inner = CircleAvatar(
        radius: 15,
        backgroundColor: Colors.white.withValues(alpha: 0.15),
        child: Text(letter,
            style: const TextStyle(
                color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
      );
    }

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: isToday
          ? BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            )
          : null,
      child: inner,
    );
  }
}

/// The ladder itself — the centerpiece.
class _LadderCard extends StatelessWidget {
  const _LadderCard({required this.plan});
  final LadderPlan plan;

  static const _icons = {
    'chinup': Icons.accessibility_new,
    'pushup': Icons.keyboard_double_arrow_down,
    'squat': Icons.airline_seat_recline_normal,
    'crunch': Icons.unfold_less,
    'burpee': Icons.bolt,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 16, 12, 12),
        child: Column(
          children: [
            Row(
              children: [
                const SizedBox(width: 40),
                for (final e in plan.exercises)
                  Expanded(
                    child: Column(
                      children: [
                        Icon(_icons[e.id] ?? Icons.fitness_center,
                            size: 18, color: scheme.primary),
                        const SizedBox(height: 4),
                        Text(
                          _shortName(e.displayName(plan.assisted)),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.labelSmall?.copyWith(
                              color: scheme.primary,
                              fontWeight: FontWeight.w800),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < plan.rungs.length; i++)
              Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                  color: i == 0
                      ? scheme.primaryContainer.withValues(alpha: 0.35)
                      : (i.isOdd
                          ? scheme.surfaceContainerHigh.withValues(alpha: 0.5)
                          : Colors.transparent),
                  borderRadius: BorderRadius.circular(12),
                  border: i == 0
                      ? Border.all(
                          color: scheme.primary.withValues(alpha: 0.5))
                      : null,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 40,
                      child: Center(
                        child: CircleAvatar(
                          radius: 12,
                          backgroundColor: i == 0
                              ? scheme.primary
                              : scheme.surfaceContainerHighest,
                          child: Text(
                            '${i + 1}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: i == 0
                                  ? scheme.onPrimary
                                  : scheme.onSurfaceVariant,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                    ),
                    for (final e in plan.exercises)
                      Expanded(
                        child: Text(
                          '${plan.rungs[i].repsFor(e)}',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight:
                                i == 0 ? FontWeight.w800 : FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final e in plan.exercises)
                  Chip(
                    avatar: Icon(_icons[e.id] ?? Icons.fitness_center,
                        size: 14, color: scheme.onSurfaceVariant),
                    label: Text(
                      '${plan.totalRepsFor(e)} total',
                      style: theme.textTheme.labelSmall,
                    ),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _shortName(String name) {
    final clean = name.replaceAll('Assisted ', '');
    return clean.split(RegExp(r'[-\s]')).first;
  }
}

class _ScheduledRestCard extends StatelessWidget {
  const _ScheduledRestCard({required this.onLogRest});
  final VoidCallback onLogRest;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.tertiaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.bedtime, color: scheme.onTertiaryContainer),
            const SizedBox(width: 8),
            Text('Scheduled rest day',
                style: TextStyle(
                    color: scheme.onTertiaryContainer,
                    fontWeight: FontWeight.bold)),
          ]),
          const SizedBox(height: 8),
          Text(
              'Recovery is where the strength shows up. Log it to keep your '
              'streak — or train anyway if you feel good.',
              style: TextStyle(color: scheme.onTertiaryContainer)),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: onLogRest,
            icon: const Icon(Icons.check),
            label: const Text('Log rest day'),
          ),
        ],
      ),
    );
  }
}

class _DoneBanner extends StatelessWidget {
  const _DoneBanner();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(children: [
        Icon(Icons.check_circle, color: scheme.onPrimaryContainer),
        const SizedBox(width: 8),
        Expanded(
          child: Text('You already trained today — nice. Extra work is optional.',
              style: TextStyle(color: scheme.onPrimaryContainer)),
        ),
      ]),
    );
  }
}
