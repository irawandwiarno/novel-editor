import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../novel/novel_editor_field.dart';
import '../controller/editor_page_controller.dart';

/// Halaman Editor Novel premium yang mengintegrasikan [NovelEditorField]
/// dengan GetX state management ([EditorPageController]) dan fungsionalitas AI/Undo/Redo.
class EditorPage extends GetView<EditorPageController> {
  const EditorPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Memastikan controller siap dipakai
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      resizeToAvoidBottomInset: true, // Agar quick-action bar melayang di atas keyboard
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surfaceContainer,
        elevation: 0,
        scrolledUnderElevation: 1,
        title: Obx(() => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  controller.chapterTitle.value,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                Text(
                  'Draf Novel',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            )),
        actions: [
          // Tombol Undo
          ListenableBuilder(
            listenable: controller.textController,
            builder: (context, _) => IconButton(
              icon: const Icon(Icons.undo_rounded),
              tooltip: 'Undo',
              onPressed: controller.textController.canUndo
                  ? controller.textController.undo
                  : null,
            ),
          ),
          // Tombol Redo
          ListenableBuilder(
            listenable: controller.textController,
            builder: (context, _) => IconButton(
              icon: const Icon(Icons.redo_rounded),
              tooltip: 'Redo',
              onPressed: controller.textController.canRedo
                  ? controller.textController.redo
                  : null,
            ),
          ),
          const SizedBox(width: 4),
          // Tombol Simpan
          Obx(() {
            final isSaving = controller.isSaving.value;
            return IconButton(
              icon: isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.save_rounded),
              tooltip: 'Simpan ke Lokal',
              onPressed: isSaving ? null : controller.saveContent,
            );
          }),
          const SizedBox(width: 8),
        ],
      ),
      body: Stack(
        children: [
          // Layer Editor Novel
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: NovelEditorField(
              controller: controller,
              style: theme.textTheme.bodyLarge?.copyWith(
                fontSize: 17,
                height: 1.6,
                letterSpacing: 0.2,
                color: theme.colorScheme.onSurface.withOpacity(0.9),
              ),
            ),
          ),

          // Overlay Indikator AI Processing
          Obx(() {
            if (!controller.isProcessingAI.value) return const SizedBox.shrink();
            return Container(
              color: Colors.black.withOpacity(0.3),
              child: Center(
                child: Card(
                  elevation: 6,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.deepPurple),
                        ),
                        const SizedBox(width: 20),
                        Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'AI sedang berpikir...',
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Menyempurnakan kalimat pilihanmu',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        )
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }
}
