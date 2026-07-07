import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/fitness.dart';
import '../../data/models/profile.dart';
import '../../services/notification_service.dart';
import '../../state/providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  @override
  Widget build(BuildContext context) {
    final data = ref.watch(appControllerProvider);
    final profile = data.profile;
    final ladder = data.ladder;
    if (profile == null || ladder == null) return const SizedBox.shrink();
    final remote = ref.watch(remoteSyncProvider);
    final warmup = ref.watch(warmupEnabledProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: ListTile(
              leading: Icon(remote.isAvailable ? Icons.cloud_done : Icons.cloud_off),
              title: Text(remote.isAvailable ? 'Cloud sync on' : 'Local only'),
              subtitle: Text(remote.isAvailable
                  ? (remote.isAnonymous
                      ? 'Guest account — save it to keep your streak if you change phones.'
                      : 'Signed in as ${remote.userEmail ?? 'a member'}')
                  : 'Connect Supabase (README) for backup + leaderboard.'),
            ),
          ),
          const SizedBox(height: 8),
          _SectionLabel('Your ladder'),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.stairs_outlined),
                  title: const Text('Chin-up base'),
                  subtitle: Text(
                      '${ladder.base}${ladder.assisted ? ' (assisted)' : ''} · '
                      '${profile.fitnessLevel.label} tier'),
                  trailing: const Icon(Icons.refresh),
                  onTap: _retestMax,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.tune),
                  title: const Text('Adjust ladder'),
                  subtitle: const Text(
                      'Trust your judgement — nudge the base up or down'),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton.filledTonal(
                        onPressed: ladder.base > 1 ? () => _adjust(-1) : null,
                        icon: const Icon(Icons.remove),
                      ),
                      const SizedBox(width: 4),
                      IconButton.filledTonal(
                        onPressed: ladder.base < 30 ? () => _adjust(1) : null,
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.badge_outlined),
                  title: const Text('Display name'),
                  subtitle: Text(
                      profile.displayName ?? 'Not set (hidden from leaderboard)'),
                  trailing: const Icon(Icons.edit),
                  onTap: _editName,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.calendar_month_outlined),
                  title: const Text('Rest days'),
                  subtitle: Text(_restDaysLabel(profile.restDays)),
                  trailing: const Icon(Icons.edit),
                  onTap: _editRestDays,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _SectionLabel('Session'),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  secondary: const Icon(Icons.self_improvement),
                  title: const Text('Warm-up'),
                  subtitle:
                      const Text('Add a short dynamic warm-up before the ladder'),
                  value: warmup,
                  onChanged: (v) =>
                      ref.read(warmupEnabledProvider.notifier).set(v),
                ),
                const Divider(height: 1),
                _ReminderTile(),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (remote.isAvailable && remote.isAnonymous) ...[
            _SectionLabel('Account'),
            Card(
              child: ListTile(
                leading: const Icon(Icons.save_alt),
                title: const Text('Save your account'),
                subtitle: const Text(
                    'Add an email + password to back up and sign in elsewhere'),
                onTap: _upgradeAccount,
              ),
            ),
            const SizedBox(height: 8),
          ],
          _SectionLabel('Danger zone'),
          Card(
            child: ListTile(
              leading: Icon(Icons.restart_alt, color: theme.colorScheme.error),
              title: Text('Reset app',
                  style: TextStyle(color: theme.colorScheme.error)),
              subtitle: const Text('Clear local data and start onboarding again'),
              onTap: _resetApp,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _adjust(int delta) async {
    final newBase =
        await ref.read(appControllerProvider.notifier).adjustBase(delta);
    if (mounted) {
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(SnackBar(
            duration: const Duration(seconds: 1),
            content: Text('Base ${delta > 0 ? "raised" : "lowered"} to '
                '$newBase — ladder regenerates from it.')));
    }
  }

  Future<void> _retestMax() async {
    final ladder = ref.read(appControllerProvider).ladder!;
    var base = ladder.base;
    var assisted = ladder.assisted;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Retest your max'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                  'Rest a day first, then do one all-out set of chin-ups '
                  '(full range, no kipping) and enter the number.'),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    onPressed: base > 1
                        ? () => setDialogState(() => base--)
                        : null,
                    icon: const Icon(Icons.remove),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Text('$base',
                        style: Theme.of(context).textTheme.displaySmall),
                  ),
                  IconButton.filledTonal(
                    onPressed: base < 30
                        ? () => setDialogState(() => base++)
                        : null,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
              SwitchListTile(
                title: const Text('Assisted'),
                dense: true,
                value: assisted,
                onChanged: (v) => setDialogState(() => assisted = v),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Save')),
          ],
        ),
      ),
    );
    if (ok == true) {
      await ref
          .read(appControllerProvider.notifier)
          .retestMax(newBase: base, assisted: assisted);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content:
                Text('Base set to $base — your ladder regenerates from it.')));
      }
    }
  }

  static const _dayShort = {
    DateTime.monday: 'Mon',
    DateTime.tuesday: 'Tue',
    DateTime.wednesday: 'Wed',
    DateTime.thursday: 'Thu',
    DateTime.friday: 'Fri',
    DateTime.saturday: 'Sat',
    DateTime.sunday: 'Sun',
  };

  String _restDaysLabel(Set<int> days) {
    if (days.isEmpty) return 'None — training every day';
    final sorted = days.toList()..sort();
    return sorted.map((d) => _dayShort[d]).join(', ');
  }

  Future<void> _editRestDays() async {
    final current = {...ref.read(appControllerProvider).profile!.restDays};
    final result = await showDialog<Set<int>>(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (context, setDialogState) {
          final valid = Schedule.isValid(current);
          return AlertDialog(
            title: const Text('Rest days'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Pick up to ${Schedule.maxRestDays} rest days a week.'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final entry in _dayShort.entries)
                      FilterChip(
                        label: Text(entry.value),
                        selected: current.contains(entry.key),
                        onSelected: (_) => setDialogState(() =>
                            current.contains(entry.key)
                                ? current.remove(entry.key)
                                : current.add(entry.key)),
                      ),
                  ],
                ),
                if (!valid)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text('Invalid schedule — adjust your rest days.',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error)),
                  ),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel')),
              FilledButton(
                onPressed:
                    valid ? () => Navigator.pop(context, current) : null,
                child: const Text('Save'),
              ),
            ],
          );
        },
      ),
    );
    if (result != null) {
      await ref
          .read(appControllerProvider.notifier)
          .updateProfile(restDays: result);
    }
  }

  Future<void> _editName() async {
    final profile = ref.read(appControllerProvider).profile!;
    final controller = TextEditingController(text: profile.displayName ?? '');
    final result = await showDialog<String?>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Display name'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(hintText: 'Shown on the leaderboard'),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null) return;
    final trimmed = result.trim();
    await ref.read(appControllerProvider.notifier).updateProfile(
          displayName: trimmed.isEmpty ? null : trimmed,
          clearDisplayName: trimmed.isEmpty,
        );
  }

  Future<void> _upgradeAccount() async {
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Save your account'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: emailController,
                decoration: const InputDecoration(labelText: 'Email')),
            TextField(
                controller: passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password')),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Save')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(remoteSyncProvider).upgradeWithEmail(
            emailController.text.trim(),
            passwordController.text,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Check your email to confirm your new account.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Could not save: $e')));
      }
    }
  }

  Future<void> _resetApp() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Reset app?'),
        content:
            const Text('This clears your local profile, base, and history.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Reset')),
        ],
      ),
    );
    if (confirm == true) {
      await NotificationService.cancelAll();
      await ref.read(appControllerProvider.notifier).resetAll();
    }
  }
}

