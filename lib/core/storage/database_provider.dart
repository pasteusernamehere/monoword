import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'database.dart';

/// Provider for the application database instance.
///
/// Using a singleton-like provider to ensure only one connection to the
/// SQLite database exists throughout the application lifecycle.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();

  ref.onDispose(db.close);

  return db;
});
