/// Tipe entity yang bisa di-tag di dalam teks novel.
enum EntityType { character, object, place }

/// Data entity dari database (character, object, place) yang bisa
/// dipanggil lewat trigger '#' di editor.
abstract class TaggableEntity {
  final String id;
  final String name;
  final EntityType type;
  final String? subtitle; // contoh: deskripsi singkat untuk dropdown

  const TaggableEntity({
    required this.id,
    required this.name,
    required this.type,
    this.subtitle,
  });
}

/// Representasi entitas karakter dalam novel
class Character extends TaggableEntity {
  final int? age;
  final String? gender;
  final String? role;

  const Character({
    required super.id,
    required super.name,
    super.subtitle,
    this.age,
    this.gender,
    this.role,
  }) : super(type: EntityType.character);
}

/// Representasi entitas objek (senjata, barang pusaka, dll) dalam novel.
/// Menggunakan nama ObjectEntity agar tidak bentrok dengan class Object bawaan Dart.
class ObjectEntity extends TaggableEntity {
  final String? category;

  const ObjectEntity({
    required super.id,
    required super.name,
    super.subtitle,
    this.category,
  }) : super(type: EntityType.object);
}

/// Representasi entitas tempat/lokasi dalam novel
class Place extends TaggableEntity {
  final String? location;

  const Place({
    required super.id,
    required super.name,
    super.subtitle,
    this.location,
  }) : super(type: EntityType.place);
}

/// Menandai rentang [start, end) di dalam teks yang merujuk ke sebuah
/// TaggableEntity. Disimpan terpisah dari teks (bukan sebagai markup di
/// dalam string) supaya teks novel tetap plain & portable.
class TagSpan {
  int start;
  int end; // exclusive
  final String entityId;
  final EntityType type;

  TagSpan({
    required this.start,
    required this.end,
    required this.entityId,
    required this.type,
  });

  int get length => end - start;

  TagSpan copyWith({int? start, int? end}) => TagSpan(
        start: start ?? this.start,
        end: end ?? this.end,
        entityId: entityId,
        type: type,
      );
}

/// Representasi Buku / Novel
class Book {
  final String id;
  final String title;
  final String? author;
  final String? synopsis;
  final String? coverUrl;
  final DateTime createdAt;

  const Book({
    required this.id,
    required this.title,
    this.author,
    this.synopsis,
    this.coverUrl,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'author': author,
      'synopsis': synopsis,
      'coverUrl': coverUrl,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory Book.fromMap(Map<String, dynamic> map) {
    return Book(
      id: map['id'] as String,
      title: map['title'] as String,
      author: map['author'] as String?,
      synopsis: map['synopsis'] as String?,
      coverUrl: map['coverUrl'] as String?,
      createdAt: DateTime.parse(map['createdAt'] as String),
    );
  }
}

/// Tipe struktur outline cerita dalam novel
enum OutlineNodeType { arc, chapter, scene }

/// Representasi node dalam pohon outline (bisa berupa Arc/Bagian, Bab, atau Adegan/Scene)
class OutlineNode {
  final String id;
  final String bookId;
  final String? parentId; // null untuk root-level node (misal Arc)
  final String title;
  final OutlineNodeType type;
  final String? summary; // Sinopsis ringkas bagian ini untuk AI Agent
  final String? content; // Isi teks novel (hanya diisi jika type == scene)
  final int orderIndex;
  final String status; // 'draft', 'in_progress', 'completed'

  const OutlineNode({
    required this.id,
    required this.bookId,
    this.parentId,
    required this.title,
    required this.type,
    this.summary,
    this.content,
    required this.orderIndex,
    this.status = 'draft',
  });

  OutlineNode copyWith({
    String? title,
    String? summary,
    String? content,
    int? orderIndex,
    String? status,
  }) {
    return OutlineNode(
      id: id,
      bookId: bookId,
      parentId: parentId,
      title: title ?? this.title,
      type: type,
      summary: summary ?? this.summary,
      content: content ?? this.content,
      orderIndex: orderIndex ?? this.orderIndex,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'bookId': bookId,
      'parentId': parentId,
      'title': title,
      'type': type.name,
      'summary': summary,
      'content': content,
      'orderIndex': orderIndex,
      'status': status,
    };
  }

  factory OutlineNode.fromMap(Map<String, dynamic> map) {
    return OutlineNode(
      id: map['id'] as String,
      bookId: map['bookId'] as String,
      parentId: map['parentId'] as String?,
      title: map['title'] as String,
      type: OutlineNodeType.values.firstWhere((e) => e.name == map['type']),
      summary: map['summary'] as String?,
      content: map['content'] as String?,
      orderIndex: map['orderIndex'] as int,
      status: map['status'] as String? ?? 'draft',
    );
  }
}
