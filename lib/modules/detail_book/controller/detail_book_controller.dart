import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../data/repositories/book_repository.dart';
import '../../../data/model/models.dart';

/// Controller GetX untuk halaman Detail Buku (DetailBookPage) yang mengelola
/// struktur outline cerita (Arc -> Chapter -> Scene) dan fungsionalitas CRUD outline.
class DetailBookController extends GetxController {
  final BookRepository repository;
  DetailBookController({required this.repository});

  final RxList<OutlineNode> outlineNodes = <OutlineNode>[].obs;
  final RxBool isLoading = false.obs;

  late Book book;

  @override
  void onInit() {
    super.onInit();
    // Mengambil objek buku yang dikirim sebagai argument navigasi
    book = Get.arguments as Book;
    loadOutline();
  }

  /// Memuat struktur outline cerita milik buku ini dari database
  Future<void> loadOutline() async {
    isLoading.value = true;
    try {
      final fetched = await repository.getOutlineNodes(book.id);
      outlineNodes.value = fetched;
    } catch (e) {
      Get.snackbar(
        'Error',
        'Gagal memuat outline cerita: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withOpacity(0.9),
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Menambah node outline baru (Arc, Chapter, atau Scene) ke dalam struktur
  Future<void> addOutlineNode({
    required String title,
    required OutlineNodeType type,
    String? parentId,
    String? summary,
  }) async {
    final nodeId = 'n_${book.id}_${DateTime.now().millisecondsSinceEpoch}';
    
    // Tentukan orderIndex berikutnya agar urutan node rapi
    final siblings = outlineNodes.where((n) => n.parentId == parentId);
    final nextIndex = siblings.isEmpty 
        ? 0 
        : siblings.map((n) => n.orderIndex).reduce((a, b) => a > b ? a : b) + 1;

    final newNode = OutlineNode(
      id: nodeId,
      bookId: book.id,
      parentId: parentId,
      title: title,
      type: type,
      summary: summary == null || summary.isEmpty ? 'Belum ada ringkasan/sinopsis.' : summary,
      content: type == OutlineNodeType.scene ? 'Mulai tulis adegan di sini...' : null,
      orderIndex: nextIndex,
      status: 'draft',
    );

    isLoading.value = true;
    try {
      await repository.insertOutlineNode(newNode);
      await loadOutline();
      
      String typeLabel = type == OutlineNodeType.arc 
          ? 'Bagian/Arc' 
          : (type == OutlineNodeType.chapter ? 'Bab' : 'Adegan');
          
      Get.snackbar(
        'Sukses', 
        'Berhasil menambahkan $typeLabel baru: "$title"',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.shade800.withOpacity(0.9),
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Gagal menambahkan outline: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withOpacity(0.9),
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Memperbarui judul/summary dari outline node tertentu
  Future<void> updateNode(OutlineNode node) async {
    isLoading.value = true;
    try {
      await repository.updateOutlineNode(node);
      await loadOutline();
    } catch (e) {
      Get.snackbar(
        'Error',
        'Gagal memperbarui outline: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withOpacity(0.9),
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }

  /// Menghapus node outline secara permanen (rekursif untuk child node-nya)
  Future<void> deleteNode(String id) async {
    isLoading.value = true;
    try {
      await repository.deleteOutlineNode(id);
      await loadOutline();
      Get.snackbar(
        'Terhapus', 
        'Outline cerita berhasil dihapus beserta seluruh bagian di bawahnya.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.amber.shade900.withOpacity(0.9),
        colorText: Colors.white,
      );
    } catch (e) {
      Get.snackbar(
        'Error',
        'Gagal menghapus outline: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.redAccent.withOpacity(0.9),
        colorText: Colors.white,
      );
    } finally {
      isLoading.value = false;
    }
  }
}
