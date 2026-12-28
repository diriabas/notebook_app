import 'dart:convert';
import 'dart:io';
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const appVersion = '1.3.1';
const buildNumber = String.fromEnvironment('BUILD', defaultValue: 'dev');

enum AppThemeKind { light, dark, ocean, forest, glass }

const themeNames = <AppThemeKind, String>{
  AppThemeKind.light: 'Светлая',
  AppThemeKind.dark: 'Тёмная',
  AppThemeKind.ocean: 'Океан',
  AppThemeKind.forest: 'Лес',
  AppThemeKind.glass: 'Стеклянная',
};

const glassGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF2B1055), Color(0xFF7597DE), Color(0xFF1B6CA8)],
);

String two(int v) => v.toString().padLeft(2, '0');

late String imagesDir;

Future<void> initImagesDir() async {
  final base = await getApplicationDocumentsDirectory();
  final d = Directory('${base.path}/note_images');
  if (!await d.exists()) await d.create(recursive: true);
  imagesDir = d.path;
}

File imageFile(String name) => File('$imagesDir/$name');

void deleteImage(String name) {
  try {
    final f = imageFile(name);
    if (f.existsSync()) f.deleteSync();
  } catch (_) {}
}

Widget brokenThumb(double size) => Container(
      width: size,
      height: size,
      color: Colors.black26,
      child: const Icon(Icons.broken_image_outlined),
    );

class SlideTransitionsBuilder extends PageTransitionsBuilder {
  const SlideTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return SlideTransition(
      position: Tween<Offset>(begin: const Offset(1, 0), end: Offset.zero)
          .animate(CurvedAnimation(
              parent: animation, curve: Curves.easeOutCubic)),
      child: child,
    );
  }
}

class AppSettings extends ChangeNotifier {
  AppThemeKind theme = AppThemeKind.light;
  double textScale = 1.0;

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final i = (p.getInt('theme') ?? 0).clamp(0, AppThemeKind.values.length - 1);
    theme = AppThemeKind.values[i];
    textScale = p.getDouble('textScale') ?? 1.0;
    notifyListeners();
  }

  Future<void> setTheme(AppThemeKind t) async {
    theme = t;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setInt('theme', t.index);
  }

  Future<void> setScale(double v) async {
    textScale = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setDouble('textScale', v);
  }
}

ThemeData buildTheme(AppThemeKind k) {
  late Color seed;
  late Brightness b;
  switch (k) {
    case AppThemeKind.light:
      seed = Colors.indigo;
      b = Brightness.light;
      break;
    case AppThemeKind.dark:
      seed = Colors.indigo;
      b = Brightness.dark;
      break;
    case AppThemeKind.ocean:
      seed = Colors.cyan;
      b = Brightness.light;
      break;
    case AppThemeKind.forest:
      seed = Colors.green;
      b = Brightness.dark;
      break;
    case AppThemeKind.glass:
      seed = Colors.deepPurple;
      b = Brightness.dark;
      break;
  }
  final glass = k == AppThemeKind.glass;
  return ThemeData(
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(seedColor: seed, brightness: b),
    scaffoldBackgroundColor: glass ? Colors.transparent : null,
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: SlideTransitionsBuilder(),
      TargetPlatform.iOS: SlideTransitionsBuilder(),
      TargetPlatform.macOS: SlideTransitionsBuilder(),
      TargetPlatform.windows: SlideTransitionsBuilder(),
      TargetPlatform.linux: SlideTransitionsBuilder(),
      TargetPlatform.fuchsia: SlideTransitionsBuilder(),
    }),
    appBarTheme: AppBarTheme(
      backgroundColor: glass ? Colors.transparent : null,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
  );
}

