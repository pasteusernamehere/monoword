import 'package:flutter_test/flutter_test.dart';

import 'package:monoword/core/storage/database.dart';

void main() {
  group('AppDatabase', () {
    test('can create in-memory database', () async {
      final db = AppDatabase.forTesting();
      expect(db, isNotNull);
      await db.close();
    });
  });
}
