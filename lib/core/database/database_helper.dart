import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class NovelDatabaseHelper {
  static final NovelDatabaseHelper instance = NovelDatabaseHelper._init();
  static Database? _database;

  NovelDatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('novel_writer.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 3,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    // Membuat tabel entities untuk menyimpan karakter, objek, dan tempat
    await db.execute('''
      CREATE TABLE entities (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        type TEXT NOT NULL, -- 'character', 'object', 'place'
        subtitle TEXT,
        age INTEGER,
        gender TEXT,
        role TEXT,
        location TEXT,
        category TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE books (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        author TEXT,
        synopsis TEXT,
        coverUrl TEXT,
        createdAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE outline_nodes (
        id TEXT PRIMARY KEY,
        bookId TEXT NOT NULL,
        parentId TEXT,
        title TEXT NOT NULL,
        type TEXT NOT NULL, -- 'arc', 'chapter', 'scene'
        summary TEXT,
        content TEXT,
        orderIndex INTEGER NOT NULL,
        status TEXT NOT NULL
      )
    ''');

    // Seeding data awal secara otomatis agar user dapat langsung menguji tagging '#'
    // await _seedInitialData(db);
    // await _seedBooksAndNodes(db);
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('ALTER TABLE entities ADD COLUMN age INTEGER');
      await db.execute('ALTER TABLE entities ADD COLUMN gender TEXT');
      await db.execute('ALTER TABLE entities ADD COLUMN role TEXT');
      await db.execute('ALTER TABLE entities ADD COLUMN location TEXT');
      await db.execute('ALTER TABLE entities ADD COLUMN category TEXT');
    }
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE books (
          id TEXT PRIMARY KEY,
          title TEXT NOT NULL,
          author TEXT,
          synopsis TEXT,
          coverUrl TEXT,
          createdAt TEXT NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE outline_nodes (
          id TEXT PRIMARY KEY,
          bookId TEXT NOT NULL,
          parentId TEXT,
          title TEXT NOT NULL,
          type TEXT NOT NULL, -- 'arc', 'chapter', 'scene'
          summary TEXT,
          content TEXT,
          orderIndex INTEGER NOT NULL,
          status TEXT NOT NULL
        )
      ''');
      await _seedBooksAndNodes(db);
    }
  }

  Future<void> _seedInitialData(Database db) async {
    final initialEntities = [
      {
        'id': 'sq_1',
        'name': 'Aria',
        'type': 'character',
        'subtitle': 'Protagonis Utama (SQLite)',
        'age': 19,
        'gender': 'Perempuan',
        'role': 'Protagonis',
      },
      {
        'id': 'sq_2',
        'name': 'Kael',
        'type': 'character',
        'subtitle': 'Rival/Antagonis (SQLite)',
        'age': 21,
        'gender': 'Laki-laki',
        'role': 'Antagonis',
      },
      {
        'id': 'sq_3',
        'name': 'Pedang Naga',
        'type': 'object',
        'subtitle': 'Senjata Pusaka (SQLite)',
        'category': 'Senjata',
      },
      {
        'id': 'sq_4',
        'name': 'Lembah Sunyi',
        'type': 'place',
        'subtitle': 'Hutan Terlarang (SQLite)',
        'location': 'Wilayah Utara',
      },
      {
        'id': 'sq_5',
        'name': 'Raja Arthur',
        'type': 'character',
        'subtitle': 'Penguasa Kerajaan (SQLite)',
        'age': 45,
        'gender': 'Laki-laki',
        'role': 'Pendukung',
      },
      {
        'id': 'sq_6',
        'name': 'Cincin Keabadian',
        'type': 'object',
        'subtitle': 'Artefak Kuno (SQLite)',
        'category': 'Aksesoris/Artefak',
      },
      {
        'id': 'sq_7',
        'name': 'Kastil Elandria',
        'type': 'place',
        'subtitle': 'Ibu kota Kerajaan (SQLite)',
        'location': 'Pusat Kerajaan',
      },
    ];

    final batch = db.batch();
    for (var entity in initialEntities) {
      batch.insert('entities', entity, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<void> _seedBooksAndNodes(Database db) async {
    final initialBooks = [
      {
        'id': 'b1',
        'title': 'Cahaya di Lembah Sunyi',
        'author': 'Alex Schreiber',
        'synopsis': 'Perjalanan seorang ksatria mencari rahasia di balik kabut Lembah Sunyi.',
        'coverUrl': 'https://images.unsplash.com/photo-1543002588-bfa74002ed7e?w=500&auto=format&fit=crop&q=60',
        'createdAt': DateTime.now().toIso8601String(),
      },
      {
        'id': 'b2',
        'title': 'Misteri Kastil Elandria',
        'author': 'Sophia Rain',
        'synopsis': 'Intrik politik dan sihir terlarang di dalam pusat kekuasaan kerajaan Elandria.',
        'coverUrl': 'https://images.unsplash.com/photo-1512820790803-83ca734da794?w=500&auto=format&fit=crop&q=60',
        'createdAt': DateTime.now().toIso8601String(),
      }
    ];

    final batch = db.batch();
    for (var book in initialBooks) {
      batch.insert('books', book, conflictAlgorithm: ConflictAlgorithm.replace);
    }

    final initialNodes = [
      {
        'id': 'n1_arc1',
        'bookId': 'b1',
        'parentId': null,
        'title': 'Bagian I: Panggilan Petualangan',
        'type': 'arc',
        'summary': 'Pengenalan tokoh Aria, pemicu konflik utama, dan keberangkatannya ke Lembah Sunyi.',
        'content': null,
        'orderIndex': 0,
        'status': 'in_progress',
      },
      {
        'id': 'n1_ch1',
        'bookId': 'b1',
        'parentId': 'n1_arc1',
        'title': 'Bab 1: Gerbang Kabut',
        'type': 'chapter',
        'summary': 'Aria bersiap memasuki Lembah Sunyi dan berhadapan dengan bahaya pertama.',
        'content': null,
        'orderIndex': 0,
        'status': 'in_progress',
      },
      {
        'id': 'n1_sc1',
        'bookId': 'b1',
        'parentId': 'n1_ch1',
        'title': 'Adegan 1: Menembus Batas',
        'type': 'scene',
        'summary': 'Aria menembus gerbang kabut di pinggiran Lembah Sunyi.',
        'content': 'Malam itu begitu sunyi di #Lembah Sunyi. #Aria menatap langit kelam, mengelus gagang #Pedang Naga miliknya. Dia tahu bahwa #Kael tidak akan membiarkannya pergi hidup-hidup dari tempat ini.',
        'orderIndex': 0,
        'status': 'completed',
      },
      {
        'id': 'n1_sc2',
        'bookId': 'b1',
        'parentId': 'n1_ch1',
        'title': 'Adegan 2: Suara Terasing',
        'type': 'scene',
        'summary': 'Aria mendengar desas-desus atau bisikan misterius di dalam hutan.',
        'content': 'Langkah kakinya memecah ranting kering. Angin berembus kencang membisikkan bahaya yang mendekat. Aria mempererat cengkeramannya pada #Pedang Naga.',
        'orderIndex': 1,
        'status': 'draft',
      },
      {
        'id': 'n1_ch2',
        'bookId': 'b1',
        'parentId': 'n1_arc1',
        'title': 'Bab 2: Musuh dalam Selimut',
        'type': 'chapter',
        'summary': 'Kael mulai menunjukkan rencananya untuk menjebak Aria.',
        'content': null,
        'orderIndex': 1,
        'status': 'draft',
      },
      {
        'id': 'n1_ch2_sc1',
        'bookId': 'b1',
        'parentId': 'n1_ch2',
        'title': 'Adegan 1: Rencana Kael',
        'type': 'scene',
        'summary': 'Kael berdiskusi dengan sekutunya untuk menjebak Aria.',
        'content': 'Di dalam Kastil Elandria, #Kael sedang memegang #Cincin Keabadian miliknya, merencanakan jebakan untuk Aria di Lembah Sunyi.',
        'orderIndex': 0,
        'status': 'draft',
      },
      {
        'id': 'n2_arc1',
        'bookId': 'b2',
        'parentId': null,
        'title': 'Bagian I: Konspirasi Istana',
        'type': 'arc',
        'summary': 'Latar belakang intrik di Kastil Elandria dan pembunuhan raja.',
        'content': null,
        'orderIndex': 0,
        'status': 'draft',
      },
    ];

    for (var node in initialNodes) {
      batch.insert('outline_nodes', node, conflictAlgorithm: ConflictAlgorithm.replace);
    }
    await batch.commit(noResult: true);
  }

  Future<void> close() async {
    final db = _database;
    if (db != null) {
      await db.close();
    }
  }
}