InputDecoration compactDec(BuildContext c, String label, {IconData? icon}) {
  final cs = Theme.of(c).colorScheme;
  OutlineInputBorder border(Color col, double w) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: col, width: w),
      );
  return InputDecoration(
    isDense: true,
    filled: true,
    fillColor: cs.onSurface.withValues(alpha: 0.06),
    labelText: label,
    labelStyle: const TextStyle(fontSize: 13),
    prefixIcon: icon == null ? null : Icon(icon, size: 18),
    prefixIconConstraints: const BoxConstraints(minWidth: 36, minHeight: 36),
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    border: border(cs.outline, 1),
    enabledBorder: border(cs.outline.withValues(alpha: 0.5), 1),
    focusedBorder: border(cs.primary, 1.5),
  );
}

class PageBg extends StatelessWidget {
  final Widget child;
  const PageBg({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).scaffoldBackgroundColor == Colors.transparent;
    if (!glass) return child;
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: glassGradient),
      child: child,
    );
  }
}

class GlassBox extends StatelessWidget {
  final Widget child;
  final bool glass;
  final EdgeInsets margin;
  const GlassBox({
    super.key,
    required this.child,
    required this.glass,
    this.margin = const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
  });

  @override
  Widget build(BuildContext context) {
    if (!glass) return Card(margin: margin, child: child);
    return Padding(
      padding: margin,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class Note {
  String id, title, text, date;
  List<String> images;
  List<Map<String, String>> blocks;

  Note(this.id, this.title, this.text, this.date,
      [List<String>? images, List<Map<String, String>>? blocks])
      : images = images ?? <String>[],
        blocks = blocks ?? _legacyBlocks(text, images ?? const <String>[]);

  static List<Map<String, String>> _legacyBlocks(
          String text, List<String> imgs) =>
      <Map<String, String>>[
        if (text.isNotEmpty) {'t': text},
        for (final n in imgs) {'i': n},
      ];

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'text': text,
        'date': date,
        'images': images,
        'blocks': blocks,
      };

  factory Note.fromJson(Map<String, dynamic> j) => Note(
        j['id'],
        j['title'],
        j['text'],
        j['date'],
        (j['images'] as List?)?.map((e) => e.toString()).toList(),
        (j['blocks'] as List?)
            ?.map((e) => Map<String, String>.from(e as Map))
            .toList(),
      );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await initImagesDir();
  final settings = AppSettings();
  await settings.load();
  runApp(NotebookApp(settings: settings));
}

class NotebookApp extends StatelessWidget {
  final AppSettings settings;
  const NotebookApp({super.key, required this.settings});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final glass = settings.theme == AppThemeKind.glass;
        return MaterialApp(
          title: 'Записная книжка',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(settings.theme),
          builder: (context, child) {
            final media = MediaQuery.of(context);
            final theme = Theme.of(context);
            final dark = theme.brightness == Brightness.dark;
            final iconBrightness = dark ? Brightness.light : Brightness.dark;
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: iconBrightness,
                systemNavigationBarColor:
                    glass ? Colors.transparent : theme.colorScheme.surface,
                systemNavigationBarIconBrightness: iconBrightness,
                systemNavigationBarContrastEnforced: false,
              ),
              child: MediaQuery(
                data: media.copyWith(
                    textScaler: TextScaler.linear(settings.textScale)),
                child: Container(
                  color: glass ? null : theme.colorScheme.surface,
                  decoration:
                      glass ? const BoxDecoration(gradient: glassGradient) : null,
                  child: child,
                ),
              ),
            );
          },
          home: NotesPage(settings: settings),
        );
      },
    );
  }
}

