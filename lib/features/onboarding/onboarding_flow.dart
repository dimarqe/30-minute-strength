import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/profile.dart';
import '../../state/providers.dart';

class OnboardingFlow extends ConsumerStatefulWidget {
  const OnboardingFlow({super.key});

  @override
  ConsumerState<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends ConsumerState<OnboardingFlow> {
  final _controller = PageController();
  int _base = 5;
  bool _assisted = false;
  final Set<int> _restDays = {6, 7}; // default: weekend
  final _nameController = TextEditingController();
  int _page = 0;
  bool _submitting = false;

  bool get _scheduleValid => Schedule.isValid(_restDays);

  @override
  void dispose() {
    _controller.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    setState(() => _page = page);
    _controller.animateToPage(page,
        duration: const Duration(milliseconds: 250), curve: Curves.easeInOut);
  }

  Future<void> _finish() async {
    setState(() => _submitting = true);
    await ref.read(appControllerProvider.notifier).completeOnboarding(
          // A hang spot is a stated prerequisite, not a choice.
          equipment: {'pullup_bar'},
          base: _base,
          assisted: _assisted,
          restDays: _restDays,
          displayName: _nameController.text,
        );
    // The root widget swaps to HomeShell once onboarded.
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _ProgressDots(count: 5, index: _page),
            Expanded(
              child: PageView(
                controller: _controller,
                physics: const NeverScrollableScrollPhysics(),
                onPageChanged: (i) => setState(() => _page = i),
                children: [
                  _WelcomePage(onStart: () => _goTo(1)),
                  _BarInfoPage(
                    onNext: () => _goTo(2),
                    onBack: () => _goTo(0),
                  ),
                  _MaxTestPage(
                    base: _base,
                    assisted: _assisted,
                    onChanged: (base, assisted) => setState(() {
                      _base = base;
                      _assisted = assisted;
                    }),
                    onNext: () => _goTo(3),
                    onBack: () => _goTo(1),
                  ),
                  _RestDaysPage(
                    restDays: _restDays,
                    valid: _scheduleValid,
                    onToggle: (d) => setState(() => _restDays.contains(d)
                        ? _restDays.remove(d)
                        : _restDays.add(d)),
                    onNext: _scheduleValid ? () => _goTo(4) : null,
                    onBack: () => _goTo(2),
                  ),
                  _NamePage(
                    controller: _nameController,
                    submitting: _submitting,
                    onFinish: _finish,
                    onBack: () => _goTo(3),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressDots extends StatelessWidget {
  const _ProgressDots({required this.count, required this.index});
  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 4),
              width: i == index ? 24 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i <= index ? scheme.primary : scheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage({required this.onStart});
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Spacer(),
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: scheme.primary,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Icon(Icons.bolt, size: 44, color: scheme.onPrimary),
          ),
          const SizedBox(height: 28),
          Text('Barebones Fitness',
              style: theme.textTheme.displayMedium?.copyWith(height: 0.95)),
          const SizedBox(height: 14),
          Text(
            'One descending ladder. Five exercises — chin-ups, push-ups, squats, '
            'crunches, burpees — all scaled to YOUR chin-up max. Train most days, '
            'rest on the days you choose, and the ladder grows as you do. The '
            'voice coach narrates every rep so you never look at the screen.',
            style: theme.textTheme.bodyLarge
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
          const Spacer(),
          FilledButton(onPressed: onStart, child: const Text("Let's go")),
        ],
      ),
    );
  }
}

class _BarInfoPage extends StatelessWidget {
  const _BarInfoPage({required this.onNext, required this.onBack});

  final VoidCallback onNext;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
            children: [
              Text("You'll need a chin-up bar",
                  style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                'Chin-ups calibrate your entire ladder, so you need somewhere '
                'to hang. Everything else is bodyweight on the floor.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(Icons.fitness_center,
                            color: theme.colorScheme.primary),
                        const SizedBox(width: 10),
                        Text('Any of these work',
                            style: theme.textTheme.titleMedium),
                      ]),
                      const SizedBox(height: 12),
                      const _BulletLine('A doorway pull-up bar (cheap, no tools)'),
                      const _BulletLine('Playground monkey bars'),
                      const _BulletLine('Gymnastic rings'),
                      const _BulletLine(
                          'Any sturdy overhead beam, branch, or scaffold you '
                          'can grip'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(children: [
                        Icon(Icons.tips_and_updates_outlined,
                            color: theme.colorScheme.tertiary),
                        const SizedBox(width: 10),
                        Text("Can't do a chin-up yet?",
                            style: theme.textTheme.titleMedium),
                      ]),
                      const SizedBox(height: 12),
                      Text(
                        'No problem. Loop a resistance band over the bar for '
                        'your knee or foot, or jump up and lower yourself '
                        'slowly. You can set that up on the next page.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        _NavBar(onBack: onBack, onNext: onNext, nextLabel: 'I have a spot'),
      ],
    );
  }
}

