import 'dart:async';
import 'package:flutter/material.dart';
import '../data/model/models.dart';

/// TextEditingController khusus editor novel.
///
/// Fitur:
/// - Highlight tag character/object/place (lewat [TagSpan], offset-based,
///   teks tetap plain string agar ringan & portable).
/// - Highlight markdown-lite: **tebal** dan _miring_ (marker tetap terlihat
///   di teks, cuma diberi style, supaya cursor math tetap sederhana —
///   tidak perlu "hide markup" ala WYSIWYG yang berat).
/// - Auto-pair tanda kutip pintar: '"' -> “” dan "'" -> ‘’ atau apostrof ’
///   tergantung konteks, mengetik lagi di depan tanda penutup akan
///   melompatinya (bukan menyisipkan pasangan baru).
/// - Undo/redo dengan history yang di-debounce (ketikan huruf demi huruf
///   digabung jadi satu langkah undo; perubahan besar seperti insert tag,
///   paste, atau hasil AI langsung jadi satu langkah undo tersendiri).
/// - insertOrReplace sebagai satu pintu masuk untuk insert di cursor,
///   replace selection, maupun replace hasil AI agent.
class NovelEditingController extends TextEditingController {
  final List<TagSpan> _tags = [];
  List<TagSpan> get tags => List.unmodifiable(_tags);

  final Color characterColor;
  final Color objectColor;
  final Color placeColor;

  String _previousText = '';

  // --- Undo / Redo ---
  final List<_HistoryEntry> _undoStack = [];
  final List<_HistoryEntry> _redoStack = [];
  Timer? _debounceTimer;
  TextEditingValue? _lastCommitted;
  bool _isApplyingHistory = false;
  static const _debounceDuration = Duration(milliseconds: 600);

  bool get canUndo => _undoStack.isNotEmpty;
  bool get canRedo => _redoStack.isNotEmpty;

  NovelEditingController({
    super.text,
    this.characterColor = const Color(0xFF3B82F6),
    this.objectColor = const Color(0xFFF59E0B),
    this.placeColor = const Color(0xFF10B981),
  }) {
    _previousText = text;
    _lastCommitted = value;
    addListener(_handleTextChange);
  }

  // ---------------------------------------------------------------------
  // Core change handling
  // ---------------------------------------------------------------------

  void _handleTextChange() {
    // Saat sedang menerapkan undo/redo, cukup sinkronkan _previousText dan
    // jangan proses apa pun lagi (tag & history sudah ditangani manual).
    if (_isApplyingHistory) {
      _previousText = text;
      return;
    }
    if (text == _previousText) return;

    final oldText = _previousText;
    final newText = text;

    // Coba tangani sebagai auto-pair tanda kutip. Kalau iya, fungsi ini
    // akan men-set `value` sendiri, yang secara sinkron memicu ulang
    // listener ini (rekursif) untuk memproses hasil akhirnya (adjust tag +
    // history) sebagai satu perubahan utuh. Jadi di sini cukup return.
    if (_tryHandleQuotePairing(oldText, newText)) return;

    _adjustTagsOnTextChange(oldText, newText);
    _previousText = newText;
    _trackHistory();
  }

  /// Menyesuaikan offset [_tags] berdasarkan diff sederhana (common
  /// prefix/suffix) antara teks lama dan baru. Tag yang bagian teksnya
  /// tersentuh edit (sebagian maupun penuh) langsung di-drop karena sudah
  /// tidak valid; tag yang seluruhnya berada setelah area edit digeser
  /// sebesar delta panjang teks.
  void _adjustTagsOnTextChange(String oldText, String newText) {
    int start = 0;
    final minLen = oldText.length < newText.length ? oldText.length : newText.length;
    while (start < minLen && oldText[start] == newText[start]) {
      start++;
    }

    int oldEnd = oldText.length;
    int newEnd = newText.length;
    while (oldEnd > start && newEnd > start && oldText[oldEnd - 1] == newText[newEnd - 1]) {
      oldEnd--;
      newEnd--;
    }

    final delta = (newEnd - start) - (oldEnd - start);

    _tags.removeWhere((tag) => tag.start < oldEnd && tag.end > start);
    for (final tag in _tags) {
      if (tag.start >= oldEnd) {
        tag.start += delta;
        tag.end += delta;
      }
    }
  }

