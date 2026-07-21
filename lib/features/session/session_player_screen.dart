import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/theme.dart';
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
    final accent = isRest ? AppColors.mint : AppColors.lime;

    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(icon: const Icon(Icons.close), onPressed: onQuit),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: controller.overallProgress,
                    minHeight: 6,
                    valueColor: const AlwaysStoppedAnimation(AppColors.lime),
                  ),
                ),
              ),
              const SizedBox(width: 16),
            ],
          ),
          const Spacer(),
          // Phase chip
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: accent, width: 1.2),
            ),
            child: Text(isRest ? 'REST' : 'WORK',
                style: theme.textTheme.labelMedium
                    ?.copyWith(color: accent, letterSpacing: 4)),
          ),
          const SizedBox(height: 18),
          Text(phase.title.toUpperCase(),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineLarge),
          const SizedBox(height: 6),
          Text(phase.detail,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
          const SizedBox(height: 36),
          SizedBox(
            width: 250,
            height: 250,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox.expand(
                  child: CircularProgressIndicator(
                    value: 1 - controller.phaseProgress,
                    strokeWidth: 10,
                    strokeCap: StrokeCap.round,
                    backgroundColor: AppColors.surfaceHighest,
                    valueColor: AlwaysStoppedAnimation(accent),
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('${controller.secondsRemaining}',
                        style: theme.textTheme.displayLarge
                            ?.copyWith(fontSize: 120, color: accent)),
                    Text('SECONDS',
                        style: theme.textTheme.labelSmall
                            ?.copyWith(letterSpacing: 3)),
                  ],
                ),
              ],
            ),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _RoundControl(
                icon: controller.paused ? Icons.play_arrow : Icons.pause,
                large: true,
                onTap: controller.togglePause,
              ),
              const SizedBox(width: 20),
              _RoundControl(icon: Icons.skip_next, onTap: controller.skip),
            ],
          ),
          const SizedBox(height: 12),
          Text(
              controller.paused
                  ? 'PAUSED'
                  : 'Tap pause to take a longer break',
              style: theme.textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _RoundControl extends StatelessWidget {
  const _RoundControl(
      {required this.icon, required this.onTap, this.large = false});
  final IconData icon;
  final VoidCallback onTap;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final size = large ? 76.0 : 60.0;
    return Material(
      color: large ? AppColors.lime : AppColors.surfaceHighest,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon,
              size: large ? 38 : 28,
              color: large ? AppColors.onLime : AppColors.textPrimary),
        ),
      ),
    );
  }
}
