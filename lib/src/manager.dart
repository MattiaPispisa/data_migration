import 'dart:async';
import 'dart:math';

import 'package:data_migration/src/data_migration.dart';
import 'package:data_migration/src/exceptions.dart';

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
class DataMigrationManager {
  /// Creates a manager with a copy of [migrations], in any order.
  ///
  /// Throws [AmbiguousMigrationException] if two migrations have the same
  /// `fromVersion` or the same `toVersion`.
  DataMigrationManager(List<DataMigration> migrations)
      : _migrations = List<DataMigration>.unmodifiable(migrations) {
    final fromVersions = <int>{};
    final toVersions = <int>{};

    for (final migration in _migrations) {
      if (!fromVersions.add(migration.fromVersion)) {
        throw AmbiguousMigrationException(migration.fromVersion);
      }
      if (!toVersions.add(migration.toVersion)) {
        throw AmbiguousMigrationException(migration.toVersion);
      }
    }
  }

  final List<DataMigration> _migrations;

  /// Migrates [data] from [fromVersion] to [toVersion].
  ///
  /// If [toVersion] is omitted, it is the highest version among the
  /// migrations; data already at or beyond it (or with no migrations at all)
  /// is returned unchanged.
  ///
  /// If [toVersion] is greater than [fromVersion] the `up` callbacks are
  /// applied, if it is lower the `down` callbacks are applied, if it is equal
  /// [data] is returned unchanged.
  ///
  /// The result is a direct value when every applied callback is synchronous,
  /// otherwise it is a [Future]. `await` is valid in both cases.
  ///
  /// Validation errors and errors of the synchronous callbacks which run
  /// before the first asynchronous one are thrown immediately, not through a
  /// [Future]: handle errors with `try`/`catch` around an `await`, since
  /// `.catchError` alone does not catch them.
  ///
  /// Before running any callback, throws:
  /// * [MigrationPathNotFoundException] if the migrations do not connect
  ///   [fromVersion] to the target version;
  /// * [MissingUpMigrationException] or [MissingDownMigrationException] if a
  ///   migration of the path lacks the needed callback.
  ///
  /// An error raised by a callback is reported as a [DataMigrationException]
  /// whose `message` is the original error.
  FutureOr<dynamic> migrateIfNeeded(
    dynamic data, {
    required int fromVersion,
    int? toVersion,
  }) {
    final int target;
    if (toVersion != null) {
      target = toVersion;
    } else {
      if (_migrations.isEmpty) {
        return data;
      }
      target = _migrations.map((migration) => migration.toVersion).reduce(max);
      if (fromVersion >= target) {
        return data;
      }
    }

    if (target == fromVersion) {
      return data;
    }

    return _run(data, _callbacks(fromVersion, target), 0);
  }

  /// The callbacks to apply, in order, to go from [from] to [to].
  List<DataMigrationCallback> _callbacks(int from, int to) {
    final isUp = to > from;
    final path = <DataMigration>[];
    var version = from;

    while (version != to) {
      final step = _adjacent(version, isUp: isUp);
      if (step == null) {
        throw MigrationPathNotFoundException(from, to);
      }

      version = isUp ? step.toVersion : step.fromVersion;
      if (isUp ? version > to : version < to) {
        throw MigrationPathNotFoundException(from, to);
      }
      path.add(step);
    }

    return path.map((step) {
      final callback = isUp ? step.up : step.down;
      if (callback != null) {
        return callback;
      }
      if (isUp) {
        throw MissingUpMigrationException(step.fromVersion, step.toVersion);
      }
      throw MissingDownMigrationException(step.fromVersion, step.toVersion);
    }).toList();
  }

  /// The migration which leaves [version] in the given direction, if any.
  DataMigration? _adjacent(int version, {required bool isUp}) {
    for (final migration in _migrations) {
      if ((isUp ? migration.fromVersion : migration.toVersion) == version) {
        return migration;
      }
    }
    return null;
  }

  /// Applies [callbacks] to [data], beginning with the one at [start].
  ///
  /// Stays synchronous until a callback returns a [Future].
  FutureOr<dynamic> _run(
    dynamic data,
    List<DataMigrationCallback> callbacks,
    int start,
  ) {
    var current = data;

    for (var i = start; i < callbacks.length; i++) {
      final FutureOr<dynamic> result;
      try {
        result = callbacks[i](current);
      } catch (error, stackTrace) {
        _fail(error, stackTrace);
      }

      if (result is Future) {
        return result.then<dynamic>(
          (value) => _run(value, callbacks, i + 1),
          onError: _fail,
        );
      }
      current = result;
    }

    return current;
  }

  /// Wraps the [error] of a callback in a [DataMigrationException].
  Never _fail(Object error, StackTrace stackTrace) {
    Error.throwWithStackTrace(DataMigrationException(error), stackTrace);
  }
}
