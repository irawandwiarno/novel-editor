import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../data/repositories/book_repository.dart';
import '../../../data/model/models.dart';

/// Controller GetX untuk halaman utama (Home) yang menangani daftar buku novel,
/// pembuatan buku baru beserta outline template-nya, dan penghapusan buku.
class HomeController extends GetxController {
  final BookRepository repository;
  HomeController({required this.repository});

  final RxList<Book> books = <Book>[].obs;
  final RxBool isLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadBooks();
  }

  /// Memuat semua daftar buku dari database
  Future<void> loadBooks() async {
    isLoading.value = true;
    try {
      final fetchedBooks = await repository.getAllBooks();
      books.value = fetchedBooks;
    } catch (e) {
      Get.snackbar(
        'Error',
        'Gagal memuat daftar buku: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withOpacity(0.9),
        colorText: Colors.white,
      );
      print('Error saat memuat daftar buku: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// Membuat buku baru dan memberikan struktur outline awal secara otomatis
  Future<void> createBook(String title, String synopsis) async {
    final bookId = 'b_${DateTime.now().millisecondsSinceEpoch}';
    
    // Daftar cover placeholder premium dari Unsplash
    final covers = [
      'https://images.unsplash.com/photo-1543002588-bfa74002ed7e?w=500&auto=format&fit=crop&q=60',
      'https://images.unsplash.com/photo-1512820790803-83ca734da794?w=500&auto=format&fit=crop&q=60',
      'https://images.unsplash.com/photo-1476275466078-4007374efbbe?w=500&auto=format&fit=crop&q=60',
      'https://images.unsplash.com/photo-1516979187457-637abb4f9353?w=500&auto=format&fit=crop&q=60',
    ];
    //books.length % covers.length
    final coverUrl = covers[0];

    final newBook = Book(
      id: bookId,
      title: title,
      author: 'Penulis Novel',
      synopsis: synopsis.isEmpty ? 'Belum ada sinopsis untuk draf buku ini.' : synopsis,
      coverUrl: coverUrl,
      createdAt: DateTime.now(),
    );

    isLoading.value = true;
    try {
      await repository.insertBook(newBook);
      
      // Membuat template struktur outline cerita awal: Bagian I (Arc) -> Bab 1 (Chapter) -> Adegan 1 (Scene)
      final arcId = 'n_${bookId}_arc1';
      final chId = 'n_${bookId}_ch1';
      final scId = 'n_${bookId}_sc1';

      await repository.insertOutlineNode(OutlineNode(
        id: arcId,
        bookId: bookId,
        parentId: null,
        title: 'Bagian I: Panggilan Petualangan',
        type: OutlineNodeType.arc,
        summary: 'Pengenalan latar belakang dunia dan pemicu insiden pertama bagi tokoh utama.',
        orderIndex: 0,
      ));

      await repository.insertOutlineNode(OutlineNode(
        id: chId,
        bookId: bookId,
        parentId: arcId,
        title: 'Bab 1: Titik Awal',
        type: OutlineNodeType.chapter,
        summary: 'Pengenalan tokoh utama sedang beraktivitas sebelum hidupnya berubah selamanya.',
        orderIndex: 0,
      ));

      await repository.insertOutlineNode(OutlineNode(
        id: scId,
        bookId: bookId,
        parentId: chId,
        title: 'Adegan 1: Membuka Gerbang',
        type: OutlineNodeType.scene,
        summary: 'Tokoh utama berdiri menatap cakrawala, merenungkan mimpinya.',
        content: 'Matahari pagi menyinari draf cerita baru ini. Tulis atau panggil AI untuk membantu menyempurnakannya...',
        orderIndex: 0,
      ));

      await loadBooks();
      Get.snackbar(
        'Sukses',
        'Buku "$title" berhasil dibuat lengkap dengan draf outline pertama!',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.shade800.withOpacity(0.9),
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Gagal membuat buku baru: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withOpacity(0.9),
        colorText: Colors.white,
      );
      print('Error saat membuat buku baru: $e');
    } finally {
      isLoading.value = false;
    }
  }

  /// Menghapus buku beserta outlines secara permanen
  Future<void> deleteBook(String id) async {
    isLoading.value = true;
    try {
      await repository.deleteBook(id);
      await loadBooks();
      Get.snackbar(
        'Terhapus',
        'Buku berhasil dihapus secara permanen.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.amber.shade900.withOpacity(0.9),
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Gagal menghapus buku: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withOpacity(0.9),
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
