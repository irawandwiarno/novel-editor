import '../../core/database/database_helper.dart';
import '../model/models.dart';
import 'package:sqflite/sqflite.dart';

/// Kontrak repository untuk mencari entity (character/object/place) yang
/// bisa di-tag di editor. Sengaja dibuat sebagai interface supaya
/// implementasi storage (Hive, Isar, SQLite, REST API, dsb) bisa diganti
/// tanpa menyentuh controller atau widget editor sama sekali.
abstract class EntityRepository {
  Future<List<TaggableEntity>> search(String query, {int limit = 20});
}

/// Implementasi Repository menggunakan SQLite (sqflite).
class SqfliteEntityRepository implements EntityRepository {
  final NovelDatabaseHelper _dbHelper = NovelDatabaseHelper.instance;

  @override
  Future<List<TaggableEntity>> search(String query, {int limit = 20}) async {
    final db = await _dbHelper.database;

    // Mencari entitas berdasarkan nama dengan pencarian case-insensitive menggunakan LIKE
    final List<Map<String, dynamic>> maps = await db.query(
      'entities',
      where: 'name LIKE ?',
      whereArgs: ['%$query%'],
      limit: limit,
    );

    return maps.map((map) {
      final id = map['id'] as String;
      final name = map['name'] as String;
      final type = _parseEntityType(map['type'] as String);
      final subtitle = map['subtitle'] as String?;

      switch (type) {
        case EntityType.character:
          return Character(
            id: id,
            name: name,
            subtitle: subtitle,
            age: map['age'] as int?,
            gender: map['gender'] as String?,
            role: map['role'] as String?,
          );
        case EntityType.object:
          return ObjectEntity(
            id: id,
            name: name,
            subtitle: subtitle,
            category: map['category'] as String?,
          );
        case EntityType.place:
          return Place(
            id: id,
            name: name,
            subtitle: subtitle,
            location: map['location'] as String?,
          );
      }
    }).toList();
  }

  /// Membantu menambahkan entitas baru secara dinamis ke SQLite database
  Future<void> insertEntity(TaggableEntity entity) async {
    final db = await _dbHelper.database;
    
    final Map<String, Object?> mapData = {
      'id': entity.id,
      'name': entity.name,
      'type': entity.type.name,
      'subtitle': entity.subtitle,
      'age': null,
      'gender': null,
      'role': null,
      'location': null,
      'category': null,
    };

    if (entity is Character) {
      mapData['age'] = entity.age;
      mapData['gender'] = entity.gender;
      mapData['role'] = entity.role;
    } else if (entity is Place) {
      mapData['location'] = entity.location;
    } else if (entity is ObjectEntity) {
      mapData['category'] = entity.category;
    }

    await db.insert(
      'entities',
      mapData,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Membantu menghapus entitas dari database
  Future<void> deleteEntity(String id) async {
    final db = await _dbHelper.database;
    await db.delete(
      'entities',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Parser string dari database ke EntityType enum
  EntityType _parseEntityType(String typeStr) {
    switch (typeStr) {
      case 'character':
        return EntityType.character;
      case 'object':
        return EntityType.object;
      case 'place':
        return EntityType.place;
      default:
        return EntityType.character;
    }
  }
}

/// Contoh implementasi in-memory untuk development/testing.
class InMemoryEntityRepository implements EntityRepository {
  final List<TaggableEntity> _all;
  InMemoryEntityRepository(this._all);

  @override
  Future<List<TaggableEntity>> search(String query, {int limit = 20}) async {
    if (query.isEmpty) return _all.take(limit).toList();
    final q = query.toLowerCase();
    return _all.where((e) => e.name.toLowerCase().contains(q)).take(limit).toList();
  }
}
