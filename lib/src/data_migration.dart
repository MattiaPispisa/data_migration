import 'dart:async';

import 'package:data_migration/src/exceptions.dart';

/// A step of a migration, takes the data in one version and returns it in
/// another one, either directly or as a [Future].
typedef DataMigrationCallback = FutureOr<dynamic> Function(dynamic data);

/// {@template data_migration}
/// A migration between [fromVersion] and [toVersion].
///
/// ```dart
/// final migration = DataMigration(
///   fromVersion: 1,
///   toVersion: 2,
///   up: (data) => {'count': data},
///   down: (data) => (data as Map<String, dynamic>)['count'],
/// );
/// ```
/// {@endtemplate}
class DataMigration {
  /// {@macro data_migration}
  ///
  /// Throws [InvalidMigrationVersionsException] if [fromVersion] is not lower
  /// than [toVersion].
  DataMigration({
    required this.fromVersion,
    required this.toVersion,
    this.up,
    this.down,
  }) {
    if (fromVersion >= toVersion) {
      throw InvalidMigrationVersionsException(fromVersion, toVersion);
    }
  }

  /// The lower version handled by this migration.
  final int fromVersion;

  /// The higher version handled by this migration.
  final int toVersion;

  /// Takes the data from [fromVersion] to [toVersion].
  final DataMigrationCallback? up;

  /// Takes the data from [toVersion] to [fromVersion].
  final DataMigrationCallback? down;
}
