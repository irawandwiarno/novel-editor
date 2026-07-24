import 'package:get/get.dart';
import '../../../data/repositories/book_repository.dart';
import '../controller/home_controller.dart';

/// Binding GetX untuk halaman utama (Home) yang menginjeksi BookRepository
/// dan HomeController.
class HomeBinding extends Bindings {
  @override
  void dependencies() {
    // Injeksi BookRepository secara permanen agar bisa dipakai di halaman mana pun
    final repo = Get.put<BookRepository>(BookRepository(), permanent: true);
    
    // Injeksi HomeController secara lazy
    Get.lazyPut<HomeController>(() => HomeController(repository: repo));
  }
}
