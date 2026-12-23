import 'package:data_migration/data_migration.dart';

Future<void> main() async {
  // The first time, I thought a single `int` would be enough to represent
  // my data structure.
  //
  // Later on, I persisted the data using the `SimpleCounter` structure,
  // and after that, I moved to `Counters`.
  //
  // I apply a `DataMigration` to preserve the data
  // saved in previous versions of the application.

  final migrator = DataMigrationManager(
    [
      // int <-> SimpleCounter, synchronous
      DataMigration(
        fromVersion: 1,
        toVersion: 2,
        up: (data) => SimpleCounter(data as int).toJson(),
        down: (data) => SimpleCounter.fromJson(data).count,
      ),
      // SimpleCounter <-> Counters, asynchronous up
      DataMigration(
        fromVersion: 2,
        toVersion: 3,
        up: (data) async {
          final counter = SimpleCounter.fromJson(data);
          return Counters([counter.count]).toJson();
        },
        down: (data) {
          final counters = Counters.fromJson(data);
          return SimpleCounter(counters.counts.first).toJson();
        },
      ),
    ],
  );

  // Only synchronous callbacks are applied: the data is returned directly.
  final simple = migrator.migrateIfNeededSync(3, fromVersion: 1, toVersion: 2);
  print(SimpleCounter.fromJson(simple));

  // An asynchronous callback is applied: `await` the result.
  final latest = await migrator.migrateIfNeeded(3, fromVersion: 1);
  print(Counters.fromJson(latest));

  // Go back to the first version of the data.
  final original = await migrator.migrateIfNeeded(
    latest,
    fromVersion: 3,
    toVersion: 1,
  );
  print('int: $original');
}

class Counters {
  const Counters(this.counts);

  factory Counters.fromJson(dynamic data) {
    return Counters((data as Map<String, dynamic>)['counts'] as List<int>);
  }

  final List<int> counts;

  Map<String, dynamic> toJson() {
    return {'counts': counts};
  }

  @override
  String toString() {
    return 'counts: $counts';
  }
}

class SimpleCounter {
  const SimpleCounter(this.count);

  factory SimpleCounter.fromJson(dynamic data) {
    return SimpleCounter((data as Map<String, dynamic>)['count'] as int);
  }

  final int count;

  Map<String, dynamic> toJson() {
    return {'count': count};
  }

  @override
  String toString() {
    return 'count: $count';
  }
}
