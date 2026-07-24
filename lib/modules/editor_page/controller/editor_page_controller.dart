import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../../novel/novel_editor_controller.dart';
import '../../../data/repositories/book_repository.dart';
import '../../../data/model/models.dart';
import '../../../data/repositories/entity_repository.dart';

/// Controller khusus untuk halaman Editor Page yang mewarisi fungsi dari
/// [NovelEditorController] agar dapat mengontrol editor novel dan fungsionalitas
/// halaman secara terpadu.
class EditorPageController extends NovelEditorController {
  final BookRepository bookRepository;
  final OutlineNode scene;

  EditorPageController({
    required EntityRepository repository,
    required this.bookRepository,
    required this.scene,
  }) : super(
          repository: repository,
          initialText: scene.content ?? '',
        ) {
    chapterTitle.value = scene.title;
  }

  /// Status judul bab novel
  final RxString chapterTitle = ''.obs;

  /// Status loading saat menyimpan dokumen
  final RxBool isSaving = false.obs;

  /// Status loading saat AI sedang memproses modifikasi teks
  final RxBool isProcessingAI = false.obs;

  /// Penyimpanan konten novel ke database SQLite lokal
  Future<void> saveContent() async {
    if (isSaving.value) return;
    
    isSaving.value = true;
    try {
      // Update scene content ke database
      final updatedNode = scene.copyWith(content: textController.text);
      await bookRepository.updateOutlineNode(updatedNode);
      
      Get.snackbar(
        'Tersimpan',
        'Naskah berhasil disimpan ke database.',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.shade800.withOpacity(0.9),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        icon: const Icon(Icons.check_circle_outline, color: Colors.white),
      );
    } catch (e) {
      Get.snackbar(
        'Gagal',
        'Gagal menyimpan novel: $e',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.red.shade800.withOpacity(0.9),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        icon: const Icon(Icons.error_outline, color: Colors.white),
      );
    } finally {
      isSaving.value = false;
    }
  }

  /// Memproses edit teks dengan AI
  Future<void> processTextWithAI() async {
    final sel = textController.selection;
    if (!sel.isValid || sel.isCollapsed) {
      Get.snackbar(
        'Pilih Teks',
        'Silakan blok/pilih bagian paragraf terlebih dahulu untuk diedit oleh AI.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: Colors.amber.shade900.withOpacity(0.9),
        colorText: Colors.white,
        margin: const EdgeInsets.all(16),
        borderRadius: 12,
        icon: const Icon(Icons.info_outline, color: Colors.white),
      );
      return;
    }

    isProcessingAI.value = true;
    
    await requestAIEdit(
      onAIProcess: (selectedText) async {
        try {
          // Simulasi pemanggilan AI Agent (misal Gemini/OpenAI API)
          await Future.delayed(const Duration(seconds: 2));
          
          // Contoh transformasi sederhana: membuat teks lebih puitis/dramatis (dummy)
          return 'Dengan langkah gemetar, $selectedText (Telah disempurnakan oleh AI)';
        } catch (e) {
          return selectedText; // Kembalikan teks asli jika gagal
        } finally {
          isProcessingAI.value = false;
        }
      },
    );
  }
}