class NotesPage extends StatefulWidget {
  final AppSettings settings;
  const NotesPage({super.key, required this.settings});
  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  static const _key = 'notes';
  List<Note> _notes = [];
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    final list = raw == null ? <dynamic>[] : jsonDecode(raw) as List;
    if (!mounted) return;
    setState(() => _notes =
        list.map((e) => Note.fromJson(e as Map<String, dynamic>)).toList());
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(_notes.map((n) => n.toJson()).toList()));
  }

  Future<void> _openSettings() async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => SettingsPage(settings: widget.settings)));
    await _load();
  }

  Future<void> _edit([Note? note]) async {
    final res = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute(builder: (_) => NoteEditorPage(note: note)),
    );
    if (res == null) return;
    final title = ((res['title'] as String?) ?? '').trim();
    if (title.isEmpty) return;
    final blocks = ((res['blocks'] as List?) ?? const [])
        .map((e) => Map<String, String>.from(e as Map))
        .toList();
    final text = blocks
        .where((b) => b['t'] != null)
        .map((b) => b['t']!)
        .join('\n')
        .trim();
    final images =
        blocks.where((b) => b['i'] != null).map((b) => b['i']!).toList();
    setState(() {
      if (note == null) {
        final now = DateTime.now();
        _notes.insert(
            0,
            Note(
                now.microsecondsSinceEpoch.toString(),
                title,
                text,
                '${now.year}-${two(now.month)}-${two(now.day)} ${two(now.hour)}:${two(now.minute)}',
                images,
                blocks));
      } else {
        note.title = title;
        note.text = text;
        note.images = images;
        note.blocks = blocks;
      }
    });
    await _save();
  }

  Future<void> _delete(Note n) async {
    for (final f in n.images) {
      deleteImage(f);
    }
    setState(() => _notes.remove(n));
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final glass = widget.settings.theme == AppThemeKind.glass;
    final q = _query.toLowerCase();
    final shown = _notes
        .where((n) =>
            n.title.toLowerCase().contains(q) ||
            n.text.toLowerCase().contains(q))
        .toList();
    return PageBg(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Записная книжка', style: TextStyle(fontSize: 18)),
          actions: [
            IconButton(
                icon: const Icon(Icons.settings_outlined),
                tooltip: 'Настройки',
                onPressed: _openSettings),
          ],
        ),
        body: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: TextField(
              style: const TextStyle(fontSize: 14),
              decoration: compactDec(context, 'Поиск', icon: Icons.search),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          Expanded(
            child: shown.isEmpty
                ? const Center(child: Text('Заметок нет'))
                : ListView.builder(
                    itemCount: shown.length,
                    itemBuilder: (_, i) {
                      final n = shown[i];
                      return Dismissible(
                        key: ValueKey(n.id),
                        background: Container(
                          color: Colors.red.shade400,
                          alignment: Alignment.centerRight,
                          padding: const EdgeInsets.only(right: 20),
                          child: const Icon(Icons.delete, color: Colors.white),
                        ),
                        direction: DismissDirection.endToStart,
                        onDismissed: (_) => _delete(n),
                        child: GlassBox(
                          glass: glass,
                          child: ListTile(
                            title: Text(n.title,
                                style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    color: cs.onSurface)),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 2),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(n.date,
                                      style: TextStyle(
                                          fontSize: 11.5,
                                          color: cs.onSurface
                                              .withValues(alpha: 0.7))),
                                  if (n.text.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(n.text,
                                          maxLines: 3,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                              fontSize: 14,
                                              height: 1.3,
                                              fontWeight: FontWeight.w500,
                                              color: cs.onSurface)),
                                    ),
                                  if (n.images.isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Row(children: [
                                        for (final f in n.images.take(3))
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(right: 6),
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: Image.file(
                                                imageFile(f),
                                                width: 56,
                                                height: 56,
                                                fit: BoxFit.cover,
                                                cacheWidth: 168,
                                                errorBuilder: (_, __, ___) =>
                                                    brokenThumb(56),
                                              ),
                                            ),
                                          ),
                                        if (n.images.length > 3)
                                          Text('+${n.images.length - 3}',
                                              style: TextStyle(
                                                  fontSize: 13,
                                                  fontWeight: FontWeight.w600,
                                                  color: cs.onSurface)),
                                      ]),
                                    ),
                                ],
                              ),
                            ),
                            onTap: () => _edit(n),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ]),
        floatingActionButton: FloatingActionButton(
            onPressed: () => _edit(), child: const Icon(Icons.add)),
      ),
    );
  }
}

class _EditorBlock {
  final String? image;
  final TextEditingController? ctrl;
  final FocusNode? focus;

