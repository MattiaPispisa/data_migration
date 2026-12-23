import 'dart:async';
import 'dart:math' as math;

import 'package:data_migration/src/data_migration.dart';
import 'package:data_migration/src/exceptions.dart';

/// {@template data_migration_manager}
/// Applies a list of [DataMigration]s to move data between versions.
///
/// ```dart
/// final manager = DataMigrationManager([
///   DataMigration(
///     fromVersion: 1,
///     toVersion: 2,
///     up: (data) => {'count': data},
///     down: (data) => (data as Map<String, dynamic>)['count'],
///   ),
/// ]);
///
/// final upgraded = await manager.migrateIfNeeded(3, fromVersion: 1);
/// final downgraded = await manager.migrateIfNeeded(
///   upgraded,
///   fromVersion: 2,
///   toVersion: 1,
/// );
/// ```
/// {@endtemplate}
class DataMigrationManager {
  /// {@macro data_migration_manager}
  ///
  /// The [migrations] are copied and can be in any order.
  ///
  /// Throws [AmbiguousMigrationException] if two migrations have the same
  /// `fromVersion` or the same `toVersion`.
  DataMigrationManager(List<DataMigration> migrations) {
    for (final migration in migrations) {
      final from = migration.fromVersion;
      final to = migration.toVersion;

      if (_byFromVersion.containsKey(from)) {
        throw AmbiguousMigrationException(from);
      }
      if (_byToVersion.containsKey(to)) {
        throw AmbiguousMigrationException(to);
      }
      _byFromVersion[from] = migration;
      _byToVersion[to] = migration;
    }
  }

  /// The migrations by `fromVersion`, to go up.
  final _byFromVersion = <int, DataMigration>{};

  /// The migrations by `toVersion`, to go down.
  final _byToVersion = <int, DataMigration>{};

  /// The highest version among the migrations, null if there are none.
  late final int? _latestVersion =
      _byToVersion.isEmpty ? null : _byToVersion.keys.reduce(math.max);

  /// Migrates [data] from [fromVersion] to [toVersion].
  ///
  /// {@template data_migration_manager.versions}
  /// If [toVersion] is omitted, it is the highest version among the
  /// migrations; data already at or beyond it (or with no migrations at all)
  /// is returned unchanged.
  ///
  /// If [toVersion] is greater than [fromVersion] the `up` callbacks are
  /// applied, if it is lower the `down` callbacks are applied, if it is equal
  /// [data] is returned unchanged.
  ///
  /// Before running any callback, fails with:
  /// * [MigrationPathNotFoundException] if the migrations do not connect
  ///   [fromVersion] to the target version;
  /// * [MissingUpMigrationException] or [MissingDownMigrationException] if a
  ///   migration of the path lacks the needed callback.
  ///
  /// An error raised by a callback is reported as a [DataMigrationException]
  /// whose `message` is the original error.
  /// {@endtemplate}
  ///
  /// Callbacks can be synchronous or asynchronous. Every error is reported
  /// through the returned [Future].
  ///
  /// See [migrateIfNeededSync] to get the data without a [Future].
  Future<dynamic> migrateIfNeeded(
    dynamic data, {
    required int fromVersion,
    int? toVersion,
  }) async {
    var current = data;

    for (final step in _steps(fromVersion, toVersion)) {
      try {
        current = await step.callback(current);
      } catch (error, stackTrace) {
        _fail(error, stackTrace);
      }
    }

    return current;
  }

  /// Synchronously migrates [data] from [fromVersion] to [toVersion].
  ///
  /// {@macro data_migration_manager.versions}
  ///
  /// Every applied callback must be synchronous: throws
  /// [AsyncMigrationException] at the first one which returns a [Future]. This
  /// is known only by running it, so the callbacks before it have already run.
  ///
  /// See [migrateIfNeeded] to apply asynchronous callbacks too.
  dynamic migrateIfNeededSync(
    dynamic data, {
    required int fromVersion,
    int? toVersion,
  }) {
    var current = data;

    for (final step in _steps(fromVersion, toVersion)) {
      try {
        current = step.callback(current);
      } catch (error, stackTrace) {
        _fail(error, stackTrace);
      }

      if (current is Future) {
        // nobody awaits it: its error must not be reported as unhandled
        current.ignore();
        throw AsyncMigrationException(
          step.migration.fromVersion,
          step.migration.toVersion,
        );
      }
    }

    return current;
  }

  /// The steps to apply, in order, to go from [from] to [toVersion], or to the
  /// latest version if it is null. Empty if there is nothing to do.
  List<_Step> _steps(int from, int? toVersion) {
    final to = toVersion ?? math.max(from, _latestVersion ?? from);
    final isUp = to > from;
    final migrations = isUp ? _byFromVersion : _byToVersion;
    final path = <DataMigration>[];
    var version = from;

    while (version != to) {
      final migration = migrations[version];
      if (migration == null) {
        throw MigrationPathNotFoundException(from, to);
      }

      version = isUp ? migration.toVersion : migration.fromVersion;
      if (isUp ? version > to : version < to) {
        throw MigrationPathNotFoundException(from, to);
      }
      path.add(migration);
    }

    return path.map((migration) {
      final callback = isUp ? migration.up : migration.down;
      if (callback != null) {
        return _Step(migration, callback);
      }
      if (isUp) {
        throw MissingUpMigrationException(
          migration.fromVersion,
          migration.toVersion,
        );
      }
      throw MissingDownMigrationException(
        migration.fromVersion,
        migration.toVersion,
      );
    }).toList();
  }

  /// Wraps the [error] of a callback in a [DataMigrationException].
  Never _fail(Object error, StackTrace stackTrace) {
    Error.throwWithStackTrace(DataMigrationException(error), stackTrace);
  }
}

/// A [migration] with its [callback] for the direction to apply.
class _Step {
  const _Step(this.migration, this.callback);

  final DataMigration migration;
  final DataMigrationCallback callback;
}
