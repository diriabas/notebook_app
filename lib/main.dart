import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const NotebookApp());

class Note {
  String id, title, text, date;
  Note(this.id, this.title, this.text, this.date);

  Map<String, dynamic> toJson() =>
      {'id': id, 'title': title, 'text': text, 'date': date};

  factory Note.fromJson(Map<String, dynamic> j) =>
      Note(j['id'], j['title'], j['text'], j['date']);
}

class NotebookApp extends StatelessWidget {
  const NotebookApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Записная книжка',
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
        home: const NotesPage(),
      );
}

class NotesPage extends StatefulWidget {
  const NotesPage({super.key});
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
    if (raw != null) {
      final list = jsonDecode(raw) as List;
      setState(() => _notes = list.map((e) => Note.fromJson(e)).toList());
    }
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        _key, jsonEncode(_notes.map((n) => n.toJson()).toList()));
  }

  Future<void> _edit([Note? note]) async {
    final title = TextEditingController(text: note?.title ?? '');
    final text = TextEditingController(text: note?.text ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(note == null ? 'Новая заметка' : 'Изменить'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(
              controller: title,
              decoration: const InputDecoration(labelText: 'Заголовок')),
          TextField(
              controller: text,
              maxLines: 5,
              decoration: const InputDecoration(labelText: 'Текст')),
        ]),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Отмена')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Сохранить')),
        ],
      ),
    );
    if (ok != true || title.text.trim().isEmpty) return;
    setState(() {
      if (note == null) {
        final now = DateTime.now();
        _notes.insert(
            0,
            Note(now.microsecondsSinceEpoch.toString(), title.text.trim(),
                text.text.trim(),
                '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} '
                '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}'));
      } else {
        note.title = title.text.trim();
        note.text = text.text.trim();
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
    final q = _query.toLowerCase();
    final shown = _notes
        .where((n) =>
            n.title.toLowerCase().contains(q) ||
            n.text.toLowerCase().contains(q))
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('📒 Записная книжка')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: 'Поиск',
                border: OutlineInputBorder()),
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
                      background: Container(color: Colors.red),
                      onDismissed: (_) => _delete(n),
                      child: ListTile(
                        title: Text(n.title),
                        subtitle: Text('${n.date}\n${n.text}',
                            maxLines: 3, overflow: TextOverflow.ellipsis),
                        isThreeLine: true,
                        onTap: () => _edit(n),
                      ),
                    );
                  },
                ),
        ),
      ]),
      floatingActionButton: FloatingActionButton(
          onPressed: () => _edit(), child: const Icon(Icons.add)),
    );
  }
}
