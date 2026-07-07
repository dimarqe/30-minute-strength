import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'core/env.dart';
import 'data/catalog/catalog_loader.dart';
import 'state/providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase + sign the user in anonymously when configured. Without
  // credentials the app runs locally (no cloud sync / leaderboard) so it stays
  // launchable during early development.
  if (Env.hasSupabase) {
    try {
      await Supabase.initialize(
        url: Env.supabaseUrl,
        publishableKey: Env.supabaseAnonKey,
      );
      final auth = Supabase.instance.client.auth;
      if (auth.currentSession == null) {
        await auth.signInAnonymously();
      }
    } catch (_) {
      // Fall back to local/offline mode if Supabase init fails.
    }
  }

  // Load the bundled catalog and prefs once, then inject as plain values so the
  // rest of the app is synchronous.
  final catalog = await CatalogLoader.load();
  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [
        catalogProvider.overrideWithValue(catalog),
        sharedPrefsProvider.overrideWithValue(prefs),
      ],
      child: const ThirtyMinuteStrengthApp(),
    ),
  );
}
