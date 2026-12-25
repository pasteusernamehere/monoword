import 'package:drift/drift.dart';

/// Reading statistics table - tracks reading sessions for analytics.
class ReadingStatistics extends Table {
  /// Unique identifier for the session (UUID)
  TextColumn get id => text()();
  
  /// Book ID (foreign key to Books table)
  TextColumn get bookId => text()();
  
  /// Session identifier (groups related events if needed)
  TextColumn get sessionId => text()();
  
  /// When the reading session started
  DateTimeColumn get startTime => dateTime()();
  
  /// When the reading session ended
  DateTimeColumn get endTime => dateTime()();
  
  /// Total words presented during the session
  IntColumn get wordsPresented => integer().withDefault(const Constant(0))();
  
  /// Average WPM during the session
  RealColumn get avgWpm => real().nullable()();
  
  @override
  Set<Column> get primaryKey => {id};
}