  // ---------------------------------------------------------------------
  // Auto-pair tanda kutip pintar ("smart quotes")
  // ---------------------------------------------------------------------

  bool _tryHandleQuotePairing(String oldText, String newText) {
    if (newText.length != oldText.length + 1) return false;
    final cursor = selection.baseOffset;
    if (cursor <= 0 || cursor > newText.length) return false;

    final insertedChar = newText[cursor - 1];
    if (insertedChar != '"' && insertedChar != "'") return false;

    final prefix = newText.substring(0, cursor - 1);
    final suffix = newText.substring(cursor);
    if (prefix + suffix != oldText) return false; // bukan single-char insert biasa

    const openDouble = '\u201C', closeDouble = '\u201D'; // “ ”
    const openSingle = '\u2018', closeSingle = '\u2019'; // ‘ ’

    String resultText;
    int newCursorOffset;

    if (insertedChar == '"') {
      if (suffix.startsWith(closeDouble)) {
        // Cursor sudah tepat sebelum tanda penutup yang ada -> lompati saja.
        resultText = oldText;
        newCursorOffset = cursor;
      } else {
        resultText = '$prefix$openDouble$closeDouble$suffix';
        newCursorOffset = prefix.length + 1;
      }
    } else {
      final precedingChar = prefix.isNotEmpty ? prefix[prefix.length - 1] : '';
      final looksLikeApostrophe = RegExp(r'[A-Za-z0-9]').hasMatch(precedingChar);

      if (looksLikeApostrophe) {
        // Contoh: "don" + "'" -> apostrof biasa, bukan pasangan kutip.
        resultText = '$prefix$closeSingle$suffix';
        newCursorOffset = prefix.length + 1;
      } else if (suffix.startsWith(closeSingle)) {
        resultText = oldText;
        newCursorOffset = cursor;
      } else {
        resultText = '$prefix$openSingle$closeSingle$suffix';
        newCursorOffset = prefix.length + 1;
      }
    }

    value = value.copyWith(
      text: resultText,
      selection: TextSelection.collapsed(offset: newCursorOffset),
      composing: TextRange.empty,
    );
    return true;
  }

  // ---------------------------------------------------------------------
  // Undo / Redo
  // ---------------------------------------------------------------------

  void _trackHistory() {
    _lastCommitted ??= value;
    final diffLength = (text.length - _lastCommitted!.text.length).abs();
    _debounceTimer?.cancel();

    if (diffLength > 1) {
      // Perubahan besar (paste, insert tag, hasil AI, wrap bold/italic,
      // hapus blok teks) -> langsung commit jadi satu langkah undo.
      _commitHistory();
    } else {
      // Ketik huruf demi huruf -> tunggu jeda supaya undo tidak per-karakter.
      _debounceTimer = Timer(_debounceDuration, _commitHistory);
    }
  }

  void _commitHistory() {
    if (_lastCommitted == null || _lastCommitted!.text == text) return;
    _undoStack.add(_HistoryEntry(_lastCommitted!, _cloneTags()));
    _redoStack.clear();
    _lastCommitted = value;
    // Beri tahu listener (mis. tombol undo/redo di UI) bahwa canUndo/canRedo
    // mungkin berubah, walau value teks sendiri tidak berubah di titik ini.
    notifyListeners();
  }

  List<TagSpan> _cloneTags() => _tags.map((t) => t.copyWith()).toList();

  void undo() {
    _debounceTimer?.cancel();
    _commitHistory(); // pastikan state saat ini ke-commit dulu supaya bisa di-redo
    if (_undoStack.isEmpty) return;
    final entry = _undoStack.removeLast();
    _redoStack.add(_HistoryEntry(value, _cloneTags()));
    _applyHistoryEntry(entry);
    notifyListeners();
  }

  void redo() {
    if (_redoStack.isEmpty) return;
    final entry = _redoStack.removeLast();
    _undoStack.add(_HistoryEntry(value, _cloneTags()));
    _applyHistoryEntry(entry);
    notifyListeners();
  }

