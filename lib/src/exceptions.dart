/// base class for data migration exceptions
class DataMigrationException implements Exception {
  /// constructor
  const DataMigrationException([this.message]);

  /// message
  final Object? message;

  @override
  String toString() {
    return 'DataMigration: $message';
  }
}

/// Thrown when a migration does not have a `fromVersion` lower than its
/// `toVersion`.
class InvalidMigrationVersionsException extends DataMigrationException {
  /// Creates the exception for the invalid [fromVersion] and [toVersion].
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

/// Thrown when several migrations start from the same version or arrive at the
/// same version.
class AmbiguousMigrationException extends DataMigrationException {
  /// Creates the exception for the ambiguous [version].
  const AmbiguousMigrationException(this.version)
      : super(
          'several migrations start from or arrive at version $version',
        );

  /// The version shared by several migrations.
  final int version;
}

/// Thrown when the migrations do not connect two versions.
class MigrationPathNotFoundException extends DataMigrationException {
  /// Creates the exception for the path from [fromVersion] to [toVersion].
  const MigrationPathNotFoundException(this.fromVersion, this.toVersion)
      : super('no migration path from version $fromVersion to $toVersion');

  /// The starting version.
  final int fromVersion;

  /// The target version.
  final int toVersion;
}

/// Thrown when a migration needed to go up has no `up` callback.
class MissingUpMigrationException extends DataMigrationException {
  /// Creates the exception for the migration between [fromVersion] and
  /// [toVersion].
  const MissingUpMigrationException(this.fromVersion, this.toVersion)
      : super('migration $fromVersion-$toVersion has no up callback');

  /// The `fromVersion` of the migration.
  final int fromVersion;

  /// The `toVersion` of the migration.
  final int toVersion;
}

/// Thrown when a migration needed to go down has no `down` callback.
class MissingDownMigrationException extends DataMigrationException {
  /// Creates the exception for the migration between [fromVersion] and
  /// [toVersion].
  const MissingDownMigrationException(this.fromVersion, this.toVersion)
      : super('migration $fromVersion-$toVersion has no down callback');

  /// The `fromVersion` of the migration.
  final int fromVersion;

  /// The `toVersion` of the migration.
  final int toVersion;
}
