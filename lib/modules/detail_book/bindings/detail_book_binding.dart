import 'package:get/get.dart';
import '../../../data/repositories/book_repository.dart';
import '../controller/detail_book_controller.dart';

/// Binding GetX untuk halaman Detail Buku (DetailBookPage) yang menginjeksi
/// BookRepository (mengambil instance global) dan DetailBookController.
class DetailBookBinding extends Bindings {
  @override
  void dependencies() {
    // Mengambil BookRepository yang sudah diinjeksi secara permanen
    final repo = Get.find<BookRepository>();
    
    // Injeksi DetailBookController
    Get.lazyPut<DetailBookController>(() => DetailBookController(repository: repo));
  }
}