  void _applyHistoryEntry(_HistoryEntry entry) {
    _isApplyingHistory = true;
    _tags
      ..clear()
      ..addAll(entry.tags);
    value = entry.value;
    _isApplyingHistory = false;
    _lastCommitted = entry.value;
  }

  // ---------------------------------------------------------------------
  // Rendering: gabungan tag highlight + bold + italic
  // ---------------------------------------------------------------------

  @override
  TextSpan buildTextSpan({
    required BuildContext context,
    TextStyle? style,
    required bool withComposing,
  }) {
    final length = text.length;
    if (length == 0) return TextSpan(style: style, text: text);

    final boldMask = List<bool>.filled(length, false);
    final italicMask = List<bool>.filled(length, false);
    final markerMask = List<bool>.filled(length, false);

    void applyMarkerRegex(RegExp regex, List<bool> contentMask) {
      for (final match in regex.allMatches(text)) {
        final contentLen = match.group(1)!.length;
        final markerLen = (match.end - match.start - contentLen) ~/ 2;
        for (int i = match.start; i < match.start + markerLen; i++) {
          markerMask[i] = true;
        }
        for (int i = match.end - markerLen; i < match.end; i++) {
          markerMask[i] = true;
        }
        for (int i = match.start + markerLen; i < match.end - markerLen; i++) {
          contentMask[i] = true;
        }
      }
    }

    applyMarkerRegex(RegExp(r'\*\*(.+?)\*\*', dotAll: true), boldMask);
    applyMarkerRegex(RegExp(r'_(.+?)_', dotAll: true), italicMask);

    // Tag tidak saling overlap by design, jadi lookup per-karakter aman.
    final tagAt = List<TagSpan?>.filled(length, null);
    for (final tag in _tags) {
      final s = tag.start.clamp(0, length);
      final e = tag.end.clamp(0, length);
      for (int i = s; i < e; i++) {
        tagAt[i] = tag;
      }
    }

    TextStyle styleFor(int i) {
      final tag = tagAt[i];
      return (style ?? const TextStyle()).copyWith(
        fontWeight: boldMask[i] ? FontWeight.w700 : null,
        fontStyle: italicMask[i] ? FontStyle.italic : null,
        color: tag != null
            ? _colorForType(tag.type)
            : (markerMask[i] ? (style?.color ?? Colors.black87).withOpacity(0.35) : null),
        backgroundColor: tag != null ? _colorForType(tag.type).withOpacity(0.12) : null,
      );
    }

    bool sameStyle(int a, int b) =>
        boldMask[a] == boldMask[b] &&
        italicMask[a] == italicMask[b] &&
        markerMask[a] == markerMask[b] &&
        tagAt[a]?.entityId == tagAt[b]?.entityId;

    final children = <InlineSpan>[];
    int segmentStart = 0;
    for (int i = 1; i <= length; i++) {
      if (i == length || !sameStyle(i - 1, i)) {
        children.add(TextSpan(text: text.substring(segmentStart, i), style: styleFor(segmentStart)));
        segmentStart = i;
      }
    }

    return TextSpan(style: style, children: children);
  }

  Color _colorForType(EntityType type) {
    switch (type) {
      case EntityType.character:
        return characterColor;
      case EntityType.object:
        return objectColor;
      case EntityType.place:
        return placeColor;
    }
  }

  // ---------------------------------------------------------------------
  // Mutasi teks: insert / replace / tag / AI edit / quick actions
  // ---------------------------------------------------------------------

  /// Insert [newText] di posisi cursor saat ini, atau replace teks yang
  /// sedang diblok (selection) jika ada. Satu-satunya jalur mutasi yang
  /// dipakai fitur tag, quick action, maupun AI agent.
  void insertOrReplace(String newText, {TextSelection? targetSelection}) {
    final sel = targetSelection ?? selection;
    final start = sel.start < 0 ? text.length : sel.start;
    final end = sel.end < 0 ? text.length : sel.end;

    final before = text.substring(0, start);
    final after = text.substring(end);
    final updated = before + newText + after;

    value = value.copyWith(
      text: updated,
      selection: TextSelection.collapsed(offset: start + newText.length),
      composing: TextRange.empty,
    );
  }

