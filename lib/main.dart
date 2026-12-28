import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const appVersion = '1.2.3';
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
  Note(this.id, this.title, this.text, this.date);

  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, 'text': text, 'date': date};

  factory Note.fromJson(Map<String, dynamic> j) =>
      Note(j['id'], j['title'], j['text'], j['date']);
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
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
    final res = await Navigator.of(context).push<Map<String, String>>(
      MaterialPageRoute(builder: (_) => NoteEditorPage(note: note)),
    );
    if (res == null) return;
    final title = (res['title'] ?? '').trim();
    final text = (res['text'] ?? '').trim();
    if (title.isEmpty) return;
    setState(() {
      if (note == null) {
        final now = DateTime.now();
        _notes.insert(
            0,
            Note(
                now.microsecondsSinceEpoch.toString(),
                title,
                text,
                '${now.year}-${two(now.month)}-${two(now.day)} ${two(now.hour)}:${two(now.minute)}'));
      } else {
        note.title = title;
        note.text = text;
      }
    });
    await _save();
  }

  Future<void> _delete(Note n) async {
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

class NoteEditorPage extends StatefulWidget {
  final Note? note;
  const NoteEditorPage({super.key, this.note});
  @override
  State<NoteEditorPage> createState() => _NoteEditorPageState();
}

class _NoteEditorPageState extends State<NoteEditorPage> {
  late final TextEditingController _title;
  late final TextEditingController _text;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.note?.title ?? '');
    _text = TextEditingController(text: widget.note?.text ?? '');
  }

  @override
  void dispose() {
    _title.dispose();
    _text.dispose();
    super.dispose();
  }

  bool get _dirty =>
      _title.text != (widget.note?.title ?? '') ||
      _text.text != (widget.note?.text ?? '');

  void _saveAndClose() {
    if (_title.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Введите заголовок')));
      return;
    }
    Navigator.pop(context, {'title': _title.text, 'text': _text.text});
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
    if (discard == true && mounted) Navigator.pop(context);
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
                  icon: const Icon(Icons.check),
                  tooltip: 'Сохранить',
                  onPressed: _saveAndClose),
            ],
          ),
          body: Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
            child: Column(children: [
              TextField(
                controller: _title,
                textCapitalization: TextCapitalization.sentences,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                decoration: compactDec(context, 'Заголовок'),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: TextField(
                  controller: _text,
                  expands: true,
                  maxLines: null,
                  minLines: null,
                  textAlignVertical: TextAlignVertical.top,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  style: const TextStyle(
                      fontSize: 15, height: 1.35, fontWeight: FontWeight.w500),
                  decoration: compactDec(context, 'Текст').copyWith(
                    alignLabelWithHint: true,
                    contentPadding: const EdgeInsets.all(12),
                  ),
                ),
              ),
            ]),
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
        content: const Text('Это действие нельзя отменить.'),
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
