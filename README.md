# Data Migration

[![ci][ci_badge]][ci_link]
[![License: MIT][license_badge]][license_link]
[![coverage][coverage_badge]][coverage_link]

A library for applying a series of migrations to upgrade or downgrade data structures between
versions, synchronously or asynchronously.

## Installation

```yaml
dependencies:
  data_migration: ^2.0.0
```

## How to use

1. Create your set of migrations. Each one connects `fromVersion` to a higher `toVersion`: `up`
   goes forward, `down` goes back.

   ```dart
   final migrator = DataMigrationManager([
     DataMigration(
       fromVersion: 1,
       toVersion: 2,
       up: (data) => {'count': data},
       down: (data) => (data as Map<String, dynamic>)['count'],
     ),
     DataMigration(
       fromVersion: 2,
       toVersion: 3,
       up: (data) async => {
         'counts': [(data as Map<String, dynamic>)['count']],
       },
       down: (data) => {
         'count': ((data as Map<String, dynamic>)['counts'] as List).first,
       },
     ),
   ]);
   ```

   The order of the list does not matter. Each callback receives the result of the previous one.

2. Upgrade the data. Without `toVersion` the target is the latest version.

   ```dart
   final latest = await migrator.migrate(3, fromVersion: 1);
   // {counts: [3]}
   ```

3. Downgrade the data by passing a lower `toVersion`.

   ```dart
   final old = await migrator.migrate(
     latest,
     fromVersion: 3,
     toVersion: 1,
   );
   // 3
   ```

The data is returned unchanged when `toVersion` equals `fromVersion`, and, if `toVersion` is
omitted, when the data is already at or past the latest version (or there are no migrations).

### Sync or async

Callbacks can return a value or a `Future`. `migrate` accepts both and always returns a
`Future`, which also reports every error.

Where you can't use `await` (a `fromJson`, a constructor, the initial state of a widget), use
`migrateSync`: it takes the same arguments, returns the data directly and throws the errors
immediately.

```dart
final counter = migrator.migrateSync(3, fromVersion: 1, toVersion: 2);
// {count: 3}
```

Every callback it applies must be synchronous, otherwise it throws `AsyncMigrationException`. This
is known only by running the callback, so the previous ones have already run.

### Exceptions

All of them extend `DataMigrationException`.

| Exception                             | Thrown when                                                                            |
| ------------------------------------- | -------------------------------------------------------------------------------------- |
| `InvalidMigrationVersionsException`   | a `DataMigration` is created with `fromVersion` not lower than `toVersion`             |
| `AmbiguousMigrationException`         | a `DataMigrationManager` gets two migrations with the same `fromVersion` or `toVersion` |
| `MigrationPathNotFoundException`      | the migrations do not connect `fromVersion` to the target version                      |
| `MissingUpMigrationException`         | a migration needed to go up has no `up` callback                                       |
| `MissingDownMigrationException`       | a migration needed to go down has no `down` callback                                   |
| `AsyncMigrationException`             | `migrateSync` applies a callback that returns a `Future`                       |
| `DataMigrationException`              | a callback fails; `message` is the original error                                      |

The path and missing callback checks happen before any callback runs.

## Migrating from 1.x

`DataMigration` is no longer an interface to implement: pass the body of `migrate` as `up`.

Before:

```dart
class CounterV1DataMigration implements DataMigration {
  const CounterV1DataMigration();

  @override
  int get fromVersion => 1;

  @override
  int get toVersion => 2;

  @override
  Future<dynamic> migrate(dynamic data) async {
    return {'count': data};
  }
}
```

After:

```dart
final counterV1DataMigration = DataMigration(
  fromVersion: 1,
  toVersion: 2,
  up: (data) => {'count': data},
  down: (data) => (data as Map<String, dynamic>)['count'], // optional
);
```

On the manager, `migrateIfNeeded` is now `migrate`, with the same arguments:

```dart
// before
await migrator.migrateIfNeeded(data, fromVersion: 1);
// after
await migrator.migrate(data, fromVersion: 1);
```

See the [changelog](./CHANGELOG.md) for all the breaking changes.

## Examples

In the [example](./example/main.dart) and [tests](./test/src/),
there are some examples of "data migration."

[ci_badge]: https://img.shields.io/github/actions/workflow/status/MattiaPispisa/data_migration/main.yaml
[ci_link]: https://github.com/MattiaPispisa/data_migration/actions/workflows/main.yaml
[license_badge]: https://img.shields.io/badge/license-MIT-blue.svg
[license_link]: https://opensource.org/licenses/MIT
[coverage_badge]: https://img.shields.io/codecov/c/github/MattiaPispisa/data_migration/main?logo=codecov
[coverage_link]: https://app.codecov.io/gh/MattiaPispisa/data_migration/tree/main
