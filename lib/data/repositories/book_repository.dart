import '../../core/database/database_helper.dart';
import '../model/models.dart';
import 'package:sqflite/sqflite.dart';

/// Repository untuk mengelola data Buku (Book) dan Outline cerita (OutlineNode)
/// di database SQLite lokal.
class BookRepository {
  final NovelDatabaseHelper _dbHelper = NovelDatabaseHelper.instance;

  // ---------------------------------------------------------------------
  // Book Operations
  // ---------------------------------------------------------------------

  /// Mengambil daftar semua buku diurutkan berdasarkan tanggal dibuat terbaru
  Future<List<Book>> getAllBooks() async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'books',
      orderBy: 'createdAt DESC',
    );
    return maps.map((map) => Book.fromMap(map)).toList();
  }

  /// Menambah atau memperbarui buku
  Future<void> insertBook(Book book) async {
    final db = await _dbHelper.database;
    await db.insert(
      'books',
      book.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Menghapus buku beserta seluruh outline cerita di dalamnya secara cascade
  Future<void> deleteBook(String bookId) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      await txn.delete(
        'books',
        where: 'id = ?',
        whereArgs: [bookId],
      );
      await txn.delete(
        'outline_nodes',
        where: 'bookId = ?',
        whereArgs: [bookId],
      );
    });
  }

  // ---------------------------------------------------------------------
  // Outline Node Operations
  // ---------------------------------------------------------------------

  /// Mengambil seluruh node outline (arc, chapter, scene) milik buku tertentu
  Future<List<OutlineNode>> getOutlineNodes(String bookId) async {
    final db = await _dbHelper.database;
    final List<Map<String, dynamic>> maps = await db.query(
      'outline_nodes',
      where: 'bookId = ?',
      orderBy: 'orderIndex ASC',
    );
    return maps.map((map) => OutlineNode.fromMap(map)).toList();
  }

  /// Menambah atau menimpa outline node baru
  Future<void> insertOutlineNode(OutlineNode node) async {
    final db = await _dbHelper.database;
    await db.insert(
      'outline_nodes',
      node.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Memperbarui isi outline node (misal judul, sinopsis, konten teks, atau status)
  Future<void> updateOutlineNode(OutlineNode node) async {
    final db = await _dbHelper.database;
    await db.update(
      'outline_nodes',
      node.toMap(),
      where: 'id = ?',
      whereArgs: [node.id],
    );
  }

  /// Menghapus outline node tertentu secara rekursif (jika menghapus Arc,
  /// maka Chapter dan Scene di dalamnya akan ikut terhapus secara otomatis).
  Future<void> deleteOutlineNode(String nodeId) async {
    final db = await _dbHelper.database;
    await db.transaction((txn) async {
      final List<String> idsToDelete = [nodeId];

      // Ambil seluruh node untuk pencarian child secara memori di transaksi ini
      final List<Map<String, dynamic>> maps = await txn.query('outline_nodes');
      final allNodes = maps.map((map) => OutlineNode.fromMap(map)).toList();

      void collectChildren(String parentId) {
        final children = allNodes.where((n) => n.parentId == parentId);
        for (final child in children) {
          idsToDelete.add(child.id);
          collectChildren(child.id);
        }
      }

      collectChildren(nodeId);

      for (final id in idsToDelete) {
        await txn.delete(
          'outline_nodes',
          where: 'id = ?',
          whereArgs: [id],
        );
      }
    });
  }
}