  /// Dipanggil ketika hasil dari AI agent siap menggantikan teks yang
  /// diblok user. [selectionToReplace] wajib berupa selection yang
  /// di-capture SEBELUM request ke AI agent dikirim (selection user bisa
  /// berubah selama proses async berjalan).
  void applyAIEdit(String replacementText, {required TextSelection selectionToReplace}) {
    insertOrReplace(replacementText, targetSelection: selectionToReplace);
  }

  /// Insert nama entity ke posisi trigger '#' menggantikan '#query' yang
  /// sedang diketik user, lalu mendaftarkan [TagSpan] baru untuk highlight.
  void insertEntityTag({
    required TaggableEntity entity,
    required int triggerStart,
    required int queryEnd,
  }) {
    final before = text.substring(0, triggerStart);
    final after = text.substring(queryEnd);
    final insertedName = entity.name;
    final updated = '$before$insertedName $after';

    value = value.copyWith(
      text: updated,
      selection: TextSelection.collapsed(offset: triggerStart + insertedName.length + 1),
      composing: TextRange.empty,
    );

    _tags.add(TagSpan(
      start: triggerStart,
      end: triggerStart + insertedName.length,
      entityId: entity.id,
      type: entity.type,
    ));
  }

  /// Bungkus selection saat ini dengan [marker] di kedua sisi (dipakai
  /// untuk tebal `**` dan miring `_`). Kalau selection sudah persis
  /// dibungkus marker yang sama, akan di-unwrap (toggle). Kalau tidak ada
  /// selection, marker kosong disisipkan dengan cursor di tengah.
  void toggleWrap(String marker) {
    final sel = selection;
    if (!sel.isValid) return;
    final start = sel.start;
    final end = sel.end;
    final selectedText = text.substring(start, end);
    final markerLen = marker.length;

    final alreadyWrapped = selectedText.length >= markerLen * 2 &&
        selectedText.startsWith(marker) &&
        selectedText.endsWith(marker);

    String updated;
    TextSelection newSelection;

    if (alreadyWrapped) {
      final inner = selectedText.substring(markerLen, selectedText.length - markerLen);
      updated = text.replaceRange(start, end, inner);
      newSelection = TextSelection(baseOffset: start, extentOffset: start + inner.length);
    } else if (start == end) {
      updated = text.replaceRange(start, end, '$marker$marker');
      newSelection = TextSelection.collapsed(offset: start + markerLen);
    } else {
      final wrapped = '$marker$selectedText$marker';
      updated = text.replaceRange(start, end, wrapped);
      newSelection = TextSelection(baseOffset: start, extentOffset: start + wrapped.length);
    }

    value = value.copyWith(text: updated, selection: newSelection, composing: TextRange.empty);
  }

  void toggleBold() => toggleWrap('**');
  void toggleItalic() => toggleWrap('_');

  /// Bungkus selection (atau posisi cursor) dengan pasangan karakter,
  /// dipakai misalnya untuk quick-button kutip dialog “ ”.
  void insertPairAtCursor(String left, String right) {
    final sel = selection;
    final start = sel.start < 0 ? text.length : sel.start;
    final end = sel.end < 0 ? text.length : sel.end;
    final selectedText = text.substring(start, end);
    final updated = text.replaceRange(start, end, '$left$selectedText$right');

    value = value.copyWith(
      text: updated,
      selection: selectedText.isEmpty
          ? TextSelection.collapsed(offset: start + left.length)
          : TextSelection(
              baseOffset: start,
              extentOffset: start + left.length + selectedText.length + right.length,
            ),
      composing: TextRange.empty,
    );
  }

  /// Insert pemisah adegan bergaya manuskrip novel ("---") pada baris baru.
  void insertSceneBreak() {
    final sel = selection;
    final pos = sel.start < 0 ? text.length : sel.start;
    final needsLeadingNewline = pos > 0 && text[pos - 1] != '\n';
    final snippet = '${needsLeadingNewline ? '\n\n' : ''}---\n\n';
    insertOrReplace(snippet);
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }
}

class _HistoryEntry {
  final TextEditingValue value;
  final List<TagSpan> tags;
  _HistoryEntry(this.value, this.tags);
}
