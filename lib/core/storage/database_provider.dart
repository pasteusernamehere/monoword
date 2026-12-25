import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:drift/drift.dart';
import 'package:rsvp_reader/core/storage/database.dart';

/// Provider for the application database instance.
/// 
/// Using a singleton-like provider to ensure only one connection to the 
/// SQLite database exists throughout the application lifecycle.
final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  
  // Ensure the database is closed when the provider is disposed.
  ref.onDispose(() => db.close());
  
  return db;
});
