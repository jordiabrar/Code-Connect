// lib/data/database.dart

import 'dart:io';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

part 'database.g.dart';

/// Tabel users, dengan kolom baru `profile_picture` yang nullable
class Users extends Table {
  IntColumn get id => integer().autoIncrement()();

  TextColumn get username =>
      text().withLength(min: 3, max: 50).customConstraint('NOT NULL UNIQUE')();

  TextColumn get email =>
      text().withLength(min: 5, max: 100).customConstraint('NOT NULL UNIQUE')();

  TextColumn get password =>
      text().withLength(min: 6, max: 100).customConstraint('NOT NULL')();

  TextColumn get userType => text().named('user_type').customConstraint(
        "NOT NULL CHECK(user_type IN ('organization','personal'))",
      )();

  /// Tambahan: path ke profile picture, boleh null
  TextColumn get profilePicture => text().named('profile_picture').nullable()();
}

/// Tabel events
class Events extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get pamphlet =>
      text().withLength(min: 1, max: 255).customConstraint('NOT NULL')();
  TextColumn get title =>
      text().withLength(min: 1, max: 100).customConstraint('NOT NULL')();
  TextColumn get description => text().customConstraint('NOT NULL')();
  DateTimeColumn get date => dateTime().customConstraint('NOT NULL')();
  TextColumn get location =>
      text().withLength(min: 1, max: 200).customConstraint('NOT NULL')();
  TextColumn get contact =>
      text().withLength(min: 1, max: 100).customConstraint('NOT NULL')();
}

/// Tabel pivot favorites
class Favorites extends Table {
  IntColumn get userId => integer()
      .named('user_id')
      .customConstraint('NOT NULL REFERENCES users(id)')();
  IntColumn get eventId => integer()
      .named('event_id')
      .customConstraint('NOT NULL REFERENCES events(id)')();

  @override
  Set<Column> get primaryKey => {userId, eventId};
}

@DriftDatabase(tables: [Users, Events, Favorites])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_openConnection());

  /// Setelah menambah kolom profile_picture → schemaVersion naik ke 3
  @override
  int get schemaVersion => 3;

 @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: (m, from, to) async {
          if (from < 2) {
            await m.createTable(favorites);
          }
          if (from < 3) {
            // Tambahkan kolom profile_picture ke tabel users
            await m.addColumn(users, users.profilePicture);
          }
        },
      );


  /// Tambah favorit
  Future<void> addFavorite(int userId, int eventId) {
    return into(favorites).insert(
      FavoritesCompanion(
        userId: Value(userId),
        eventId: Value(eventId),
      ),
    );
  }

  /// Hapus favorit
  Future<void> removeFavorite(int userId, int eventId) {
    return (delete(favorites)
          ..where((f) => f.userId.equals(userId) & f.eventId.equals(eventId)))
        .go();
  }

  /// Daftar event favorit untuk user
  Future<List<Event>> getFavoritesForUser(int userId) {
    final q = select(events).join([
      innerJoin(favorites, favorites.eventId.equalsExp(events.id)),
    ])
      ..where(favorites.userId.equals(userId));

    return q.map((row) => row.readTable(events)).get();
  }
}

LazyDatabase _openConnection() {
  return LazyDatabase(() async {
    final dbFolder = await getApplicationDocumentsDirectory();
    final file = File(p.join(dbFolder.path, 'app_database.sqlite'));
    return NativeDatabase(file, logStatements: true);
  });
}
