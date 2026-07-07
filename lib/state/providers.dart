import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/catalog/exercise_catalog.dart';
import '../data/local/local_store.dart';
import '../data/models/leaderboard_entry.dart';
import '../data/supabase/remote_sync.dart';
import '../features/progression/progression_engine.dart';
import '../services/program_builder.dart';
import 'app_controller.dart';
import 'app_data.dart';

/// Provided as a value from `main()` after async initialization.
final sharedPrefsProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError('sharedPrefsProvider must be overridden in main()'),
);

/// The bundled exercise catalog, loaded once in `main()` and injected.
final catalogProvider = Provider<ExerciseCatalog>(
  (ref) => throw UnimplementedError('catalogProvider must be overridden in main()'),
);

final localStoreProvider =
    Provider<LocalStore>((ref) => LocalStore(ref.watch(sharedPrefsProvider)));

final remoteSyncProvider = Provider<RemoteSync>((ref) => RemoteSync());

final ladderBuilderProvider =
    Provider<LadderBuilder>((ref) => LadderBuilder(ref.watch(catalogProvider)));

final ladderProgressionProvider = Provider<LadderProgression>(
    (ref) => LadderProgression(ref.watch(catalogProvider).progression));

final appControllerProvider =
    NotifierProvider<AppController, AppData>(AppController.new);

/// Leaderboard rows, optionally filtered by fitness level (null = all).
final leaderboardProvider =
    FutureProvider.family<List<LeaderboardEntry>, String?>((ref, fitnessLevel) {
  return ref.watch(remoteSyncProvider).leaderboard(fitnessLevel: fitnessLevel);
});

/// Whether the optional warm-up is prepended to guided sessions.
class WarmupNotifier extends Notifier<bool> {
  @override
  bool build() => ref.watch(localStoreProvider).warmupEnabled();

  void set(bool value) {
    ref.read(localStoreProvider).setWarmupEnabled(value);
    state = value;
  }
}

final warmupEnabledProvider =
    NotifierProvider<WarmupNotifier, bool>(WarmupNotifier.new);