  _EditorBlock.text(String text)
      : image = null,
        ctrl = TextEditingController(text: text),
        focus = FocusNode();

  _EditorBlock.image(this.image)
      : ctrl = null,
        focus = null;

  bool get isImage => image != null;

  void dispose() {
    ctrl?.dispose();
    focus?.dispose();
  }
}

class NoteEditorPage extends StatefulWidget {
  final Note? note;
  const NoteEditorPage({super.key, this.note});
  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage> {
  late final TextEditingController _title;
  late final List<_EditorBlock> _blocks;
  late final String _initialSig;
  _EditorBlock? _lastText;
  final List<String> _added = [];
  final ImagePicker _picker = ImagePicker();

  _EditorBlock _newText(String t) {
    final b = _EditorBlock.text(t);
    b.focus!.addListener(() {
      if (b.focus!.hasFocus) _lastText = b;
    });
    return b;
  }

  List<_EditorBlock> _initialBlocks() {
    final src = widget.note?.blocks ?? const <Map<String, String>>[];
    final out = <_EditorBlock>[];
    for (final m in src) {
      final img = m['i'];
      if (img != null) {
        if (out.isEmpty || out.last.isImage) out.add(_newText(''));
        out.add(_EditorBlock.image(img));
      } else {
        final t = m['t'] ?? '';
        if (out.isNotEmpty && !out.last.isImage) {
          final prev = out.last.ctrl!;
          prev.text = prev.text.isEmpty ? t : '${prev.text}\n$t';
        } else {
          out.add(_newText(t));
        }
      }
    }
    if (out.isEmpty || out.last.isImage) out.add(_newText(''));
    return out;
  }

  String _sig() =>
      '${_title.text}\u0001${_blocks.map((b) => b.isImage ? 'I:${b.image}' : 'T:${b.ctrl!.text}').join('\u0002')}';

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.note?.title ?? '');
    _blocks = _initialBlocks();
    _lastText = _blocks.last;
    _initialSig = _sig();
  }

  @override
  void dispose() {
    _title.dispose();
    for (final b in _blocks) {
      b.dispose();
    }
    super.dispose();
  }

  bool get _dirty => _sig() != _initialSig;

  void _disposeLater(_EditorBlock b) {
    WidgetsBinding.instance.addPostFrameCallback((_) => b.dispose());
  }

  Future<List<String>> _copyFiles(List<XFile> files) async {
    final names = <String>[];
    for (final x in files) {
      final name =
          '${DateTime.now().microsecondsSinceEpoch}_${names.length}.jpg';
      await File(x.path).copy('$imagesDir/$name');
      names.add(name);
      _added.add(name);
    }
    return names;
  }

  void _insertImages(List<String> names) {
    if (names.isEmpty || !mounted) return;
    _EditorBlock target = (_lastText != null && _blocks.contains(_lastText))
        ? _lastText!
        : _blocks.lastWhere((b) => !b.isImage);
    final i = _blocks.indexOf(target);
    final text = target.ctrl!.text;
    var sel = target.ctrl!.selection.baseOffset;
    if (sel < 0 || sel > text.length) sel = text.length;
    final before = text.substring(0, sel);
    final after = text.substring(sel);
    final fresh = <_EditorBlock>[_newText(before)];
    for (var k = 0; k < names.length; k++) {
      fresh.add(_EditorBlock.image(names[k]));
      fresh.add(_newText(k == names.length - 1 ? after : ''));
    }
    _blocks.removeAt(i);
    _blocks.insertAll(i, fresh);
    _disposeLater(target);
    _lastText = fresh.last;
    setState(() {});
  }

  Future<void> _addFromGallery() async {
    try {
      final files = await _picker.pickMultiImage(
          imageQuality: 85, maxWidth: 2048, maxHeight: 2048);
      if (files.isNotEmpty) _insertImages(await _copyFiles(files));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Не удалось добавить картинку')));
      }
    }
  }

  Future<void> _addFromCamera() async {
    try {
      final f = await _picker.pickImage(
          source: ImageSource.camera,
          imageQuality: 85,
          maxWidth: 2048,
          maxHeight: 2048);
      if (f != null) _insertImages(await _copyFiles([f]));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Камера недоступна')));
      }
    }
  }

  Future<void> _confirmDelete(_EditorBlock b) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить картинку?', style: TextStyle(fontSize: 18)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Отмена')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Удалить')),
        ],
      ),
    );
    if (ok == true && mounted) _removeImageBlock(b);
  }

  void _removeImageBlock(_EditorBlock b) {
    final i = _blocks.indexOf(b);
    if (i < 0) return;
    _blocks.removeAt(i);
    if (_added.contains(b.image)) {
      _added.remove(b.image);
      deleteImage(b.image!);
    }
    if (i > 0 &&
        i < _blocks.length &&
        !_blocks[i - 1].isImage &&
        !_blocks[i].isImage) {
      final prev = _blocks[i - 1];
      final next = _blocks[i];
      final a = prev.ctrl!.text;
      final c = next.ctrl!.text;
      prev.ctrl!.text = a.isEmpty ? c : (c.isEmpty ? a : '$a\n$c');
      _blocks.removeAt(i);
      _disposeLater(next);
      if (_lastText == next) _lastText = prev;
    }
    setState(() {});
  }

  void _view(String name) {
    final all = _blocks.where((b) => b.isImage).map((b) => b.image!).toList();
    final idx = all.indexOf(name);
    Navigator.of(context).push(MaterialPageRoute(
        builder: (_) =>
            ImageViewerPage(images: all, initial: idx < 0 ? 0 : idx)));
  }

  void _saveAndClose() {
    if (_title.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Введите заголовок')));
      return;
    }
    final blocks = <Map<String, String>>[];
    for (final b in _blocks) {
      if (b.isImage) {
        blocks.add({'i': b.image!});
      } else if (b.ctrl!.text.trim().isNotEmpty) {
        blocks.add({'t': b.ctrl!.text});
      }
    }
    final kept =
        blocks.where((m) => m['i'] != null).map((m) => m['i']!).toSet();
    for (final name in widget.note?.images ?? const <String>[]) {
      if (!kept.contains(name)) deleteImage(name);
    }
    Navigator.pop(context, {'title': _title.text, 'blocks': blocks});
  }

  Future<void> _onBack() async {
    if (!_dirty) {
      Navigator.pop(context);
      return;
    }
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Выйти без сохранения?',
            style: TextStyle(fontSize: 18)),
        content: const Text('Изменения будут потеряны.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Остаться')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Выйти')),
        ],
      ),
    );
    if (discard == true && mounted) {
      for (final name in _added) {
        deleteImage(name);
      }
      Navigator.pop(context);
    }
  }

  Widget _blockWidget(_EditorBlock b) {
    if (b.isImage) {
      return GestureDetector(
        key: ObjectKey(b),
        onTap: () => _view(b.image!),
        onLongPress: () {
          HapticFeedback.mediumImpact();
          _confirmDelete(b);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.file(
              imageFile(b.image!),
              width: double.infinity,
              fit: BoxFit.fitWidth,
              cacheWidth: 1080,
              errorBuilder: (_, __, ___) => brokenThumb(120),
            ),
          ),
        ),
      );
    }
    return TextField(
      key: ObjectKey(b),
      controller: b.ctrl,
      focusNode: b.focus,
      maxLines: null,
      keyboardType: TextInputType.multiline,
      textCapitalization: TextCapitalization.sentences,
      style: const TextStyle(fontSize: 15, height: 1.35, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        isDense: true,
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(vertical: 4),
        hintText: _blocks.length == 1 ? 'Текст' : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _onBack();
      },
      child: PageBg(
        child: Scaffold(
          appBar: AppBar(
            leading: IconButton(
                icon: const Icon(Icons.arrow_back), onPressed: _onBack),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.note == null ? 'Новая заметка' : 'Заметка',
                    style: const TextStyle(fontSize: 18)),
                if (widget.note != null)
                  Text(widget.note!.date,
                      style: TextStyle(
                          fontSize: 11,
                          color: cs.onSurface.withValues(alpha: 0.7))),
              ],
            ),
            actions: [
              IconButton(
                  icon: const Icon(Icons.photo_library_outlined),
                  tooltip: 'Картинки из галереи',
                  onPressed: _addFromGallery),
              IconButton(
                  icon: const Icon(Icons.photo_camera_outlined),
                  tooltip: 'Сделать фото',
                  onPressed: _addFromCamera),
              IconButton(
                  icon: const Icon(Icons.check),
                  tooltip: 'Сохранить',
                  onPressed: _saveAndClose),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              TextField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                decoration: compactDec(context, 'Заголовок'),
              ),
              const SizedBox(height: 10),
              GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => _blocks.last.focus?.requestFocus(),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 320),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.onSurface.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: cs.outline.withValues(alpha: 0.5)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [for (final b in _blocks) _blockWidget(b)],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ImageViewerPage extends StatefulWidget {
  final List<String> images;
  final int initial;
  const ImageViewerPage(
      {super.key, required this.images, required this.initial});
  @override
  State<ImageViewerPage> createState() => _ImageViewerPageState();
}

