# Novel Editor (Flutter + GetX)

Komponen text editor untuk novel: tag character/object/place, insert/replace
di cursor (untuk AI agent), dropdown mention yang menempel di caret,
undo/redo, bold/italic, auto smart-quotes, dan quick-action bar yang scalable.

## Struktur

- `models.dart` — `TaggableEntity`, `TagSpan`
- `novel_editing_controller.dart` — inti editor (highlight, insert/replace, undo/redo, quotes)
- `entity_repository.dart` — interface DB, gampang diganti Hive/Isar/SQLite/API
- `novel_editor_controller.dart` — GetX controller: dropdown mention + hook AI agent
- `novel_editor_field.dart` — widget UI (caret-anchored dropdown + quick action bar)
- `quick_actions.dart` — model `QuickAction` + array default tombol
- `example_usage.dart` — contoh pakai lengkap

## Fitur baru & catatan implementasi

### 1. Dropdown mention menempel di caret
Pakai `TextPainter.getOffsetForCaret` untuk menghitung posisi caret secara
manual (font, style, dan `maxWidth` field harus sama persis dengan yang
dipakai TextPainter — sudah diatur lewat konstanta `_kContentPadding`),
lalu `CompositedTransformFollower` + `OverlayEntry` untuk menampilkan
dropdown tepat di bawah baris cursor. Ini "best-effort": akurat untuk
kasus umum, tapi kalau kamu mengubah `contentPadding`/font di luar
komponen ini, sesuaikan juga konstanta terkait di `novel_editor_field.dart`.

### 2. Undo / Redo
Ketikan huruf-demi-huruf digabung jadi satu langkah undo (debounce 600ms),
sementara perubahan besar (insert tag, hasil AI, wrap bold/italic, paste)
langsung jadi satu langkah undo tersendiri. History juga menyimpan salinan
tag, jadi undo/redo mengembalikan highlight tag dengan benar juga.

### 3. Bold `**teks**` / Italic `_teks_`
Sengaja pakai syntax markdown-lite dengan **marker tetap terlihat** di teks
(bukan disembunyikan seperti WYSIWYG penuh), supaya perhitungan posisi
cursor tetap sederhana dan ringan. Marker ditampilkan redup (opacity 35%)
untuk membedakan dari isi.

### 4. Auto smart-quotes
Ketik `"` → otomatis jadi pasangan `“”` dengan cursor di tengah. Ketik `'`
→ terdeteksi otomatis apakah itu apostrof (misal "don't") atau pembuka
kutip tunggal `‘’`, berdasarkan karakter sebelumnya. Mengetik lagi tepat di
depan tanda penutup yang sudah ada akan melompatinya, bukan menyisipkan
pasangan baru.

### 5. Quick-action bar yang scalable (array-based)
```dart
final quickActions = [
  ...defaultNovelQuickActions,
  QuickAction(
    label: 'Tab paragraf',
    icon: Icons.keyboard_tab,
    onPressed: (c) => c.insertOrReplace('\t'),
  ),
];

NovelEditorField(controller: controller, quickActions: quickActions);
```
Tambah/kurangi/urutkan tombol cukup lewat array `List<QuickAction>` — tidak
perlu menyentuh widget `NovelEditorField` sama sekali. Default sudah
termasuk: Undo, Redo, Bold, Italic, Kutip dialog, Em dash (—), Pisah
adegan (`---`), Elipsis (…).

## Catatan skalabilitas untuk produksi

`buildTextSpan` (gabungan highlight tag + bold + italic) berjalan
O(panjang teks) setiap rebuild. Untuk novel yang sangat panjang, **jangan**
taruh seluruh novel dalam satu buffer teks raksasa — pecah per bab/scene,
masing-masing dengan `NovelEditingController` sendiri. Ini juga lebih baik
untuk UX (autosave per bab, load lebih cepat) dan untuk manajemen memori.
