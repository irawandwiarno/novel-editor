import 'package:flutter/material.dart';

import 'novel_editing_controller.dart';

/// Definisi satu quick-action button di toolbar atas keyboard.
///
/// Didesain sebagai array supaya scalable: menambah/mengurangi/mengubah
/// urutan tombol cukup dengan mengubah List<QuickAction>, tanpa menyentuh
/// widget UI-nya sama sekali (lihat [NovelQuickActionBar]).
class QuickAction {
  final String label; // tooltip / accessibility label
  final IconData? icon;
  final String? displayText; // dipakai kalau tombolnya berupa simbol/teks, mis. "—" atau "---"
  final void Function(NovelEditingController controller) onPressed;

  QuickAction({
    required this.label,
    this.icon,
    this.displayText,
    required this.onPressed,
  }) : assert(icon != null || displayText != null,
            'QuickAction butuh salah satu dari icon atau displayText');
}

/// Daftar default quick action untuk penulisan novel. Bisa dipakai apa
/// adanya, atau di-copy & dimodifikasi, atau diganti total dengan array
/// custom milikmu sendiri lewat parameter `quickActions` di NovelEditorField.
List<QuickAction> get defaultNovelQuickActions => [
      QuickAction(
        label: 'Undo',
        icon: Icons.undo,
        onPressed: (c) => c.undo(),
      ),
      QuickAction(
        label: 'Redo',
        icon: Icons.redo,
        onPressed: (c) => c.redo(),
      ),
      QuickAction(
        label: 'Tebal (**teks**)',
        icon: Icons.format_bold,
        onPressed: (c) => c.toggleBold(),
      ),
      QuickAction(
        label: 'Miring (_teks_)',
        icon: Icons.format_italic,
        onPressed: (c) => c.toggleItalic(),
      ),
      QuickAction(
        label: 'Kutip dialog',
        icon: Icons.format_quote,
        onPressed: (c) => c.insertPairAtCursor('“', '”'),
      ),
      QuickAction(
        label: 'Em dash (—)',
        displayText: '—',
        onPressed: (c) => c.insertOrReplace('—'),
      ),
      QuickAction(
        label: 'Pisah adegan (---)',
        displayText: '---',
        onPressed: (c) => c.insertSceneBreak(),
      ),
      QuickAction(
        label: 'Elipsis (…)',
        displayText: '…',
        onPressed: (c) => c.insertOrReplace('…'),
      ),
    ];
