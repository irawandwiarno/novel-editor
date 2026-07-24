import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/detail_book_controller.dart';
import '../../editor_page/view/editor_page.dart';
import '../../editor_page/bindings/editor_page_binding.dart';
import '../../../data/model/models.dart';

/// Halaman detail buku novel dengan 2 bagian utama:
/// 1. Bagian atas: Detail data buku (cover, judul, sinopsis, penulis)
/// 2. Bagian bawah: Outline cerita dalam bentuk tree terstruktur (Arc -> Bab -> Adegan).
class DetailBookPage extends GetView<DetailBookController> {
  const DetailBookPage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final book = controller.book;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: Text(
          'Detail Buku & Outline',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        backgroundColor: theme.colorScheme.surfaceContainer,
        elevation: 0,
        scrolledUnderElevation: 1,
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.outlineNodes.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }

        return Column(
          children: [
            // Section Atas: Detail Buku (Metadata)
            _buildBookDetailsSection(context, book),
            
            const Divider(height: 1, thickness: 1),
            
            // Section Bawah: Outline & Struktur Alur Cerita
            Expanded(
              child: _buildOutlineSection(context),
            ),
          ],
        );
      }),
    );
  }

  /// Membangun visualisasi panel detail buku di atas (Cover 9:16 + Metadata)
  Widget _buildBookDetailsSection(BuildContext context, Book book) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16.0),
      color: theme.colorScheme.surfaceContainerLow,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Gambar Cover (9:16 Aspect Ratio)
          Card(
            elevation: 3,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                width: 90,
                height: 160,
                child: Image.network(
                  book.coverUrl ?? '',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    color: theme.colorScheme.surfaceContainerHighest,
                    child: Icon(
                      Icons.book_rounded,
                      size: 32,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 16),
          // Metadata Buku (Judul, Penulis, Sinopsis)
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.title,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                    height: 1.2,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Oleh: ${book.author ?? "Anonim"}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  book.synopsis ?? '',
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Membangun panel struktur alur cerita
  Widget _buildOutlineSection(BuildContext context) {
    final theme = Theme.of(context);
    
    // Dapatkan data node teratas (Arc) dan bab-bab yang tidak memiliki parent
    final arcs = controller.outlineNodes
        .where((n) => n.parentId == null && n.type == OutlineNodeType.arc)
        .toList();
    final rootChapters = controller.outlineNodes
        .where((n) => n.parentId == null && n.type == OutlineNodeType.chapter)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header Section
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Daftar Alur Cerita (Outline)',
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Arc -> Bab -> Adegan (AI-Friendly Folder Tree)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => _showAddNodeDialog(context, null, OutlineNodeType.arc),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
                label: const Text('Arc Baru'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: theme.colorScheme.primaryContainer,
                  foregroundColor: theme.colorScheme.onPrimaryContainer,
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              ),
            ],
          ),
        ),
        
        // Daftar outline
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            physics: const BouncingScrollPhysics(),
            children: [
              ...arcs.map((arc) => _buildArcNode(context, arc)),
              ...rootChapters.map((ch) => _buildChapterNode(context, ch, indent: 0)),
              
              if (arcs.isEmpty && rootChapters.isEmpty)
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.schema_outlined,
                          size: 48,
                          color: theme.colorScheme.onSurfaceVariant.withOpacity(0.4),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Outline buku ini masih kosong.',
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Buat bagian/Arc pertamamu untuk mulai merancang plot.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  /// Membangun tile untuk Arc (Level 1)
  Widget _buildArcNode(BuildContext context, OutlineNode arc) {
    final theme = Theme.of(context);
    final chapters = controller.outlineNodes
        .where((n) => n.parentId == arc.id && n.type == OutlineNodeType.chapter)
        .toList();

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant.withOpacity(0.35)),
      ),
      child: ExpansionTile(
        key: PageStorageKey('arc_${arc.id}'),
        leading: Icon(Icons.folder_open_rounded, color: theme.colorScheme.primary, size: 24),
        title: Text(
          arc.title,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: theme.colorScheme.onSurface,
          ),
        ),
        subtitle: arc.summary != null && arc.summary!.isNotEmpty
            ? Text(
                arc.summary!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
                ),
              )
            : null,
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.add_box_outlined, size: 20),
              tooltip: 'Tambah Bab',
              onPressed: () => _showAddNodeDialog(context, arc.id, OutlineNodeType.chapter),
            ),
            _buildNodePopupMenu(context, arc),
          ],
        ),
        children: chapters.map((ch) => _buildChapterNode(context, ch, indent: 16)).toList(),
      ),
    );
  }

  /// Membangun tile untuk Bab (Level 2)
  Widget _buildChapterNode(BuildContext context, OutlineNode chapter, {required double indent}) {
    final theme = Theme.of(context);
    final scenes = controller.outlineNodes
        .where((n) => n.parentId == chapter.id && n.type == OutlineNodeType.scene)
        .toList();

    return Padding(
      padding: EdgeInsets.only(left: indent),
      child: Card(
        margin: const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
        elevation: 0,
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.2),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: BorderSide(color: theme.colorScheme.outlineVariant.withOpacity(0.2)),
        ),
        child: ExpansionTile(
          key: PageStorageKey('ch_${chapter.id}'),
          leading: Icon(Icons.article_outlined, color: theme.colorScheme.secondary, size: 20),
          title: Text(
            chapter.title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
          subtitle: chapter.summary != null && chapter.summary!.isNotEmpty
              ? Text(
                  chapter.summary!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
                  ),
                )
              : null,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.note_add_outlined, size: 18),
                tooltip: 'Tambah Adegan',
                onPressed: () => _showAddNodeDialog(context, chapter.id, OutlineNodeType.scene),
              ),
              _buildNodePopupMenu(context, chapter),
            ],
          ),
          children: scenes.map((scene) => _buildSceneNode(context, scene, indent: indent + 16)).toList(),
        ),
      ),
    );
  }

  /// Membangun tile untuk Adegan (Level 3 - Daun Outline)
  Widget _buildSceneNode(BuildContext context, OutlineNode scene, {required double indent}) {
    final theme = Theme.of(context);

    // Warna status naskah
    Color statusColor = Colors.grey;
    if (scene.status == 'completed') {
      statusColor = Colors.green.shade700;
    } else if (scene.status == 'in_progress') {
      statusColor = Colors.orange.shade700;
    }

    return Padding(
      padding: EdgeInsets.only(left: indent),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2, horizontal: 8),
        decoration: BoxDecoration(
          color: theme.colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: theme.colorScheme.outlineVariant.withOpacity(0.15)),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          leading: Icon(Icons.edit_note_rounded, color: theme.colorScheme.tertiary, size: 22),
          title: Text(
            scene.title,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
              color: theme.colorScheme.onSurface,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (scene.summary != null && scene.summary!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  scene.summary!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant.withOpacity(0.7),
                    fontSize: 11,
                  ),
                ),
              ],
              const SizedBox(height: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  scene.status.replaceAll('_', ' ').toUpperCase(),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.bold,
                    fontSize: 8.5,
                  ),
                ),
              ),
            ],
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Tombol untuk langsung mengedit naskah scene
              IconButton(
                icon: const Icon(Icons.edit_document, size: 18),
                tooltip: 'Edit Naskah',
                color: theme.colorScheme.primary,
                onPressed: () {
                  Get.to(
                    () => const EditorPage(),
                    binding: EditorPageBinding(),
                    arguments: scene,
                  );
                },
              ),
              _buildNodePopupMenu(context, scene),
            ],
          ),
        ),
      ),
    );
  }

  /// Membangun tombol popup menu di sebelah kanan tile
  Widget _buildNodePopupMenu(BuildContext context, OutlineNode node) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert_rounded, size: 18),
      padding: EdgeInsets.zero,
      onSelected: (val) {
        if (val == 'edit') {
          _showEditNodeDialog(context, node);
        } else if (val == 'delete') {
          _confirmDeleteNode(context, node);
        }
      },
      itemBuilder: (context) => [
        const PopupMenuItem(
          value: 'edit',
          child: Row(
            children: [
              Icon(Icons.edit_rounded, size: 18),
              SizedBox(width: 8),
              Text('Edit Info & Sinopsis'),
            ],
          ),
        ),
        const PopupMenuItem(
          value: 'delete',
          child: Row(
            children: [
              Icon(Icons.delete_forever_rounded, color: Colors.red, size: 18),
              SizedBox(width: 8),
              Text('Hapus Bagian'),
            ],
          ),
        ),
      ],
    );
  }

  /// Menampilkan dialog input penambahan node outline (Arc, Chapter, Scene)
  void _showAddNodeDialog(BuildContext context, String? parentId, OutlineNodeType type) {
    final theme = Theme.of(context);
    final titleController = TextEditingController();
    final summaryController = TextEditingController();
    
    String label = type == OutlineNodeType.arc 
        ? 'Arc/Bagian' 
        : (type == OutlineNodeType.chapter ? 'Bab' : 'Adegan/Scene');

    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Buat $label Baru',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Judul $label',
                hintText: type == OutlineNodeType.arc 
                    ? 'Misal: Bagian II: Konflik Meningkat' 
                    : (type == OutlineNodeType.chapter ? 'Misal: Bab 3: Pengkhianatan Kael' : 'Misal: Adegan 1: Menembus Batas'),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: summaryController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Sinopsis Singkat untuk AI',
                hintText: 'Ringkasan plot agar AI agent memahami tujuan bagian ini...',
                alignLabelWithHint: true,
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final title = titleController.text.trim();
              if (title.isEmpty) {
                Get.snackbar('Input Salah', 'Judul tidak boleh kosong!');
                return;
              }
              Get.back();
              controller.addOutlineNode(
                title: title,
                type: type,
                parentId: parentId,
                summary: summaryController.text.trim(),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
            ),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
  }

  /// Menampilkan dialog edit node outline
  void _showEditNodeDialog(BuildContext context, OutlineNode node) {
    final theme = Theme.of(context);
    final titleController = TextEditingController(text: node.title);
    final summaryController = TextEditingController(text: node.summary);
    final rxStatus = node.status.obs;

    Get.dialog(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          'Edit Detail Outline',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(
                labelText: 'Judul',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: summaryController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Sinopsis untuk AI',
                border: OutlineInputBorder(),
              ),
            ),
            if (node.type == OutlineNodeType.scene) ...[
              const SizedBox(height: 16),
              Text(
                'Status Adegan:',
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Obx(() => DropdownButtonFormField<String>(
                    value: rxStatus.value,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 12),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'draft', child: Text('Draf (Belum Selesai)')),
                      DropdownMenuItem(value: 'in_progress', child: Text('Dalam Proses')),
                      DropdownMenuItem(value: 'completed', child: Text('Selesai ditulis')),
                    ],
                    onChanged: (val) {
                      if (val != null) rxStatus.value = val;
                    },
                  )),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              final title = titleController.text.trim();
              if (title.isEmpty) return;
              Get.back();
              final updated = node.copyWith(
                title: title,
                summary: summaryController.text.trim(),
                status: rxStatus.value,
              );
              controller.updateNode(updated);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: theme.colorScheme.primary,
              foregroundColor: theme.colorScheme.onPrimary,
            ),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  /// Menampilkan dialog konfirmasi penghapusan node outline
  void _confirmDeleteNode(BuildContext context, OutlineNode node) {
    Get.dialog(
      AlertDialog(
        title: const Text('Hapus Bagian?'),
        content: Text(
          'Apakah Anda yakin ingin menghapus "${node.title}"? Menghapus bagian ini juga akan menghapus semua bab dan adegan di bawahnya secara permanen.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Get.back();
              controller.deleteNode(node.id);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus Permanen'),
          ),
        ],
      ),
    );
  }
}
