## [2.0.0] - 2026-12-22

### Breaking changes

- `DataMigration.migrate` is replaced by `up` and `down`: move the body of `migrate` to `up`, and add `down` if you need to go back to older versions
- `DataMigration` is a concrete class with callbacks: instead of implementing it, create it with `DataMigration(fromVersion: ..., toVersion: ..., up: ..., down: ...)`
- The constructors of `DataMigration` and `DataMigrationManager` are no longer `const`: remove `const` from the calls and from the declarations that contain them
- `fromVersion` must be lower than `toVersion`, otherwise `InvalidMigrationVersionsException` is thrown: swap the versions and describe the reverse step with `down`
- Two migrations with the same `fromVersion` or the same `toVersion` throw `AmbiguousMigrationException`: keep a single migration for each step
- An incomplete path throws `MigrationPathNotFoundException`: register every step between the version of your data and the target one
- `migrateIfNeeded` returns `FutureOr<dynamic>` instead of `Future<dynamic>` and can throw immediately: use `try`/`catch` around an `await`, not only `.catchError`

### Added

- Downgrades: `down` callbacks and the optional `toVersion` parameter of `migrateIfNeeded`
- Synchronous migrations: the result is a direct value when every applied callback is synchronous
- `InvalidMigrationVersionsException`, `AmbiguousMigrationException`, `MigrationPathNotFoundException`, `MissingUpMigrationException` and `MissingDownMigrationException`

## [1.0.0] - 2024-08-11

### First release

- DataMigrationManager
- DataMigration
- DataMigrationException