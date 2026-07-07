import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../data/models/session_plan.dart';
import '../../services/audio_coach.dart';
import '../../state/providers.dart';
import 'session_player_controller.dart';
import 'session_review_screen.dart';
import 'session_timeline.dart';

class SessionPlayerScreen extends ConsumerStatefulWidget {
  const SessionPlayerScreen({super.key, required this.plan});
  final LadderPlan plan;

  @override
  ConsumerState<SessionPlayerScreen> createState() => _SessionPlayerScreenState();
}

class _SessionPlayerScreenState extends ConsumerState<SessionPlayerScreen> {
  final _coach = AudioCoach();
  SessionPlayerController? _controller;
  DateTime? _startedAt;
  bool _navigated = false;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    _init();
  }

  Future<void> _init() async {
    await _coach.init();
    final catalog = ref.read(catalogProvider);
    final warmupOn = ref.read(warmupEnabledProvider);
    final phases = buildTimeline(
      widget.plan,
      catalog.rests,
      warmup: warmupOn ? catalog.warmup : const [],
    );
    final controller = SessionPlayerController(
      phases: phases,
      coach: _coach,
      secondsPerRep: 2,
      onFinished: _onFinished,
    );
    if (!mounted) return;
    setState(() {
      _controller = controller;
      _startedAt = DateTime.now();
    });
    controller.start();
  }

  void _onFinished() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _goToReview());
  }

  void _goToReview() {
    if (_navigated || !mounted) return;
    _navigated = true;
    final elapsed = _startedAt == null
        ? widget.plan.estimatedSeconds
        : DateTime.now().difference(_startedAt!).inSeconds;
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => SessionReviewScreen(plan: widget.plan, elapsedSeconds: elapsed),
    ));
  }

  @override
  void dispose() {
    WakelockPlus.disable();
    _controller?.dispose();
    _coach.dispose();
    super.dispose();
  }

  Future<bool> _confirmQuit() async {
    final quit = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('End workout?'),
        content: const Text('You can still log what you completed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep going')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Finish & log')),
        ],
      ),
    );
    return quit ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await _confirmQuit()) _goToReview();
      },
      child: Scaffold(
        body: SafeArea(
          child: controller == null
              ? const Center(child: CircularProgressIndicator())
              : AnimatedBuilder(
                  animation: controller,
                  builder: (context, _) => _PlayerBody(
                    controller: controller,
                    onQuit: () async {
                      if (await _confirmQuit()) _goToReview();
                    },
                  ),
                ),
        ),
      ),
    );
  }
}

class _PlayerBody extends StatelessWidget {
  const _PlayerBody({required this.controller, required this.onQuit});
  final SessionPlayerController controller;
  final Future<void> Function() onQuit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final phase = controller.phase;
    final isRest = phase.kind == PhaseKind.rest;
    final color = isRest ? theme.colorScheme.tertiary : theme.colorScheme.primary;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(icon: const Icon(Icons.close), onPressed: onQuit),
          ),
          LinearProgressIndicator(value: controller.overallProgress),
          const Spacer(),
          Text(isRest ? 'REST' : 'WORK',
              style: theme.textTheme.labelLarge?.copyWith(color: color, letterSpacing: 2)),
          const SizedBox(height: 12),
          Text(phase.title,
              textAlign: TextAlign.center, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 4),
          Text(phase.detail,
              style: theme.textTheme.titleMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 32),
          SizedBox(
            width: 220,
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: 1 - controller.phaseProgress,
                    strokeWidth: 12,
                    backgroundColor: theme.colorScheme.surfaceContainerHighest,
                    valueColor: AlwaysStoppedAnimation(color),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${controller.secondsRemaining}',
                        style: theme.textTheme.displayLarge),
                    Text('seconds', style: theme.textTheme.bodySmall),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton.filledTonal(
                iconSize: 32,
                onPressed: controller.togglePause,
                icon: Icon(controller.paused ? Icons.play_arrow : Icons.pause),
              ),
              IconButton.filledTonal(
                iconSize: 32,
                onPressed: controller.skip,
                icon: const Icon(Icons.skip_next),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(controller.paused ? 'Paused' : 'Tap pause to take a longer break',
              style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}