class _ImageViewerPageState extends State<ImageViewerPage> {
  late final PageController _controller;
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initial;
    _controller = PageController(initialPage: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        title: Text('${_index + 1} / ${widget.images.length}',
            style: const TextStyle(fontSize: 16)),
      ),
      body: PageView.builder(
        controller: _controller,
        itemCount: widget.images.length,
        onPageChanged: (i) => setState(() => _index = i),
        itemBuilder: (_, i) => InteractiveViewer(
          minScale: 1,
          maxScale: 5,
          child: Center(
            child: Image.file(
              imageFile(widget.images[i]),
              fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined,
                  color: Colors.white54, size: 48),
            ),
          ),
        ),
      ),
    );
  }
}

class SettingsPage extends StatelessWidget {
  final AppSettings settings;
  const SettingsPage({super.key, required this.settings});

  Future<void> _clearAll(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Удалить все заметки?',
            style: TextStyle(fontSize: 18)),
        content: const Text('Вместе с картинками. Это действие нельзя отменить.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Отмена')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Удалить')),
        ],
      ),
    );
    if (ok != true) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('notes');
    final d = Directory(imagesDir);
    if (await d.exists()) {
      await d.delete(recursive: true);
      await d.create(recursive: true);
    }
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Заметки удалены')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final glass = settings.theme == AppThemeKind.glass;
        return PageBg(
          child: Scaffold(
            appBar: AppBar(
                title: const Text('Настройки', style: TextStyle(fontSize: 18))),
            body: ListView(children: [
              GlassBox(
                glass: glass,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Тема оформления',
                          style: TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final k in AppThemeKind.values)
                            ChoiceChip(
                              label: Text(themeNames[k]!,
                                  style: const TextStyle(fontSize: 13)),
                              selected: settings.theme == k,
                              onSelected: (_) => settings.setTheme(k),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              GlassBox(
                glass: glass,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                          'Размер текста: ${(settings.textScale * 100).round()}%',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      Slider(
                        value: settings.textScale,
                        min: 0.8,
                        max: 1.4,
                        divisions: 6,
                        onChanged: (v) => settings.setScale(v),
                      ),
                    ],
                  ),
                ),
              ),
              GlassBox(
                glass: glass,
                child: ListTile(
                  dense: true,
                  leading: const Icon(Icons.delete_outline),
                  title: const Text('Удалить все заметки'),
                  onTap: () => _clearAll(context),
                ),
              ),
              GlassBox(
                glass: glass,
                child: const ListTile(
                  dense: true,
                  leading: Icon(Icons.info_outline),
                  title: Text('Версия'),
                  subtitle: Text('$appVersion (сборка $buildNumber)'),
                ),
              ),
            ]),
          ),
        );
      },
    );
  }
}
