import 'package:get/get.dart';
import '../controller/editor_page_controller.dart';
import '../../../data/repositories/entity_repository.dart';
import '../../../data/repositories/book_repository.dart';
import '../../../data/model/models.dart';

/// Binding untuk halaman EditorPage untuk menginjeksi repository entitas,
/// BookRepository, dan EditorPageController dengan melewatkan parameter scene.
class EditorPageBinding extends Bindings {
  @override
  void dependencies() {
    // Inisialisasi repository entitas SQLite (sqflite)
    final repo = SqfliteEntityRepository();
    
    // Cari BookRepository global
    final bookRepo = Get.find<BookRepository>();

    // Ambil arguments berupa node scene
    final OutlineNode scene = Get.arguments as OutlineNode;

    // Daftarkan controller dengan inisialisasi teks awal dari database
    Get.lazyPut<EditorPageController>(() => EditorPageController(
      repository: repo,
      bookRepository: bookRepo,
      scene: scene,
    ));
  }
}