class _BulletLine extends StatelessWidget {
  const _BulletLine(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('•  '),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _MaxTestPage extends StatelessWidget {
  const _MaxTestPage({
    required this.base,
    required this.assisted,
    required this.onChanged,
    required this.onNext,
    required this.onBack,
  });

  final int base;
  final bool assisted;
  final void Function(int base, bool assisted) onChanged;
  final VoidCallback onNext;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
            children: [
              Text('Your chin-up max', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                'Do one all-out set of chin-ups (underhand grip, full range, no '
                'kipping) and enter the number. This single number scales your '
                'whole program: 1× chin-ups, 2× push-ups, 3× squats, 2× '
                'crunches, 1× burpees per rung.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 24),
              Center(
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton.filledTonal(
                      iconSize: 32,
                      onPressed: base > 1
                          ? () => onChanged(base - 1, assisted)
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        children: [
                          Text('$base', style: theme.textTheme.displayLarge),
                          Text(assisted ? 'assisted chin-ups' : 'chin-ups',
                              style: theme.textTheme.bodySmall),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      iconSize: 32,
                      onPressed:
                          base < 30 ? () => onChanged(base + 1, assisted) : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Card(
                child: SwitchListTile(
                  title: const Text("I can't do a full chin-up yet"),
                  subtitle: const Text(
                      'No problem — train assisted chin-ups (band over the bar, '
                      'or jump up and lower slowly) and test your max with the '
                      'assist. The ladder scales exactly the same.'),
                  value: assisted,
                  onChanged: (v) => onChanged(base, v),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Not sure? Guess low. The app raises the ladder automatically '
                'as you finish sessions in time.',
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
        _NavBar(onBack: onBack, onNext: onNext, nextLabel: 'Next'),
      ],
    );
  }
}

class _RestDaysPage extends StatelessWidget {
  const _RestDaysPage({
    required this.restDays,
    required this.valid,
    required this.onToggle,
    required this.onNext,
    required this.onBack,
  });

  final Set<int> restDays;
  final bool valid;
  final ValueChanged<int> onToggle;
  final VoidCallback? onNext;
  final VoidCallback onBack;

  static const _dayNames = {
    DateTime.monday: 'Monday',
    DateTime.tuesday: 'Tuesday',
    DateTime.wednesday: 'Wednesday',
    DateTime.thursday: 'Thursday',
    DateTime.friday: 'Friday',
    DateTime.saturday: 'Saturday',
    DateTime.sunday: 'Sunday',
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
            children: [
              Text('Pick your rest days', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                'Choose up to ${Schedule.maxRestDays} rest days a week — every '
                'other day is a ladder day. Rest days still count toward your '
                'streak when you log them.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              for (final entry in _dayNames.entries)
                Card(
                  child: SwitchListTile(
                    title: Text(entry.value),
                    subtitle: Text(
                        restDays.contains(entry.key) ? 'Rest' : 'Ladder day'),
                    value: restDays.contains(entry.key),
                    onChanged: (_) => onToggle(entry.key),
                  ),
                ),
              if (!valid)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'Too many rest days — keep it to '
                    '${Schedule.maxRestDays} so the routine works.',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              const SizedBox(height: 80),
            ],
          ),
        ),
        _NavBar(onBack: onBack, onNext: onNext, nextLabel: 'Next'),
      ],
    );
  }
}

class _NamePage extends StatelessWidget {
  const _NamePage({
    required this.controller,
    required this.submitting,
    required this.onFinish,
    required this.onBack,
  });
  final TextEditingController controller;
  final bool submitting;
  final VoidCallback onFinish;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
            children: [
              Text('Leaderboard name', style: theme.textTheme.headlineSmall),
              const SizedBox(height: 8),
              Text(
                'Optional. Add a display name to appear on the streak '
                'leaderboard. You can add or change it later in your profile.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Display name (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        _NavBar(
          onBack: onBack,
          onNext: submitting ? null : onFinish,
          nextLabel: submitting ? 'Setting up…' : 'Start training',
        ),
      ],
    );
  }
}

class _NavBar extends StatelessWidget {
  const _NavBar({required this.onBack, required this.onNext, required this.nextLabel});
  final VoidCallback onBack;
  final VoidCallback? onNext;
  final String nextLabel;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          TextButton(onPressed: onBack, child: const Text('Back')),
          const SizedBox(width: 8),
          Expanded(child: FilledButton(onPressed: onNext, child: Text(nextLabel))),
        ],
      ),
    );
  }
}
