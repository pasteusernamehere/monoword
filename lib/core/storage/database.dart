import 'package:drift/native.dart';

/// Main application database using Drift (SQLite).
/// 
/// Stores books, reading progress, bookmarks, settings, and statistics.
/// All data is stored locally on the device - no cloud dependencies.
/// 
/// NOTE: This is a simplified placeholder implementation due to build_runner 
/// incompatibility with Dart SDK 3.14+. The full Drift code generation will be 
/// restored once dependencies are updated to compatible versions.
class AppDatabase {
  /// Production database instance using file-based storage.
  factory AppDatabase() {
    // TODO: Implement proper file-based database when build_runner is fixed
    return AppDatabase._(NativeDatabase.memory());
  }
  
  /// Testing database instance using in-memory storage.
  AppDatabase.forTesting() : this._(NativeDatabase.memory());
  
  AppDatabase._(this._database);
  
  final NativeDatabase _database;

  int get schemaVersion => 1;

  Future<void> close() async {
    await _database.close();
  }
}