class _ReminderTile extends ConsumerStatefulWidget {
  @override
  ConsumerState<_ReminderTile> createState() => _ReminderTileState();
}

class _ReminderTileState extends ConsumerState<_ReminderTile> {
  late bool _enabled;
  late TimeOfDay _time;

  @override
  void initState() {
    super.initState();
    final store = ref.read(localStoreProvider);
    _enabled = store.reminderEnabled();
    _time = TimeOfDay(hour: store.reminderHour(), minute: store.reminderMinute());
  }

  Future<void> _toggle(bool v) async {
    final store = ref.read(localStoreProvider);
    if (v) {
      final granted = await NotificationService.requestPermission();
      if (!granted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Notification permission denied.')),
          );
        }
        return;
      }
      await NotificationService.scheduleDaily(hour: _time.hour, minute: _time.minute);
    } else {
      await NotificationService.cancelAll();
    }
    await store.setReminderEnabled(v);
    setState(() => _enabled = v);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked == null) return;
    final store = ref.read(localStoreProvider);
    await store.setReminderTime(picked.hour, picked.minute);
    setState(() => _time = picked);
    if (_enabled) {
      await NotificationService.scheduleDaily(hour: picked.hour, minute: picked.minute);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SwitchListTile(
          secondary: const Icon(Icons.notifications_outlined),
          title: const Text('Daily reminder'),
          subtitle: Text('Remind me at ${_time.format(context)}'),
          value: _enabled,
          onChanged: _toggle,
        ),
        if (_enabled)
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _pickTime,
                icon: const Icon(Icons.schedule),
                label: Text('Change time (${_time.format(context)})'),
              ),
            ),
          ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 8),
      child: Text(text,
          style: Theme.of(context)
              .textTheme
              .labelLarge
              ?.copyWith(color: Theme.of(context).colorScheme.primary)),
    );
  }
}
