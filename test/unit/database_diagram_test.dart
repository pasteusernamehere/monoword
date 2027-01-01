import 'dart:io';

import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:monoword/core/storage/database.dart';

/// Keeps the diagram in docs/architecture.md true to the schema.
void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase.forTesting());
  tearDown(() => db.close());

  final diagram = RegExp(r'```mermaid\nerDiagram\n(.*?)```', dotAll: true)
      .firstMatch(File('docs/architecture.md').readAsStringSync())![1]!;

  test('the diagram shows every table, column, type and key', () async {
    final drawn = {
      for (final table
          in RegExp(r'^ +(\w+) \{\n(.*?)^ +\}', multiLine: true, dotAll: true)
              .allMatches(diagram))
        table[1]!: {
          for (final line in table[2]!.trim().split('\n'))
            // Without the remark in quotes.
            line.split('"').first.trim(),
        },
    };

    final actual = <String, Set<String>>{};
    for (final table in db.allTables) {
      final name = table.actualTableName;
      Future<List<QueryRow>> pragma(String pragma) =>
          db.customSelect('PRAGMA $pragma').get();

      final foreign = {
        for (final row in await pragma('foreign_key_list($name)'))
          row.read<String>('from'),
      };
      final unique = <String>{};
      for (final index in await pragma('index_list($name)')) {
        if (index.read<String>('origin') != 'u') continue;
        final columns =
            await pragma('index_info(${index.read<String>('name')})');
        unique.addAll(columns.map((row) => row.read<String>('name')));
      }
      actual[name] = {
        for (final column in await pragma('table_info($name)'))
          [
            column.read<String>('type'),
            column.read<String>('name'),
            [
              if (column.read<int>('pk') > 0) 'PK',
              if (foreign.contains(column.read<String>('name'))) 'FK',
              if (unique.contains(column.read<String>('name'))) 'UK',
            ].join(', '),
          ].join(' ').trim(),
      };
    }

    expect(drawn, actual);
  });

  test('the diagram shows every relation', () async {
    final drawn = {
      for (final relation
          in RegExp(r'^ +(\w+) \S*--\S* (\w+) :', multiLine: true)
              .allMatches(diagram))
        (relation[1]!, relation[2]!),
    };
    final actual = <(String, String)>{};
    for (final table in db.allTables) {
      final name = table.actualTableName;
      final keys =
          await db.customSelect('PRAGMA foreign_key_list($name)').get();
      actual.addAll(keys.map((row) => (row.read<String>('table'), name)));
    }
    expect(drawn, actual);
  });
}
