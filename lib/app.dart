import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme.dart';
import 'features/home/home_shell.dart';
import 'features/onboarding/onboarding_flow.dart';
import 'state/providers.dart';

/// Root widget. Gates between onboarding and the main app on profile state.
class ThirtyMinuteStrengthApp extends StatelessWidget {
  const ThirtyMinuteStrengthApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Barebones Fitness',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.dark,
      home: const _Root(),
    );
  }
}

class _Root extends ConsumerWidget {
  const _Root();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final onboarded = ref.watch(appControllerProvider.select((d) => d.onboarded));
    return onboarded ? const HomeShell() : const OnboardingFlow();
  }
}
