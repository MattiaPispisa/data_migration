/// {@template data_migration_exception}
/// base class for data migration exceptions
/// {@endtemplate}
class DataMigrationException implements Exception {
  /// {@macro data_migration_exception}
  const DataMigrationException([this.message]);

  /// message
  final Object? message;

  @override
  String toString() {
    return 'DataMigration: $message';
  }
}

/// {@template invalid_migration_versions_exception}
/// Thrown when a migration does not have a `fromVersion` lower than its
/// `toVersion`.
/// {@endtemplate}
class InvalidMigrationVersionsException extends DataMigrationException {
  /// {@macro invalid_migration_versions_exception}
  const InvalidMigrationVersionsException(this.fromVersion, this.toVersion)
      : super(
          'fromVersion ($fromVersion) must be lower than '
          'toVersion ($toVersion)',
        );

  /// The `fromVersion` of the invalid migration.
  final int fromVersion;

  /// The `toVersion` of the invalid migration.
  final int toVersion;
}

/// {@template ambiguous_migration_exception}
/// Thrown when several migrations start from the same version or arrive at the
/// same version.
/// {@endtemplate}
class AmbiguousMigrationException extends DataMigrationException {
  /// {@macro ambiguous_migration_exception}
  const AmbiguousMigrationException(this.version)
      : super(
          'several migrations start from or arrive at version $version',
        );

  /// The version shared by several migrations.
  final int version;
}

/// {@template migration_path_not_found_exception}
/// Thrown when the migrations do not connect two versions.
/// {@endtemplate}
class MigrationPathNotFoundException extends DataMigrationException {
  /// {@macro migration_path_not_found_exception}
  const MigrationPathNotFoundException(this.fromVersion, this.toVersion)
      : super('no migration path from version $fromVersion to $toVersion');

  /// The starting version.
  final int fromVersion;

  /// The target version.
  final int toVersion;
}

/// {@template missing_up_migration_exception}
/// Thrown when a migration needed to go up has no `up` callback.
/// {@endtemplate}
class MissingUpMigrationException extends DataMigrationException {
  /// {@macro missing_up_migration_exception}
  const MissingUpMigrationException(this.fromVersion, this.toVersion)
      : super('migration $fromVersion-$toVersion has no up callback');

  /// The `fromVersion` of the migration.
  final int fromVersion;

  /// The `toVersion` of the migration.
  final int toVersion;
}

/// {@template missing_down_migration_exception}
/// Thrown when a migration needed to go down has no `down` callback.
/// {@endtemplate}
class MissingDownMigrationException extends DataMigrationException {
  /// {@macro missing_down_migration_exception}
  const MissingDownMigrationException(this.fromVersion, this.toVersion)
      : super('migration $fromVersion-$toVersion has no down callback');

  /// The `fromVersion` of the migration.
  final int fromVersion;

  /// The `toVersion` of the migration.
  final int toVersion;
}

/// {@template async_migration_exception}
/// Thrown when a synchronous migration applies a callback which returns a
/// `Future`.
/// {@endtemplate}
class AsyncMigrationException extends DataMigrationException {
  /// {@macro async_migration_exception}
  const AsyncMigrationException(this.fromVersion, this.toVersion)
      : super(
          'migration $fromVersion-$toVersion is asynchronous, '
          'use migrateIfNeeded',
        );

  /// The `fromVersion` of the migration.
  final int fromVersion;

  /// The `toVersion` of the migration.
  final int toVersion;
}
