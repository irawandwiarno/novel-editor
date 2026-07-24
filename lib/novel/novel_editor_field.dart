import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../data/model/models.dart';
import 'novel_editor_controller.dart';
import 'novel_editing_controller.dart';
import 'quick_actions.dart';

const EdgeInsets _kContentPadding = EdgeInsets.all(16);

/// Widget editor novel: TextField + dropdown mention yang menempel persis
/// di posisi caret (pakai CompositedTransformFollower + TextPainter untuk
/// hitung posisi caret) + quick-action bar di atas keyboard.
///
/// Catatan performa: buildTextSpan (tag + bold/italic highlight) berjalan
/// O(panjang teks) setiap rebuild. Untuk novel yang sangat panjang,
/// sebaiknya konten dipecah per bab/scene (satu controller per bab) alih-
/// alih satu buffer raksasa, supaya tetap ringan.
class NovelEditorField extends StatefulWidget {
  final NovelEditorController controller;
  final TextStyle? style;

  /// Array quick-action di atas keyboard. Default: [defaultNovelQuickActions].
  /// Scalable: ganti/tambah/kurangi tombol cukup lewat array ini, tanpa
  /// menyentuh widget ini sama sekali.
  final List<QuickAction>? quickActions;

  const NovelEditorField({
    super.key,
    required this.controller,
    this.style,
    this.quickActions,
  });

  @override
  State<NovelEditorField> createState() => _NovelEditorFieldState();
}

class _NovelEditorFieldState extends State<NovelEditorField> {
  final LayerLink _layerLink = LayerLink();
  final GlobalKey _fieldKey = GlobalKey();
  final ScrollController _scrollController = ScrollController();

  OverlayEntry? _mentionOverlayEntry;
  Worker? _showSuggestionsWorker;
  Offset _caretOffset = Offset.zero;

  late final TextStyle _textStyle;

  @override
  void initState() {
    super.initState();
    _textStyle = widget.style ?? const TextStyle(fontSize: 16, height: 1.5, color: Colors.black87);

    widget.controller.textController.addListener(_scheduleCaretUpdate);
    _scrollController.addListener(_scheduleCaretUpdate);

    _showSuggestionsWorker = ever<bool>(widget.controller.showSuggestions, (show) {
      if (show) {
        _scheduleCaretUpdate(insertIfNeeded: true);
      } else {
        _removeMentionOverlay();
      }
    });
  }

  void _scheduleCaretUpdate({bool insertIfNeeded = false}) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _updateCaretPosition(insertIfNeeded: insertIfNeeded));
  }

  void _updateCaretPosition({bool insertIfNeeded = false}) {
    if (!mounted) return;
    final box = _fieldKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null) return;

    final maxWidth = box.size.width - _kContentPadding.horizontal;
    if (maxWidth <= 0) return;

    final tc = widget.controller.textController;
    final cursor = tc.selection.baseOffset.clamp(0, tc.text.length);

    final painter = TextPainter(
      text: TextSpan(text: tc.text.isEmpty ? ' ' : tc.text, style: _textStyle),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: maxWidth);

    final caret = painter.getOffsetForCaret(TextPosition(offset: cursor), Rect.zero);
    final lineHeight = painter.preferredLineHeight;
    final scrollOffset = _scrollController.hasClients ? _scrollController.offset : 0.0;

    _caretOffset = Offset(
      _kContentPadding.left + caret.dx,
      _kContentPadding.top + caret.dy - scrollOffset + lineHeight + 4,
    );

    if (insertIfNeeded && widget.controller.showSuggestions.value) {
      _insertMentionOverlay();
    } else {
      _mentionOverlayEntry?.markNeedsBuild();
    }
  }

  void _insertMentionOverlay() {
    _removeMentionOverlay();
    final overlayState = Overlay.of(context);

    _mentionOverlayEntry = OverlayEntry(
      builder: (context) {
        return CompositedTransformFollower(
          link: _layerLink,
          showWhenUnlinked: false,
          offset: _caretOffset,
          child: Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(8),
              color: Theme.of(context).cardColor,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220, minWidth: 200, maxWidth: 280),
                child: Obx(() {
                  final suggestions = widget.controller.suggestions;
                  if (suggestions.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(12),
                      child: Text('Tidak ada hasil', style: TextStyle(color: Colors.grey)),
                    );
                  }
                  return ListView.builder(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    itemCount: suggestions.length,
                    itemBuilder: (context, index) {
                      final entity = suggestions[index];
                      return ListTile(
                        dense: true,
                        leading: _iconForType(entity.type),
                        title: Text(entity.name),
                        subtitle: entity.subtitle != null ? Text(entity.subtitle!) : null,
                        onTap: () => widget.controller.selectEntity(entity),
                      );
                    },
                  );
                }),
              ),
            ),
          ),
        );
      },
    );

    overlayState.insert(_mentionOverlayEntry!);
  }

  void _removeMentionOverlay() {
    _mentionOverlayEntry?.remove();
    _mentionOverlayEntry = null;
  }

  Widget _iconForType(EntityType type) {
    switch (type) {
      case EntityType.character:
        return const Icon(Icons.person, color: Color(0xFF3B82F6), size: 20);
      case EntityType.object:
        return const Icon(Icons.category, color: Color(0xFFF59E0B), size: 20);
      case EntityType.place:
        return const Icon(Icons.place, color: Color(0xFF10B981), size: 20);
    }
  }

  @override
  void dispose() {
    widget.controller.textController.removeListener(_scheduleCaretUpdate);
    _scrollController.removeListener(_scheduleCaretUpdate);
    _showSuggestionsWorker?.dispose();
    _removeMentionOverlay();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final quickActions = widget.quickActions ?? defaultNovelQuickActions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: CompositedTransformTarget(
            key: _fieldKey,
            link: _layerLink,
            child: TextField(
              controller: widget.controller.textController,
              focusNode: widget.controller.focusNode,
              scrollController: _scrollController,
              maxLines: null,
              expands: true,
              textAlignVertical: TextAlignVertical.top,
              style: _textStyle,
              decoration: const InputDecoration(
                contentPadding: _kContentPadding,
                hintText: 'Mulai menulis novelmu... ketik # untuk tag, ** tebal, _ miring',
                border: InputBorder.none,
              ),
            ),
          ),
        ),
        // Quick action bar: dipasang di bawah Expanded (bukan di dalamnya)
        // supaya selalu duduk tepat di atas keyboard saat Scaffold
        // resize karena keyboard muncul (perilaku default resizeToAvoidBottomInset).
        Container(
          height: 46,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest.withOpacity(0.5),
            border: Border(top: BorderSide(color: Theme.of(context).dividerColor)),
          ),
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            itemCount: quickActions.length,
            separatorBuilder: (_, __) => const SizedBox(width: 4),
            itemBuilder: (context, index) {
              final action = quickActions[index];
              return _QuickActionButton(
                action: action,
                controller: widget.controller.textController,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final QuickAction action;
  final NovelEditingController controller;

  const _QuickActionButton({required this.action, required this.controller});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: action.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => action.onPressed(controller),
          child: SizedBox(
            width: 44,
            child: Center(
              child: action.icon != null
                  ? Icon(action.icon, size: 20)
                  : Text(action.displayText!, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          ),
        ),
      ),
    );
  }
}
