import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/session_plan.dart';
import '../../state/app_controller.dart';
import '../../state/providers.dart';

/// After the guided session: did you finish the full ladder within the time?
/// That single answer drives the base adjustment.
class SessionReviewScreen extends ConsumerStatefulWidget {
  const SessionReviewScreen(
      {super.key, required this.plan, required this.elapsedSeconds});
  final LadderPlan plan;
  final int elapsedSeconds;

  @override
  ConsumerState<SessionReviewScreen> createState() =>
      _SessionReviewScreenState();
}

class _SessionReviewScreenState extends ConsumerState<SessionReviewScreen> {
  bool? _finished;
  late int _rungReached = widget.plan.rungs.isEmpty
      ? 1
      : widget.plan.rungs.length ~/ 2 + 1; // sensible mid default
  bool _submitting = false;

  Future<void> _submit() async {
    final finished = _finished;
    if (finished == null) return;
    setState(() => _submitting = true);
    final summary = await ref.read(appControllerProvider.notifier).recordWorkout(
          finishedInTime: finished,
          rungReached: finished ? null : _rungReached,
          durationSeconds: widget.elapsedSeconds,
        );
    if (!mounted) return;
    await _showSummary(summary);
    if (!mounted) return;
    Navigator.of(context).popUntil((r) => r.isFirst);
  }

  Future<void> _showSummary(SessionSummary summary) {
    return showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        title: Row(children: [
          const Icon(Icons.local_fire_department, color: Colors.orange),
          const SizedBox(width: 8),
          Text('${summary.streak}-day streak'),
        ]),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Session logged.'),
            for (final c in summary.changes)
              Padding(
                  padding: const EdgeInsets.only(top: 8), child: Text(c)),
          ],
        ),
        actions: [
          FilledButton(
              onPressed: () => Navigator.pop(context), child: const Text('Done')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final minutes = (widget.elapsedSeconds / 60).round();
    return Scaffold(
      appBar: AppBar(
          title: const Text('Log your session'),
          automaticallyImplyLeading: false),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Ladder from ${widget.plan.topRung} · $minutes min',
              style: theme.textTheme.titleMedium),
          const SizedBox(height: 16),
          Text('Did you complete the full ladder?',
              style: theme.textTheme.headlineSmall),
          const SizedBox(height: 8),
          Text(
            'Complete every ladder day for a week straight and the base grows. '
            'Two misses in a row shrink it. Honesty is the progression engine.',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          _ChoiceCard(
            icon: Icons.check_rounded,
            title: 'Completed it',
            caption: 'Every rung, top to bottom',
            selected: _finished == true,
            onTap: () => setState(() => _finished = true),
          ),
          const SizedBox(height: 10),
          _ChoiceCard(
            icon: Icons.trending_down_rounded,
            title: 'Not this time',
            caption: 'Got partway down the ladder',
            selected: _finished == false,
            onTap: () => setState(() => _finished = false),
          ),
          if (_finished == false) ...[
            const SizedBox(height: 20),
            Text('How far down did you get?', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (var i = 0; i < widget.plan.rungs.length; i++)
                  ChoiceChip(
                    label: Text(
                        'Rung ${i + 1} (${widget.plan.rungs[i].chinups})'),
                    selected: _rungReached == i + 1,
                    onSelected: (_) => setState(() => _rungReached = i + 1),
                  ),
              ],
            ),
          ],
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            onPressed: (_finished == null || _submitting) ? null : _submit,
            child: Text(_submitting ? 'Saving…' : 'Save session'),
          ),
        ),
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.caption,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String caption;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: selected
            ? scheme.primaryContainer.withValues(alpha: 0.55)
            : scheme.surfaceContainerHigh.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: selected ? scheme.primary : Colors.transparent,
          width: 2,
        ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: selected
                      ? scheme.primary
                      : scheme.surfaceContainerHighest,
                  child: Icon(icon,
                      color:
                          selected ? scheme.onPrimary : scheme.onSurfaceVariant),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: selected
                                  ? scheme.onPrimaryContainer
                                  : null)),
                      const SizedBox(height: 2),
                      Text(caption,
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: scheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle, color: scheme.primary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
