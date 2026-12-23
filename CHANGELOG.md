## [2.0.0] - 2026-12-22

### Breaking changes

- `DataMigration.migrate` is replaced by `up` and `down`: move the body of `migrate` to `up`, and add `down` if you need to go back to older versions
- `DataMigrationManager.migrateIfNeeded` is renamed `migrate`: rename the calls, the arguments are the same
- `DataMigration` is a concrete class with callbacks: instead of implementing it, create it with `DataMigration(fromVersion: ..., toVersion: ..., up: ..., down: ...)`
- The constructors of `DataMigration` and `DataMigrationManager` are no longer `const`: remove `const` from the calls and from the declarations that contain them
- `fromVersion` must be lower than `toVersion`, otherwise `InvalidMigrationVersionsException` is thrown: swap the versions and describe the reverse step with `down`
- Two migrations with the same `fromVersion` or the same `toVersion` throw `AmbiguousMigrationException`: keep a single migration for each step
- An incomplete path throws `MigrationPathNotFoundException`: register every step between the version of your data and the target one

### Added

- Downgrades: `down` callbacks and the optional `toVersion` parameter of `migrate`
- Synchronous migrations: callbacks can return a direct value, and `migrateSync` returns the migrated data without a `Future`
- `InvalidMigrationVersionsException`, `AmbiguousMigrationException`, `MigrationPathNotFoundException`, `MissingUpMigrationException`, `MissingDownMigrationException` and `AsyncMigrationException`

## [1.0.0] - 2024-08-11

### First release

- DataMigrationManager
- DataMigration
- DataMigrationException