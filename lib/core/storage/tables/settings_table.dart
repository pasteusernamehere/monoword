import 'package:drift/drift.dart';

/// Settings table - stores user preferences as key-value pairs.
/// 
/// Values are JSON-encoded to support complex types like lists and maps.
class Settings extends Table {
  /// Setting key (e.g., 'defaultWpm', 'fontSize', 'theme')
  TextColumn get key => text()();
  
  /// Setting value (JSON-encoded)
  TextColumn get value => text()();
  
  @override
  Set<Column> get primaryKey => {key};
}
