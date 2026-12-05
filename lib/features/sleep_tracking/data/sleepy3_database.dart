import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'sleepy3_database.g.dart';

/// Session rows. Timestamps are stored as Unix milliseconds so the exact
/// local time survives a round-trip; Drift's DateTime columns would depend on
/// its timezone mapping.
///
/// `health_record_id` is unique when present so a Health Connect record can be
/// downloaded once. SQLite allows any number of nulls in a unique index, which
/// is what local rows keep until they are uploaded.
@DataClassName('SleepSessionRow')
@TableIndex(
  name: 'sleep_sessions_health_record_id',
  columns: {#healthRecordId},
  unique: true,
)
class SleepSessions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get startedAtMillis => integer()();
  IntColumn get endedAtMillis => integer().nullable()();

  /// Distinguishes a delayed start from older open rows after a clock change.
  BoolColumn get hasScheduledStart =>
      boolean().withDefault(const Constant(false))();

  /// Health Connect UUID once the record is uploaded or downloaded.
  TextColumn get healthRecordId => text().nullable()();

  /// Stable Health Connect id used to update the same record.
  ///
  /// Filled for every local row, even before it is uploaded, so an edit can
  /// address the record without creating a duplicate. Downloaded rows keep
  /// their own record id and leave this null.
  TextColumn get healthClientRecordId => text().nullable()();

  /// Health Connect record version, incremented on every upload attempt.
  ///
  /// Zero means the record was never written by Sleepy3. Downloaded rows start
  /// at one and are not updated by the local editor.
  IntColumn get healthRecordVersion =>
      integer().withDefault(const Constant(0))();

  /// When the record was last uploaded to or downloaded from Health Connect.
  IntColumn get healthSyncedAtMillis => integer().nullable()();

  /// Set when the session is not eligible for upload, such as a sleep shorter
  /// than the recordable minimum.
  BoolColumn get healthSyncSkipped =>
      boolean().withDefault(const Constant(false))();

  /// Set by a history import. Automatic retries skip blocked rows; only an
  /// explicit upload may send them to Health Connect.
  BoolColumn get healthSyncBlocked =>
      boolean().withDefault(const Constant(false))();

  /// `local` for sessions started in Sleepy3, `healthConnect` for downloads.
  TextColumn get origin => text().withDefault(const Constant('local'))();

  /// Package of the app that wrote a downloaded Health Connect record.
  ///
  /// Null for sessions started in Sleepy3. Stored so the session editor can
  /// name the source app even when the local copy is shown in Local mode.
  TextColumn get sourceId => text().nullable()();
}

/// App-wide key/value preferences. Keys are stable strings so future settings
/// can be added without another table migration.
@DataClassName('PreferenceRow')
class Preferences extends Table {
  TextColumn get settingKey => text()();
  TextColumn get settingValue => text()();

  @override
  Set<Column> get primaryKey => {settingKey};
}

@DriftDatabase(tables: [SleepSessions, Preferences])
class Sleepy3Database extends _$Sleepy3Database {
  Sleepy3Database() : super(driftDatabase(name: 'sleepy3'));

  /// Used by tests with an in-memory database.
  Sleepy3Database.forTesting(super.e);

  @override
  int get schemaVersion => 7;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // v2 adds the preferences table. Existing sessions are untouched.
      if (from < 2) {
        await m.createTable(preferences);
      }
      // v3 adds the Health Connect metadata. Existing rows stay local,
      // unsynced and eligible for upload.
      if (from < 3) {
        await m.addColumn(sleepSessions, sleepSessions.healthRecordId);
        await m.addColumn(sleepSessions, sleepSessions.healthSyncedAtMillis);
        await m.addColumn(sleepSessions, sleepSessions.healthSyncSkipped);
        await m.addColumn(sleepSessions, sleepSessions.origin);
        await m.createIndex(sleepSessionsHealthRecordId);
      }
      // v4 adds the stable Health Connect record id and the version used to
      // update the same record. Local rows get their client id now so a later
      // upload or edit never has to guess it. A row that already has a record
      // id is treated as version 1; rows never uploaded stay at zero.
      if (from < 4) {
        await m.addColumn(sleepSessions, sleepSessions.healthClientRecordId);
        await m.addColumn(sleepSessions, sleepSessions.healthRecordVersion);
        await customStatement(
          "UPDATE sleep_sessions "
          "SET health_client_record_id = 'sleepy3-' || started_at_millis "
          "WHERE origin = 'local'",
        );
        await customStatement(
          'UPDATE sleep_sessions '
          'SET health_record_version = 1 '
          'WHERE health_record_id IS NOT NULL',
        );
      }
      // v5 stores the package that wrote a downloaded record, so the session
      // editor can name the source app even in Local mode. Existing downloads
      // keep null and fall back to a generic label until the next import.
      if (from < 5) {
        await m.addColumn(sleepSessions, sleepSessions.sourceId);
      }
      // v6 adds the import block. A restored local row must not be uploaded by
      // the automatic retry; the explicit Add action clears the flag.
      if (from < 6) {
        await m.addColumn(sleepSessions, sleepSessions.healthSyncBlocked);
      }
      if (from < 7) {
        await m.addColumn(sleepSessions, sleepSessions.hasScheduledStart);
      }
    },
  );
}
