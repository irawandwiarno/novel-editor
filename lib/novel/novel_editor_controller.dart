import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/repositories/entity_repository.dart';
import '../data/model/models.dart';
import 'novel_editing_controller.dart';

/// Controller GetX yang mengatur:
/// - Deteksi trigger '#' untuk memunculkan dropdown mention.
/// - Search entity ke [EntityRepository] dengan debounce.
/// - Jembatan ke AI agent: capture selection yang diblok user, kirim ke
///   fungsi eksternal, lalu terapkan hasilnya kembali ke editor.
///
/// Controller ini TIDAK tahu-menahu bagaimana AI agent dipanggil (network,
/// model lokal, dsb) — itu tanggung jawab layer lain, dioper lewat callback
/// di [requestAIEdit]. Ini menjaga single responsibility & memudahkan test.
class NovelEditorController extends GetxController {
  final EntityRepository repository;
  late final NovelEditingController textController;
  final FocusNode focusNode = FocusNode();

  NovelEditorController({required this.repository, String? initialText}) {
    textController = NovelEditingController(text: initialText);
  }

  final RxBool showSuggestions = false.obs;
  final RxList<TaggableEntity> suggestions = <TaggableEntity>[].obs;
  final RxString _query = ''.obs;

  int? _triggerStart;

  @override
  void onInit() {
    super.onInit();
    textController.addListener(_onTextChanged);
    debounce(_query, _searchEntities, time: const Duration(milliseconds: 200));
  }

  void _onTextChanged() {
    final text = textController.text;
    final cursor = textController.selection.baseOffset;
    if (cursor < 0 || cursor > text.length) {
      _closeSuggestions();
      return;
    }

    // Cari trigger '#' terdekat ke belakang dari cursor tanpa terputus
    // oleh spasi/baris baru.
    int i = cursor - 1;
    while (i >= 0 && text[i] != '#' && text[i] != ' ' && text[i] != '\n') {
      i--;
    }

    if (i >= 0 && text[i] == '#') {
      _triggerStart = i;
      final query = text.substring(i + 1, cursor);
      showSuggestions.value = true;
      _query.value = query;
    } else {
      _closeSuggestions();
    }
  }

  Future<void> _searchEntities(String query) async {
    if (!showSuggestions.value) return;
    suggestions.value = await repository.search(query);
  }

  void _closeSuggestions() {
    if (showSuggestions.value) showSuggestions.value = false;
    suggestions.clear();
    _triggerStart = null;
  }

  /// Dipanggil saat user memilih salah satu item di dropdown mention.
  void selectEntity(TaggableEntity entity) {
    if (_triggerStart == null) return;
    final cursor = textController.selection.baseOffset;
    textController.insertEntityTag(
      entity: entity,
      triggerStart: _triggerStart!,
      queryEnd: cursor,
    );
    _closeSuggestions();
    focusNode.requestFocus();
  }

  /// Dipanggil dari UI (misal tombol "Minta AI edit bagian ini").
  /// [onAIProcess] menerima teks yang sedang diblok user dan harus
  /// mengembalikan teks hasil edit AI agent.
  Future<void> requestAIEdit({
    required Future<String> Function(String selectedText) onAIProcess,
  }) async {
    final sel = textController.selection;
    if (!sel.isValid || sel.isCollapsed) {
      Get.snackbar('Info', 'Blok teks terlebih dahulu untuk diedit AI');
      return;
    }
    // Capture selection SEBELUM proses async, karena selection bisa
    // berubah selama menunggu respons AI agent.
    final capturedSelection = sel;
    final selectedText = textController.text.substring(sel.start, sel.end);

    final result = await onAIProcess(selectedText);
    textController.applyAIEdit(result, selectionToReplace: capturedSelection);
  }

  @override
  void onClose() {
    textController.removeListener(_onTextChanged);
    textController.dispose();
    focusNode.dispose();
    super.onClose();
  }
}
