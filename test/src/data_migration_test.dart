// migrateIfNeeded is called without await to check that errors are thrown
// immediately.
// ignore_for_file: discarded_futures

import 'dart:async';

import 'package:data_migration/data_migration.dart';
import 'package:test/test.dart';

void main() {
  late List<String> calls;

  setUp(() => calls = <String>[]);

  /// A migration which appends `+to` going up and removes it going down,
  /// recording every invocation in [calls].
  DataMigration step(
    int from,
    int to, {
    bool hasUp = true,
    bool hasDown = true,
    bool isAsync = false,
  }) {
    FutureOr<dynamic> wrap(String value) =>
        isAsync ? Future<dynamic>.value(value) : value;

    return DataMigration(
      fromVersion: from,
      toVersion: to,
      up: hasUp
          ? (data) {
              calls.add('up $from-$to');
              return wrap('$data+$to');
            }
          : null,
      down: hasDown
          ? (data) {
              calls.add('down $to-$from');
              final value = data as String;
              expect(value, endsWith('+$to'));
              return wrap(value.substring(0, value.length - '+$to'.length));
            }
          : null,
    );
  }

  DataMigrationManager chain() =>
      DataMigrationManager([step(1, 2), step(2, 3), step(3, 4)]);

  group('DataMigration', () {
    test('exposes versions and callbacks', () {
      dynamic up(dynamic data) => data;
      dynamic down(dynamic data) => data;
      final migration =
          DataMigration(fromVersion: 1, toVersion: 2, up: up, down: down);

      expect(migration.fromVersion, 1);
      expect(migration.toVersion, 2);
      expect(migration.up, same(up));
      expect(migration.down, same(down));
    });

    test('has optional callbacks', () {
      final migration = DataMigration(fromVersion: 1, toVersion: 2);

      expect(migration.up, isNull);
      expect(migration.down, isNull);
    });

    for (final versions in const [
      [2, 2],
      [3, 2],
    ]) {
      final from = versions[0];
      final to = versions[1];

      test('throws when fromVersion is $from and toVersion is $to', () {
        expect(
          () => DataMigration(fromVersion: from, toVersion: to),
          throwsA(
            isA<InvalidMigrationVersionsException>()
                .having((e) => e.fromVersion, 'fromVersion', from)
                .having((e) => e.toVersion, 'toVersion', to),
          ),
        );
      });
    }
  });

  group('DataMigrationManager constructor', () {
    test('throws on duplicate fromVersion', () {
      expect(
        () => DataMigrationManager([step(1, 2), step(1, 3)]),
        throwsA(
          isA<AmbiguousMigrationException>()
              .having((e) => e.version, 'version', 1),
        ),
      );
    });

    test('throws on duplicate toVersion', () {
      expect(
        () => DataMigrationManager([step(1, 3), step(2, 3)]),
        throwsA(
          isA<AmbiguousMigrationException>()
              .having((e) => e.version, 'version', 3),
        ),
      );
    });

    test('is not affected by later changes to the list', () {
      final migrations = [step(1, 2)];
      final manager = DataMigrationManager(migrations);
      migrations.add(step(2, 3));

      expect(manager.migrateIfNeeded('a', fromVersion: 1), 'a+2');
    });
  });

  group('migrating up', () {
    test('applies every migration', () {
      expect(chain().migrateIfNeeded('a', fromVersion: 1), 'a+2+3+4');
      expect(calls, ['up 1-2', 'up 2-3', 'up 3-4']);
    });

    test('starts from an intermediate version', () {
      expect(chain().migrateIfNeeded('a', fromVersion: 2), 'a+3+4');
      expect(calls, ['up 2-3', 'up 3-4']);
    });

    test('stops at an intermediate toVersion', () {
      expect(
        chain().migrateIfNeeded('a', fromVersion: 1, toVersion: 3),
        'a+2+3',
      );
      expect(calls, ['up 1-2', 'up 2-3']);
    });

    test('does not require down callbacks', () {
      final manager = DataMigrationManager(
        [step(1, 2, hasDown: false), step(2, 3, hasDown: false)],
      );

      expect(manager.migrateIfNeeded('a', fromVersion: 1), 'a+2+3');
    });
  });

  group('migrating down', () {
    test('applies every migration', () {
      expect(
        chain().migrateIfNeeded('a+2+3+4', fromVersion: 4, toVersion: 1),
        'a',
      );
      expect(calls, ['down 4-3', 'down 3-2', 'down 2-1']);
    });

    test('applies part of the migrations', () {
      expect(
        chain().migrateIfNeeded('a+2+3', fromVersion: 3, toVersion: 2),
        'a+2',
      );
      expect(calls, ['down 3-2']);
    });

    test('after up returns the initial data', () {
      final manager = chain();
      final migrated = manager.migrateIfNeeded('a', fromVersion: 1);

      expect(
        manager.migrateIfNeeded(migrated, fromVersion: 4, toVersion: 1),
        'a',
      );
    });

    test('ignores a missing down outside the path', () {
      final manager = DataMigrationManager(
        [step(1, 2, hasDown: false), step(2, 3), step(3, 4, hasDown: false)],
      );

      expect(
        manager.migrateIfNeeded('a+3', fromVersion: 3, toVersion: 2),
        'a',
      );
    });
  });

  group('data left unchanged', () {
    final data = Object();

    test('when versions are equal', () {
      expect(
        chain().migrateIfNeeded(data, fromVersion: 2, toVersion: 2),
        same(data),
      );
      expect(calls, isEmpty);
    });

    test('when versions are equal and unknown', () {
      expect(
        chain().migrateIfNeeded(data, fromVersion: 9, toVersion: 9),
        same(data),
      );
      expect(calls, isEmpty);
    });

    test('when there are no migrations', () {
      expect(
        DataMigrationManager([]).migrateIfNeeded(data, fromVersion: 1),
        same(data),
      );
    });

    for (final version in const [4, 5]) {
      test('when data is at version $version and toVersion is omitted', () {
        expect(
          chain().migrateIfNeeded(data, fromVersion: version),
          same(data),
        );
        expect(calls, isEmpty);
      });
    }
  });

  group('list order', () {
    DataMigrationManager shuffled() =>
        DataMigrationManager([step(3, 4), step(1, 2), step(2, 3)]);

    test('is irrelevant going up', () {
      expect(shuffled().migrateIfNeeded('a', fromVersion: 1), 'a+2+3+4');
      expect(calls, ['up 1-2', 'up 2-3', 'up 3-4']);
    });

    test('is irrelevant going down', () {
      expect(
        shuffled().migrateIfNeeded('a+2+3+4', fromVersion: 4, toVersion: 1),
        'a',
      );
      expect(calls, ['down 4-3', 'down 3-2', 'down 2-1']);
    });
  });

  group('missing callback', () {
    test('down in the middle of the path throws before running', () {
      final manager = DataMigrationManager(
        [step(1, 2, hasDown: false), step(2, 3, hasDown: false), step(3, 4)],
      );

      // 2-3 is the first missing one in execution order
      expect(
        () {
          manager.migrateIfNeeded('a+2+3+4', fromVersion: 4, toVersion: 1);
        },
        throwsA(
          isA<MissingDownMigrationException>()
              .having((e) => e.fromVersion, 'fromVersion', 2)
              .having((e) => e.toVersion, 'toVersion', 3),
        ),
      );
      expect(calls, isEmpty);
    });

    test('up in the middle of the path throws before running', () {
      final manager = DataMigrationManager(
        [step(3, 4, hasUp: false), step(2, 3, hasUp: false), step(1, 2)],
      );

      expect(
        () {
          manager.migrateIfNeeded('a', fromVersion: 1);
        },
        throwsA(
          isA<MissingUpMigrationException>()
              .having((e) => e.fromVersion, 'fromVersion', 2)
              .having((e) => e.toVersion, 'toVersion', 3),
        ),
      );
      expect(calls, isEmpty);
    });

    test('is reported only once the path is complete', () {
      final manager = DataMigrationManager([step(1, 2, hasUp: false)]);

      expect(
        () {
          manager.migrateIfNeeded('a', fromVersion: 1, toVersion: 3);
        },
        throwsA(isA<MigrationPathNotFoundException>()),
      );
    });
  });

  group('path not found', () {
    void expectNoPath(
      List<DataMigration> migrations, {
      required int from,
      required int target,
      int? to,
    }) {
      final manager = DataMigrationManager(migrations);

      expect(
        () {
          manager.migrateIfNeeded('a', fromVersion: from, toVersion: to);
        },
        throwsA(
          isA<MigrationPathNotFoundException>()
              .having((e) => e.fromVersion, 'fromVersion', from)
              .having((e) => e.toVersion, 'toVersion', target),
        ),
      );
      expect(calls, isEmpty);
    }

    test('on a gap with explicit toVersion', () {
      expectNoPath([step(1, 2), step(3, 4)], from: 1, to: 4, target: 4);
    });

    test('on a gap with omitted toVersion', () {
      expectNoPath([step(1, 2), step(3, 4)], from: 1, target: 4);
    });

    test('on a gap going down', () {
      expectNoPath([step(1, 2), step(3, 4)], from: 4, to: 1, target: 1);
    });

    test('when no migration starts from fromVersion', () {
      expectNoPath([step(1, 2), step(2, 3)], from: 0, target: 3);
    });

    test('when toVersion does not exist', () {
      expectNoPath([step(1, 2), step(2, 3)], from: 1, to: 9, target: 9);
    });

    test('when a step overshoots the target going up', () {
      expectNoPath([step(1, 2), step(2, 4)], from: 1, to: 3, target: 3);
    });

    test('when a step overshoots the target going down', () {
      expectNoPath([step(1, 3), step(3, 4)], from: 4, to: 2, target: 2);
    });

    test('when the list is empty and toVersion differs', () {
      expectNoPath([], from: 1, to: 2, target: 2);
    });
  });

  group('sync and async', () {
    DataMigrationManager mixed(List<bool> isAsync) => DataMigrationManager([
          for (var i = 0; i < isAsync.length; i++)
            step(i + 1, i + 2, isAsync: isAsync[i]),
        ]);

    test('all sync returns a value', () {
      final result =
          mixed([false, false, false]).migrateIfNeeded('a', fromVersion: 1);

      expect(result, isNot(isA<Future<dynamic>>()));
      expect(result, 'a+2+3+4');
    });

    test('all async returns a Future', () async {
      final result =
          mixed([true, true, true]).migrateIfNeeded('a', fromVersion: 1);

      expect(result, isA<Future<dynamic>>());
      expect(await result, 'a+2+3+4');
    });

    test('mixed returns a Future', () async {
      final result =
          mixed([false, true, false]).migrateIfNeeded('a', fromVersion: 1);

      expect(result, isA<Future<dynamic>>());
      expect(await result, 'a+2+3+4');
      expect(calls, ['up 1-2', 'up 2-3', 'up 3-4']);
    });

    test('async works going down', () async {
      final result = mixed([true, false, true])
          .migrateIfNeeded('a+2+3+4', fromVersion: 4, toVersion: 1);

      expect(result, isA<Future<dynamic>>());
      expect(await result, 'a');
    });

    test('accepts callbacks returning a typed Future', () async {
      final manager = DataMigrationManager([
        DataMigration(
          fromVersion: 1,
          toVersion: 2,
          up: (data) async => 'typed',
        ),
      ]);

      expect(await manager.migrateIfNeeded('a', fromVersion: 1), 'typed');
    });
  });

  group('errors in callbacks', () {
    final error = StateError('boom');

    Matcher wrapped() => isA<DataMigrationException>()
        .having((e) => e.message, 'message', same(error));

    DataMigration syncFailure(int from) => DataMigration(
          fromVersion: from,
          toVersion: from + 1,
          up: (data) => throw error,
        );

    DataMigration asyncFailure(int from) => DataMigration(
          fromVersion: from,
          toVersion: from + 1,
          up: (data) => Future<String>.error(error),
        );

    test('sync error is thrown immediately', () {
      final manager = DataMigrationManager([syncFailure(1), step(2, 3)]);

      expect(
        () {
          manager.migrateIfNeeded('a', fromVersion: 1);
        },
        throwsA(wrapped()),
      );
      expect(calls, isEmpty);
    });

    test('async error completes the Future with an error', () async {
      final manager = DataMigrationManager([asyncFailure(1), step(2, 3)]);

      final result = manager.migrateIfNeeded('a', fromVersion: 1);

      await expectLater(result, throwsA(wrapped()));
      expect(calls, isEmpty);
    });

    test('sync error after an async step is wrapped once', () async {
      final manager = DataMigrationManager(
        [step(1, 2, isAsync: true), syncFailure(2), step(3, 4)],
      );

      final result = manager.migrateIfNeeded('a', fromVersion: 1);

      await expectLater(result, throwsA(wrapped()));
      expect(calls, ['up 1-2']);
    });

    test('async error after an async step is wrapped once', () async {
      final manager = DataMigrationManager(
        [step(1, 2, isAsync: true), asyncFailure(2)],
      );

      final result = manager.migrateIfNeeded('a', fromVersion: 1);

      await expectLater(result, throwsA(wrapped()));
    });

    test('keeps the original stack trace', () {
      final manager = DataMigrationManager([
        DataMigration(
          fromVersion: 1,
          toVersion: 2,
          up: (data) => Error.throwWithStackTrace(
            error,
            StackTrace.fromString('original trace'),
          ),
        ),
      ]);

      try {
        manager.migrateIfNeeded('a', fromVersion: 1);
        fail('expected an exception');
      } on DataMigrationException catch (_, stackTrace) {
        expect(stackTrace.toString(), contains('original trace'));
      }
    });
  });

  group('toString', () {
    test('contains the message', () {
      expect(
        const DataMigrationException('boom').toString(),
        'DataMigration: boom',
      );
    });

    test('contains the versions', () {
      final exceptions = <DataMigrationException>[
        const InvalidMigrationVersionsException(17, 23),
        const MigrationPathNotFoundException(17, 23),
        const MissingUpMigrationException(17, 23),
        const MissingDownMigrationException(17, 23),
      ];

      for (final exception in exceptions) {
        expect(
          exception.toString(),
          allOf(startsWith('DataMigration: '), contains('17'), contains('23')),
        );
      }
      expect(const AmbiguousMigrationException(17).toString(), contains('17'));
    });
  });
}
