import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/repositories/entity_repository.dart';
import '../data/model/models.dart';
import 'novel_editor_controller.dart';
import 'novel_editor_field.dart';
import 'quick_actions.dart';

/// Contoh penggunaan lengkap: repository, controller, quick actions custom,
/// dan tombol untuk memicu AI agent mengedit teks yang diblok user.
class NovelEditorPage extends StatelessWidget {
  const NovelEditorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = InMemoryEntityRepository([
      const Character(id: '1', name: 'Aria', subtitle: 'Protagonis', age: 19, gender: 'Perempuan', role: 'Protagonis'),
      const Character(id: '2', name: 'Kael', subtitle: 'Rival utama', age: 21, gender: 'Laki-laki', role: 'Antagonis'),
      const ObjectEntity(id: '3', name: 'Pedang Naga', subtitle: 'Senjata legendaris', category: 'Senjata'),
      const Place(id: '4', name: 'Kota Elandria', subtitle: 'Ibu kota kerajaan', location: 'Pusat Kerajaan'),
    ]);

    final controller = Get.put(NovelEditorController(repository: repo));

    // Contoh kustomisasi quick action: ambil default lalu tambah satu
    // tombol khusus di akhir array. Karena bar-nya dibangun dari array,
    // ini tidak perlu ubah widget sama sekali.
    final quickActions = [
      ...defaultNovelQuickActions,
      QuickAction(
        label: 'Tab paragraf',
        icon: Icons.keyboard_tab,
        onPressed: (c) => c.insertOrReplace('\t'),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Editor Novel'),
        actions: [
          ListenableBuilder(
            listenable: controller.textController,
            builder: (context, _) => IconButton(
              icon: const Icon(Icons.undo),
              onPressed: controller.textController.canUndo ? controller.textController.undo : null,
            ),
          ),
          ListenableBuilder(
            listenable: controller.textController,
            builder: (context, _) => IconButton(
              icon: const Icon(Icons.redo),
              onPressed: controller.textController.canRedo ? controller.textController.redo : null,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            tooltip: 'Minta AI edit bagian yang diblok',
            onPressed: () {
              controller.requestAIEdit(
                onAIProcess: (selectedText) async {
                  // TODO: ganti dengan pemanggilan AI agent yang sesungguhnya.
                  await Future.delayed(const Duration(seconds: 1));
                  return selectedText.toUpperCase(); // contoh dummy
                },
              );
            },
          ),
        ],
      ),
      // resizeToAvoidBottomInset default true -> body menyusut saat
      // keyboard muncul, sehingga quick-action bar otomatis duduk tepat
      // di atas keyboard.
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: NovelEditorField(controller: controller, quickActions: quickActions),
      ),
    );
  }
}
